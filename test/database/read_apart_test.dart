import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:mew_box/database/database.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

Future<List<Script>> _readScripts(Database db) => db.scriptsDao.query().get();

Future<List<Profile>> _readProfiles(Database db) =>
    db.profilesDao.query().get();

Future<List<Script>> _readScriptsSlowly(Database db) async {
  final scripts = await db.scriptsDao.query().get();
  await Future<void>.delayed(const Duration(milliseconds: 300));
  return scripts;
}

Script _script(int id) =>
    Script(id: id, label: 'Script $id', lastUpdateTime: DateTime(2026));

Future<void> _putScript(Database db, Script script) =>
    db.scripts.put(script.toCompanion());

Set<int> _ids(List<Script> scripts) => {for (final s in scripts) s.id};

void main() {
  test(
    'readApart falls back to the same isolate for in-memory databases',
    () async {
      final db = Database(NativeDatabase.memory());
      addTearDown(db.close);

      await _putScript(db, _script(1));

      final loaded = await db.readApart(_readScripts);
      expect(_ids(loaded), {1});
    },
  );

  test(
    'readApart and watchApart read file-backed WAL databases off-isolate',
    () async {
      final dir = await Directory.systemTemp.createTemp('mewbox_read_apart_');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/test.sqlite');
      final db = Database.onFile(file);
      addTearDown(db.close);

      final mode = await db.customSelect('PRAGMA journal_mode').getSingle();
      expect(mode.data.values.first.toString().toLowerCase(), 'wal');

      await _putScript(db, _script(10));

      final readOnce = await db.readApart(_readScripts);
      expect(_ids(readOnce), {10});

      final emissions = <List<Script>>[];
      final secondArrived = Completer<void>();
      final sub = db.watchApart([db.scripts], _readScripts).listen((rows) {
        emissions.add(rows);
        if (rows.length == 2 && !secondArrived.isCompleted) {
          secondArrived.complete();
        }
      });
      addTearDown(sub.cancel);

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(_ids(emissions.last), {10});

      await _putScript(db, _script(11));
      await secondArrived.future.timeout(const Duration(seconds: 5));

      expect(_ids(emissions.last), {10, 11});
    },
  );

  test(
    'readApart maps profiles with JSON overrides on file DB',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'mewbox_profiles_apart_',
      );
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/test.sqlite');
      final db = Database.onFile(file);
      addTearDown(db.close);

      const overrides = ProfileOverrides(
        dns: Dns(nameserver: ['1.1.1.1']),
        dnsOverrideKeys: {DnsOverrideKey.nameserver},
      );
      await db.profiles.put(
        const Profile(
          id: 7,
          label: 'Home',
          type: ProfileType.url,
          url: 'https://example.com/sub',
          autoUpdateDuration: Duration.zero,
          overrides: overrides,
        ).toCompanion(),
      );

      final loaded = (await db.readApart(_readProfiles)).single;
      expect(loaded.id, 7);
      expect(loaded.type, ProfileType.url);
      expect(loaded.overrides, overrides);
    },
  );

  test('watchApart drops a read that a later change overtook', () async {
    final dir = await Directory.systemTemp.createTemp('mewbox_read_apart_');
    addTearDown(() => dir.delete(recursive: true));
    final db = Database.onFile(File('${dir.path}/test.sqlite'));
    addTearDown(db.close);
    await _putScript(db, _script(1));

    final emitted = <Set<int>>[];
    final all = Completer<void>();
    final sub = db.watchApart([db.scripts], _readScriptsSlowly).listen((
      rows,
    ) {
      emitted.add(_ids(rows));
      if (rows.length == 3) {
        all.complete();
      }
    });
    addTearDown(sub.cancel);
    while (emitted.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    await _putScript(db, _script(2));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await _putScript(db, _script(3));
    await all.future.timeout(const Duration(seconds: 10));

    expect(emitted, [
      {1},
      {1, 2, 3},
    ]);
  });
}
