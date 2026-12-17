import 'dart:async';

import 'package:collection/collection.dart';
import 'package:mew_box/common/common.dart';
import 'package:mew_box/database/database.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:prism_ui/banner.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'generated/database.g.dart';

Future<void> _persistOptimistically<T>(
  T previous,
  T next,
  T Function() read,
  void Function(T value) write,
  FutureOr<void> Function() action,
) async {
  write(next);
  try {
    await action();
  } catch (e, s) {
    if (identical(read(), next)) {
      write(previous);
    }
    Error.throwWithStackTrace(e, s);
  }
}

void _reportReread(Object error, StackTrace stackTrace) {
  commonPrint.log(
    'Database read-back failed: ${compactError(error)}, $stackTrace',
    logLevel: LogLevel.warning,
  );
}

void _reportOptimisticFailure(Object error, StackTrace stackTrace) {
  commonPrint.log(
    'Optimistic database write failed: ${compactError(error)}, $stackTrace',
    logLevel: LogLevel.warning,
  );
  dialogs.showBanner(
    currentAppLocalizations.databaseWriteFailedTip,
    level: BannerLevel.error,
  );
}

/// Read-backs landing while a write is in flight can predate the write and
/// would briefly undo its optimistic value, so they wait for [idle]. One
/// turned away may carry a write made outside the notifier, so the rows are
/// read again once the writes settle.
class _Writes {
  final void Function() _reread;
  var _pending = 0;
  var _started = 0;
  var _missed = false;

  _Writes(this._reread);

  bool get idle => _pending == 0;

  /// Counts the writes started, for a read to tell one that began after it.
  int get started => _started;

  bool admit({int? since}) {
    _missed |= !idle;
    return idle && (since == null || since == _started);
  }

  Future<void> track(Future<void> Function() write) async {
    _pending++;
    _started++;
    try {
      await write();
    } finally {
      _pending--;
      if (idle && _missed) {
        _missed = false;
        _reread();
      }
    }
  }
}

mixin OptimisticMixin<T> on AsyncNotifierMixin<T> {
  late final _writes = _Writes(_reread);
  Future<T> Function()? _query;

  Stream<T> settled(Stream<T> rows, Future<T> Function() query) {
    _query = query;
    return rows.where((_) => _writes.admit());
  }

  // A read-back may run on its own connection, which can answer from before a
  // write that started after it.
  void _reread() {
    final since = _writes.started;
    _query?.call().then((rows) {
      if (!ref.mounted) {
        return;
      }
      if (_writes.admit(since: since)) {
        value = rows;
      } else if (_writes.idle) {
        _reread();
      }
    }, onError: _reportReread);
  }

  void optimistic(T next, FutureOr<void> Function() action) {
    unawaited(
      optimisticAsync(next, action).catchError(_reportOptimisticFailure),
    );
  }

  Future<void> optimisticAsync(T next, FutureOr<void> Function() action) {
    return _writes.track(
      () => _persistOptimistically(
        value,
        next,
        () => value,
        (v) => value = v,
        action,
      ),
    );
  }
}

@riverpod
Stream<List<Profile>> profilesStream(Ref ref) {
  return database.profilesDao.query().watch();
}

@Riverpod(keepAlive: true)
class Profiles extends _$Profiles {
  late final _writes = _Writes(_reread);

  @override
  List<Profile> build() {
    ref.listen(profilesStreamProvider, (_, next) {
      if (_writes.admit()) {
        state = next.value ?? [];
      }
    });
    return ref.read(profilesStreamProvider).value ?? [];
  }

  void _reread() {
    database.profilesDao.query().get().then((rows) {
      if (ref.mounted && _writes.admit()) {
        state = rows;
      }
    }, onError: _reportReread);
  }

  void _optimistic(List<Profile> next, FutureOr<void> Function() action) {
    unawaited(
      _optimisticAsync(next, action).catchError(_reportOptimisticFailure),
    );
  }

  var _queue = Future<void>.value();

  /// Writes run in turn and each writes the rows as the state holds them then,
  /// so a put issued before a rewrite landed writes it along, not over it.
  Future<void> _serial(Future<void> Function() write) {
    final run = _queue.then((_) => write());
    _queue = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }

  Future<void> _putLatest(Iterable<int> ids) async {
    for (final id in ids) {
      if (state.getProfile(id) case final profile?) {
        await database.profiles.put(profile.toCompanion());
      }
    }
  }

  Future<void> _optimisticAsync(
    List<Profile> next,
    FutureOr<void> Function() action,
  ) {
    return _writes.track(
      () => _persistOptimistically(
        state,
        next,
        () => state,
        (v) => state = v,
        action,
      ),
    );
  }

  Profile labeled(Profile profile) => state.optimizeLabel(profile);

  void put(Profile profile) {
    final newProfile = labeled(profile);
    final previous = state.getProfile(profile.id);
    // A new profile goes where the query sorts it, so the read-back after the
    // write does not move it.
    final next = previous == null
        ? ([...state]..insert(
            lowerBound(state, newProfile, compare: ProfilesDao.compare),
            newProfile,
          ))
        : state.copyAndPut(newProfile, (item) => item.id == newProfile.id);
    _optimistic(next, () => _serial(() => _putLatest([newProfile.id])));
  }

  /// Applies the changes [body] returns to the state too, so a put landing
  /// before the rows read back writes them rather than the profile as it was.
  Future<void> rewriteCustom(
    Future<Map<int, Profile Function(Profile profile)>> Function() body,
  ) {
    return _writes.track(() async {
      (List<Profile>, List<Profile>)? applied;
      try {
        await _serial(
          () => database.transaction(() async {
            final changes = await body();
            final current = state;
            final next = [
              for (final item in current) changes[item.id]?.call(item) ?? item,
            ];
            applied = (current, next);
            state = next;
            for (final (index, item) in next.indexed) {
              if (item != current[index]) {
                await database.profiles.put(item.toCompanion());
              }
            }
            for (final MapEntry(key: id, value: change) in changes.entries) {
              if (current.getProfile(id) != null) {
                continue;
              }
              if (await database.profilesDao.get(id) case final row?) {
                if (change(row) case final changed when changed != row) {
                  await database.profiles.put(changed.toCompanion());
                }
              }
            }
          }),
        );
      } catch (e, s) {
        if (applied case (
          final previous,
          final next,
        ) when identical(state, next)) {
          state = previous;
        }
        Error.throwWithStackTrace(e, s);
      }
    });
  }

  Future<void> del(int id) {
    return _optimisticAsync(
      state.where((e) => e.id != id).toList(),
      () => _serial(() => database.deleteProfile(id)),
    );
  }

  void updateProfile(int profileId, Profile Function(Profile profile) builder) {
    final index = state.indexWhere((element) => element.id == profileId);
    if (index == -1) return;
    final newProfile = builder(state[index]);
    if (newProfile == state[index]) return;
    final next = List<Profile>.from(state);
    next[index] = newProfile;
    _optimistic(next, () => _serial(() => _putLatest([profileId])));
  }

  /// One state change and one transaction for every profile [test] picks.
  void updateWhere(
    bool Function(Profile profile) test,
    Profile Function(Profile profile) builder,
  ) {
    final changed = <int>[];
    final next = state.map((profile) {
      if (!test(profile)) return profile;
      final updated = builder(profile);
      if (updated != profile) changed.add(profile.id);
      return updated;
    }).toList();
    if (changed.isEmpty) return;
    _optimistic(
      next,
      () => _serial(() => database.transaction(() => _putLatest(changed))),
    );
  }

  void reorder(List<Profile> profiles) {
    final next = List<Profile>.from(profiles);
    final moved = <int>[];
    next.forEachIndexed((index, item) {
      if (item.order != index) {
        next[index] = item.copyWith(order: index);
        moved.add(item.id);
      }
    });
    _optimistic(
      next,
      () => _serial(() => database.transaction(() => _putLatest(moved))),
    );
  }

  @override
  bool updateShouldNotify(List<Profile> previous, List<Profile> next) {
    return !profileListEquality.equals(previous, next);
  }
}

@riverpod
class Scripts extends _$Scripts with AsyncNotifierMixin, OptimisticMixin {
  @override
  Stream<List<Script>> build() {
    final query = database.scriptsDao.query();
    return settled(query.watch(), query.get);
  }

  @override
  List<Script> get value => state.value ?? [];

  void order(int oldIndex, int newIndex) {
    final next = value.copyAndReorder(oldIndex, newIndex);
    optimistic(next, () => database.scriptsDao.reorder(next));
  }

  @override
  bool updateShouldNotify(
    AsyncValue<List<Script>> previous,
    AsyncValue<List<Script>> next,
  ) {
    return !scriptListEquality.equals(previous.value, next.value);
  }
}

Future<List<IconSet>> _readIconSets(Database db) =>
    db.iconSetsDao.query().get();

@Riverpod(keepAlive: true)
class IconSets extends _$IconSets with AsyncNotifierMixin, OptimisticMixin {
  @override
  Stream<List<IconSet>> build() {
    return settled(
      database.watchApart([database.iconSets], _readIconSets),
      () => database.readApart(_readIconSets),
    );
  }

  @override
  List<IconSet> get value => state.value ?? [];

  void del(int id) {
    optimistic(
      value.where((item) => item.id != id).toList(),
      () => database.iconSets.remove((t) => t.id.equals(id)),
    );
  }

  void order(int oldIndex, int newIndex) {
    final next = value.copyAndReorder(oldIndex, newIndex);
    optimistic(next, () => database.iconSetsDao.reorder(next));
  }

  @override
  bool updateShouldNotify(
    AsyncValue<List<IconSet>> previous,
    AsyncValue<List<IconSet>> next,
  ) {
    return !iconSetListEquality.equals(previous.value, next.value);
  }
}
