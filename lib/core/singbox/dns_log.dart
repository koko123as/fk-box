import 'dart:async';

import 'package:mew_box/core/api/dto.dart';

/// One DNS query sing-box is still answering, gathered from its log lines.
final class _Pending {
  final String domain;
  final int startedAt;
  final int startedElapsed;
  var type = '';
  var rcode = '';
  var error = '';
  var cached = false;
  var delay = 0;
  final answers = <String>[];
  final answerTypes = <String>{};

  _Pending(this.domain, this.startedAt, this.startedElapsed);

  DnsEntry get entry => DnsEntry(
    domain: domain,
    type: type.isNotEmpty
        ? type
        : answerTypes.isEmpty
        ? 'A'
        : (answerTypes.toList()..sort()).join('/'),
    cached: cached,
    answers: List.unmodifiable(answers),
    rcode: rcode,
    error: error,
    delay: delay,
    time: startedAt,
  );
}

final _line = RegExp(r'^(?:\[(\d+) ([0-9.]+)(ms|s)\] )?dns: (.+)$');
final _lookup = RegExp(r'^lookup domain (\S+)$');
final _exchange = RegExp(r'^exchange (\S+)\. IN (\S+)$');
final _exchanged = RegExp(r'^(exchanged|cached) (\S+) ([A-Z]+) (\d+)$');
final _answer = RegExp(
  r'^(exchanged|cached) (\S+) (\S+)\. (\d+) IN (\S+) (.+)$',
);
final _succeed = RegExp(r'^lookup succeed for (\S+): (.*)$');
final _lookupFailed = RegExp(r'^lookup failed for (\S+): (.*)$');
final _exchangeFailed = RegExp(r'^exchange failed for (\S+)\. IN (\S+): (.*)$');

/// The DNS queries in sing-box's debug log, one [DnsEntry] per query: an
/// outbound's `lookup domain` and an inbound's `exchange` both gather their
/// `exchanged` answers under the connection id the lines carry.
final class DnsLogParser {
  final _pending = <String, _Pending>{};

  /// The queries [entry] completes, oldest first.
  List<DnsEntry> add(LogEntry entry) {
    final match = _line.firstMatch(entry.text);
    if (match == null) return const [];
    final id = match.group(1) ?? '';
    final elapsed = _elapsed(match.group(2), match.group(3));
    final body = match.group(4)!;
    if (_lookup.firstMatch(body) case final lookup?) {
      return _start(id, lookup.group(1)!, entry.time, elapsed);
    }
    if (_exchange.firstMatch(body) case final exchange?) {
      final done = _start(id, exchange.group(1)!, entry.time, elapsed);
      _pending[_key(id, exchange.group(1)!)]?.type = exchange.group(2)!;
      return done;
    }
    if (_answer.firstMatch(body) case final answer?) {
      final pending = _of(id, answer.group(3)!);
      if (pending != null) {
        pending.cached = pending.cached || answer.group(1) == 'cached';
        pending.delay = elapsed - pending.startedElapsed;
        if (answer.group(5) != 'SOA') {
          pending.answerTypes.add(answer.group(5)!);
          final data = answer.group(6)!.trim();
          if (!pending.answers.contains(data)) pending.answers.add(data);
        }
      }
      return const [];
    }
    if (_exchanged.firstMatch(body) case final exchanged?) {
      final pending = _of(id, exchanged.group(2)!);
      if (pending != null) {
        pending.cached = pending.cached || exchanged.group(1) == 'cached';
        pending.rcode = exchanged.group(3)!;
        pending.delay = elapsed - pending.startedElapsed;
      }
      return const [];
    }
    if (_succeed.firstMatch(body) case final succeed?) {
      final pending = _take(id, succeed.group(1)!);
      if (pending == null) return const [];
      pending.delay = elapsed - pending.startedElapsed;
      if (pending.answers.isEmpty) {
        pending.answers.addAll(
          succeed.group(2)!.split(' ').where((ip) => ip.isNotEmpty),
        );
      }
      return [pending.entry];
    }
    if (_lookupFailed.firstMatch(body) case final failed?) {
      final pending = _take(id, failed.group(1)!);
      if (pending == null) return const [];
      pending.delay = elapsed - pending.startedElapsed;
      pending.error = failed.group(2)!;
      return [pending.entry];
    }
    if (_exchangeFailed.firstMatch(body) case final failed?) {
      final pending =
          _take(id, failed.group(1)!) ??
          _Pending(failed.group(1)!, entry.time, 0);
      pending.type = failed.group(2)!;
      pending.delay = elapsed - pending.startedElapsed;
      pending.error = failed.group(3)!;
      return [pending.entry];
    }
    return const [];
  }

  /// The queries no line completed, as they stand: an inbound exchange has
  /// no closing line, so its answers are what finish it.
  List<DnsEntry> flush() {
    final done = [
      for (final pending in _pending.values)
        if (pending.rcode.isNotEmpty) pending.entry,
    ];
    _pending.removeWhere((_, pending) => pending.rcode.isNotEmpty);
    return done;
  }

  String _key(String id, String domain) => id.isEmpty ? domain : id;

  List<DnsEntry> _start(String id, String domain, int time, int elapsed) {
    final done = flush();
    _pending[_key(id, domain)] = _Pending(domain, time, elapsed);
    return done;
  }

  _Pending? _of(String id, String domain) =>
      _pending[_key(id, domain)] ??
      _pending.values.where((pending) => pending.domain == domain).firstOrNull;

  _Pending? _take(String id, String domain) {
    final key = _key(id, domain);
    return _pending.remove(key) ??
        _pending.remove(
          _pending.entries
              .where((entry) => entry.value.domain == domain)
              .firstOrNull
              ?.key,
        );
  }

  int _elapsed(String? value, String? unit) {
    final amount = double.tryParse(value ?? '') ?? 0;
    return (unit == 's' ? amount * 1000 : amount).round();
  }
}

/// The DNS entries in a sing-box debug log stream. An exchange has no
/// closing line, so what is still pending is flushed twice a second.
Stream<List<DnsEntry>> dnsEntriesFromLogs(Stream<List<LogEntry>> logs) {
  final parser = DnsLogParser();
  late final StreamController<List<DnsEntry>> controller;
  StreamSubscription<List<LogEntry>>? subscription;
  Timer? flushing;
  void emit(List<DnsEntry> entries) {
    if (entries.isNotEmpty && !controller.isClosed) {
      controller.add(entries);
    }
  }

  controller = StreamController<List<DnsEntry>>(
    onListen: () {
      subscription = logs.listen(
        (entries) {
          for (final entry in entries) {
            emit(parser.add(entry));
          }
        },
        onError: controller.addError,
        onDone: () {
          emit(parser.flush());
          unawaited(controller.close());
        },
      );
      flushing = Timer.periodic(
        const Duration(milliseconds: 500),
        (_) => emit(parser.flush()),
      );
    },
    onCancel: () async {
      flushing?.cancel();
      await subscription?.cancel();
    },
  );
  return controller.stream;
}
