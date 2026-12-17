import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:collection/collection.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:mew_box/common/common.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

part 'clash_providers.dart';
part 'converter.dart';
part 'custom_proxies.dart';
part 'dialers.dart';
part 'generated/database.g.dart';
part 'groups.dart';
part 'icons.dart';
part 'ip_qualities.dart';
part 'profiles.dart';
part 'rules.dart';
part 'scripts.dart';
part 'table_ext.dart';

@DriftDatabase(
  tables: [
    Profiles,
    Scripts,
    Rules,
    DisabledRules,
    ProxyGroups,
    IconRecords,
    IconSets,
    ClashProviders,
    CustomProxies,
    ProxyDialers,
    IpQualities,
  ],
  daos: [
    ProfilesDao,
    ScriptsDao,
    RulesDao,
    ProxyGroupsDao,
    IconRecordsDao,
    IconSetsDao,
    ClashProvidersDao,
    CustomProxiesDao,
    ProxyDialersDao,
    IpQualitiesDao,
  ],
)
class Database extends _$Database {
  Database([QueryExecutor? executor])
    : _filePath = executor == null ? _appDatabasePath : null,
      super(executor ?? _openConnection());

  @visibleForTesting
  Database.onFile(File file)
    : _filePath = (() async => file.path),
      super(_openFile(file));

  final Future<String> Function()? _filePath;
  Future<String?>? _resolvedPath;

  static Future<String> _appDatabasePath() => appPath.databasePath;

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openFile(File file) {
    return NativeDatabase.createInBackground(
      file,
      setup: (raw) {
        raw.execute('PRAGMA journal_mode = WAL');
        raw.execute('PRAGMA busy_timeout = 5000');
      },
    );
  }

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final databaseFile = File(await appPath.databasePath);
      return _openFile(databaseFile);
    });
  }

  /// Runs [read] on a short-lived read-only connection in a worker isolate
  /// when backed by a file, keeping large row mappings off the UI isolate.
  Future<T> readApart<T>(Future<T> Function(Database db) read) async {
    final filePath = _filePath;
    if (filePath == null) {
      return read(this);
    }
    final path = await (_resolvedPath ??= _resolvePath(filePath));
    if (path == null) {
      return read(this);
    }
    return Isolate.run(() => _readFile(path, read));
  }

  Future<String?> _resolvePath(Future<String> Function() filePath) async {
    await doWhenOpened((_) {});
    return filePath();
  }

  /// Watches [tables] and reads again through [readApart] after each change,
  /// one read at a time. A read that a change overtook is dropped for the next,
  /// as its own connection may have read before the change landed.
  Stream<T> watchApart<T>(
    Iterable<ResultSetImplementation<dynamic, dynamic>> tables,
    Future<T> Function(Database db) read,
  ) {
    late final StreamController<T> controller;
    StreamSubscription<Set<TableUpdate>>? updates;
    var running = false;
    var pending = false;
    var canceled = false;

    Future<void> fetch() async {
      if (running) {
        pending = true;
        return;
      }
      running = true;
      try {
        do {
          pending = false;
          try {
            final value = await readApart(read);
            if (!pending && !canceled && !controller.isClosed) {
              controller.add(value);
            }
          } catch (error, stackTrace) {
            if (!pending && !canceled && !controller.isClosed) {
              controller.addError(error, stackTrace);
            }
          }
        } while (pending && !canceled && !controller.isClosed);
      } finally {
        running = false;
      }
    }

    controller = StreamController<T>(
      onListen: () {
        updates = tableUpdates(
          TableUpdateQuery.onAllTables(tables),
        ).listen((_) => unawaited(fetch()));
        unawaited(fetch());
      },
      onCancel: () async {
        canceled = true;
        await updates?.cancel();
        updates = null;
        if (!controller.isClosed) {
          await controller.close();
        }
      },
    );
    return controller.stream;
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  Future<DatabaseSnapshot> readSnapshot({required bool includeIconSets}) async {
    var complete = true;
    Future<List<T>> read<T extends Object>(Selectable<T> query) async {
      if (query is! _NonNullSelectable<T>) return query.get();
      final rows = await query._source.get();
      final items = rows.nonNulls.toList();
      if (rows.length != items.length) {
        complete = false;
      }
      return items;
    }

    return DatabaseSnapshot(
      profiles: await read(profilesDao.query()),
      scripts: await read(scriptsDao.query()),
      rules:
          await (select(rules)..orderBy([
                (t) =>
                    OrderingTerm(expression: t.order, nulls: NullsOrder.last),
              ]))
              .map((item) => item.toRule())
              .get(),
      disabledRules: await select(
        disabledRules,
      ).map((item) => item.toDisabledRule()).get(),
      proxyGroups:
          await (select(proxyGroups)..orderBy([
                (t) =>
                    OrderingTerm(expression: t.order, nulls: NullsOrder.last),
              ]))
              .map((item) => item.toProxyGroup())
              .get(),
      clashProviders: await read(clashProvidersDao.query()),
      customProxies: await read(customProxiesDao.query()),
      proxyDialers: await read(
        proxyDialers.readable((row) => row.toProxyDialer()),
      ),
      iconSets: includeIconSets ? await read(iconSetsDao.query()) : null,
      complete: complete,
    );
  }

  Future<void> restore(
    DatabaseSnapshot snapshot, {
    bool isOverride = false,
  }) async {
    await transaction(() async {
      // Backups taken while foreign keys were off may carry orphaned rows.
      await customStatement('PRAGMA defer_foreign_keys = ON');
      await batch((b) {
        final replace = isOverride && snapshot.complete;
        if (snapshot.iconSets case final sets?) {
          if (replace) b.deleteAll(iconSets);
          b.insertAllOnConflictUpdate(
            iconSets,
            sets.map((item) => item.toCompanion()),
          );
        }
        if (replace) {
          profilesDao.setAllWithBatch(b, snapshot.profiles);
          scriptsDao.setAllWithBatch(b, snapshot.scripts);
          rulesDao.setAllWithBatch(b, snapshot.rules, snapshot.disabledRules);
          proxyGroupsDao.setAllWithBatch(b, snapshot.proxyGroups);
          customProxiesDao.setAllWithBatch(b, snapshot.customProxies);
          clashProvidersDao.setAllWithBatch(b, snapshot.clashProviders);
          // Rewriting profiles or custom proxies cascades into these.
          proxyDialersDao.setAllWithBatch(b, snapshot.proxyDialers);
          return;
        }
        profilesDao.putAllWithBatch(
          b,
          snapshot.profiles.map((item) => item.toCompanion()),
        );
        scriptsDao.putAllWithBatch(b, snapshot.scripts);
        rulesDao.putAllWithBatch(b, snapshot.rules, snapshot.disabledRules);
        proxyGroupsDao.putAllWithBatch(b, snapshot.proxyGroups);
        customProxiesDao.putAllWithBatch(b, snapshot.customProxies);
        clashProvidersDao.putAllWithBatch(b, snapshot.clashProviders);
        proxyDialersDao.putAllWithBatch(b, snapshot.proxyDialers);
      });
      await _purgeOrphans();
    });
  }

  Future<void> deleteProfile(int profileId) {
    return profiles.remove((t) => t.id.equals(profileId));
  }

  Future<void> _purgeOrphans() async {
    final profileIds = selectOnly(profiles)..addColumns([profiles.id]);
    final ruleIds = selectOnly(rules)..addColumns([rules.id]);
    final customProxyIds = selectOnly(customProxies)
      ..addColumns([customProxies.id]);
    await rules.remove(
      (t) => t.profileId.isNotNull() & t.profileId.isNotInQuery(profileIds),
    );
    await disabledRules.remove(
      (t) =>
          t.profileId.isNotInQuery(profileIds) | t.ruleId.isNotInQuery(ruleIds),
    );
    await proxyGroups.remove((t) => t.profileId.isNotInQuery(profileIds));
    await proxyDialers.remove(
      (t) =>
          t.profileId.isNotInQuery(profileIds) |
          t.proxyId.isNotInQuery(customProxyIds),
    );
  }
}

Future<T> _readFile<T>(
  String path,
  Future<T> Function(Database db) read,
) async {
  final db = Database(
    NativeDatabase(
      File(path),
      setup: (raw) {
        raw.execute('PRAGMA busy_timeout = 5000');
        raw.execute('PRAGMA query_only = ON');
      },
    ),
  );
  try {
    return await read(db);
  } finally {
    await db.close();
  }
}

Database _database = Database();

Database get database => _database;

@visibleForTesting
set database(Database value) => _database = value;
