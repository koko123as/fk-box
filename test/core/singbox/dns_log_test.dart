import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/singbox/dns_log.dart';
import 'package:flutter_test/flutter_test.dart';

LogEntry _line(String text, {int time = 1000}) =>
    LogEntry(level: 'debug', time: time, text: text);

void main() {
  test('an inbound exchange gathers its answers', () {
    final parser = DnsLogParser();
    expect(
      parser.add(_line('[3611117385 0ms] dns: exchange example.org. IN A')),
      isEmpty,
    );
    parser.add(
      _line('[3611117385 992ms] dns: exchanged example.org NOERROR 300'),
    );
    parser.add(
      _line(
        '[3611117385 992ms] dns: exchanged A example.org. 300 IN A 172.66.157.237',
      ),
    );
    parser.add(
      _line(
        '[3611117385 992ms] dns: exchanged A example.org. 300 IN A 104.20.26.136',
      ),
    );

    final entries = parser.flush();

    expect(entries, hasLength(1));
    final entry = entries.single;
    expect(entry.domain, 'example.org');
    expect(entry.type, 'A');
    expect(entry.rcode, 'NOERROR');
    expect(entry.cached, isFalse);
    expect(entry.delay, 992);
    expect(entry.answers, ['172.66.157.237', '104.20.26.136']);
    expect(entry.time, 1000);
  });

  test('a cached exchange is marked cached', () {
    final parser = DnsLogParser();
    parser.add(_line('[1524048292 0ms] dns: exchange example.org. IN A'));
    parser.add(_line('[1524048292 0ms] dns: cached example.org NOERROR 299'));
    parser.add(
      _line(
        '[1524048292 0ms] dns: cached A example.org. 299 IN A 172.66.157.237',
      ),
    );

    final entry = parser.flush().single;

    expect(entry.cached, isTrue);
    expect(entry.delay, 0);
    expect(entry.answers, ['172.66.157.237']);
  });

  test('an outbound lookup completes on its succeed line', () {
    final parser = DnsLogParser();
    parser.add(_line('[850051003 0ms] dns: lookup domain example.net'));
    parser.add(
      _line('[850051003 243ms] dns: exchanged example.net NOERROR 116'),
    );
    parser.add(
      _line(
        '[850051003 243ms] dns: exchanged A example.net. 116 IN A 104.20.21.8',
      ),
    );
    final entries = parser.add(
      _line(
        '[850051003 243ms] dns: lookup succeed for example.net: 104.20.21.8',
      ),
    );

    final entry = entries.single;
    expect(entry.domain, 'example.net');
    expect(entry.type, 'A');
    expect(entry.delay, 243);
    expect(entry.answers, ['104.20.21.8']);
    expect(parser.flush(), isEmpty);
  });

  test('failures keep their rcode and error', () {
    final parser = DnsLogParser();
    parser.add(
      _line('[3891550186 0ms] dns: exchange nonexistent.example. IN A'),
    );
    parser.add(
      _line(
        '[3891550186 246ms] dns: exchanged nonexistent.example NXDOMAIN 3600',
      ),
    );
    parser.add(
      _line(
        '[3891550186 246ms] dns: exchanged SOA example. 3600 IN SOA ns.example. host.example. 1 2 3 4 5',
      ),
    );
    final nxdomain = parser.flush().single;
    expect(nxdomain.rcode, 'NXDOMAIN');
    expect(nxdomain.answers, isEmpty);

    parser.add(_line('[1111473324 2ms] dns: exchange example.org. IN A'));
    final failed = parser.add(
      _line(
        '[1111473324 10.1s] dns: exchange failed for example.org. IN A: context deadline exceeded',
      ),
    );
    expect(failed.single.error, 'context deadline exceeded');
    expect(failed.single.delay, 10098);

    parser.add(_line('[4185442597 0ms] dns: lookup domain example.net'));
    final lookupFailed = parser.add(
      _line(
        '[4185442597 10.0s] dns: lookup failed for example.net: context deadline exceeded',
      ),
    );
    expect(lookupFailed.single.error, 'context deadline exceeded');
    expect(lookupFailed.single.delay, 10000);
  });

  test('other log lines are ignored', () {
    final parser = DnsLogParser();
    expect(parser.add(_line('[1 0ms] router: match[0] => direct')), isEmpty);
    expect(parser.flush(), isEmpty);
  });
}
