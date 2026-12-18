import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:drift/native.dart';
import 'package:mew_box/common/common.dart';
import 'package:mew_box/database/backup.dart';
import 'package:mew_box/database/migration.dart';
import 'package:mew_box/database/database.dart' as db;
import 'package:mew_box/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';

import '../helpers/app_paths.dart';

/// The public entry points hand their work to a background isolate, which
/// cannot reach the mocked platform channels, so the tests drive the worker
/// functions the isolate calls. Those take every path as an argument, so each
/// test runs against its own temporary tree.
void main() {
  late Directory root;

  setUpAll(() async {
    root = Directory.systemTemp.createTempSync('backup_task_test');
    // File.copy does not create parent directories; in production these are the
    // already-existing temp and cache dirs the platform hands out.
    Directory(join(root.path, 'tmp')).createSync(recursive: true);
    Directory(join(root.path, 'archive')).createSync(recursive: true);
    await useAppPaths(root);
  });

  tearDownAll(() {
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  Directory makeDir(String name) =>
      Directory(join(root.path, name, uniqueId))..createSync(recursive: true);

  File writeFile(String path, String content) => File(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  group('shakeOrphanFiles', () {
    test('reports only the files whose name is not a live id', () {
      final profiles = makeDir('profiles');
      final scripts = makeDir('scripts');
      writeFile(join(profiles.path, '1.json'), 'keep');
      writeFile(join(profiles.path, '2.json'), 'drop');
      writeFile(join(scripts.path, '10.js'), 'keep');
      writeFile(join(scripts.path, '20.js'), 'drop');

      final orphans = shakeOrphanFiles(
        profileIds: [1],
        scriptIds: [10],
        profilesDirPath: profiles.path,
        scriptsDirPath: scripts.path,
      );

      expect(orphans.map(basename), unorderedEquals(['2.json', '20.js']));
    });

    test('keeps the override and extension beside a live profile', () {
      final profiles = makeDir('profiles');
      writeFile(join(profiles.path, '1.json'), 'keep');
      writeFile(join(profiles.path, '1.override.json'), 'keep');
      writeFile(join(profiles.path, '1.extend.json'), 'keep');
      writeFile(join(profiles.path, '2.override.json'), 'drop');
      writeFile(join(profiles.path, '2.extend.json'), 'drop');

      final orphans = shakeOrphanFiles(
        profileIds: [1],
        scriptIds: const [],
        profilesDirPath: profiles.path,
        scriptsDirPath: join(root.path, 'missing'),
      );

      expect(
        orphans.map(basename),
        unorderedEquals(['2.override.json', '2.extend.json']),
      );
    });

    test('treats an unparsable file name as an orphan', () {
      final profiles = makeDir('profiles');
      writeFile(join(profiles.path, 'stray.json'), 'drop');

      final orphans = shakeOrphanFiles(
        profileIds: [1],
        scriptIds: const [],
        profilesDirPath: profiles.path,
        scriptsDirPath: join(root.path, 'missing'),
      );

      expect(orphans.map(basename), ['stray.json']);
    });

    test('ignores directories that do not exist', () {
      expect(
        shakeOrphanFiles(
          profileIds: const [],
          scriptIds: const [],
          profilesDirPath: join(root.path, 'nope'),
          scriptsDirPath: join(root.path, 'nope'),
        ),
        isEmpty,
      );
    });
  });

  group('backup and restore', () {
    late Directory home;
    late Directory staging;
    late String databasePath;

    setUp(() async {
      home = makeDir('home');
      staging = makeDir('staging');
      databasePath = join(home.path, 'database.sqlite');
    });

    Future<void> seedDatabase() async {
      final database = db.Database(NativeDatabase(File(databasePath)));
      await database.profilesDao.putAll([
        const Profile(
          id: 1,
          label: 'Backed up',
          autoUpdateDuration: Duration.zero,
        ).toCompanion(),
      ]);
      await database.scriptsDao.setAll([
        Script(id: 2, label: 'Script', lastUpdateTime: DateTime(2026)),
      ]);
      await database.close();
    }

    Future<String> backup({
      Map<String, Object?> configMap = const {'version': 1},
      List<String>? entries,
    }) async {
      entries ??= BackupEntries.of(profileIds: const [1], scriptIds: const [2]);
      final archivePath = join(root.path, 'archive', '$uniqueId.zip');
      await writeBackupArchive(
        archivePath: archivePath,
        configMap: configMap,
        databaseSnapshotPath: databasePath,
        homeDirPath: home.path,
        entries: entries,
      );
      return archivePath;
    }

    Future<String> zipOf(Map<String, List<int>> files) async {
      final archivePath = join(root.path, 'archive', '$uniqueId.zip');
      final encoder = ZipFileEncoder()..create(archivePath);
      for (final MapEntry(:key, :value) in files.entries) {
        encoder.addArchiveFile(ArchiveFile.bytes(key, value));
      }
      await encoder.close();
      return archivePath;
    }

    Future<MigrationData> restore(String archivePath) {
      return readBackupArchive(
        archivePath: archivePath,
        stagingDirPath: staging.path,
      );
    }

    Matcher failsWith(BackupFailure failure) => throwsA(
      isA<BackupException>().having(
        (error) => error.failure,
        'failure',
        failure,
      ),
    );

    test('the archive carries the database, the config and only the listed '
        'files', () async {
      await seedDatabase();
      writeFile(join(home.path, 'profiles', '1.json'), 'proxies: []');
      writeFile(join(home.path, 'profiles', '1.override.json'), '{}');
      writeFile(join(home.path, 'profiles', '1.extend.json'), '{}');
      writeFile(join(home.path, 'profiles', '9.json'), 'not listed');
      writeFile(join(home.path, 'profiles', '9.override.json'), '{}');
      writeFile(join(home.path, 'scripts', '2.js'), 'body');
      writeFile(join(home.path, singBoxAdvancedFileName), '{}');

      final archivePath = await backup();

      final names = ZipDecoder()
          .decodeStream(InputFileStream(archivePath))
          .files
          .map((file) => file.name)
          .toSet();
      expect(names, {
        backupDatabaseName,
        configJsonName,
        'profiles/1.json',
        'profiles/1.override.json',
        'profiles/1.extend.json',
        'scripts/2.js',
        singBoxAdvancedFileName,
      });
    });

    test('the archive carries the rule sets of the sing-box directory and '
        'leaves its cache', () async {
      await seedDatabase();
      final singBox = join(home.path, singBoxDirectoryName);
      writeFile(join(singBox, 'rule-sets', 'geosite-cn.srs'), 'srs');
      writeFile(join(singBox, 'rule-sets', 'nested', 'ads.json'), '{}');
      writeFile(join(singBox, 'own', 'named.srs'), 'named');
      writeFile(join(singBox, 'tags', 'x.srs'), 'x');
      writeFile(join(singBox, 'absolute.json'), '{}');
      writeFile(join(singBox, 'unnamed.srs'), 'unnamed');
      writeFile(join(singBox, 'cache.db'), 'cache');
      final outside = join(root.path, 'outside.srs');
      writeFile(outside, 'outside');
      Map<String, Object?> local(String tag, String path) => {
        'type': 'local',
        'tag': tag,
        'path': path,
      };
      writeFile(
        join(home.path, 'profiles', '1.json'),
        jsonEncode({
          'route': {
            'rule_set': [
              local('a', 'own/named.srs'),
              local('b', join(singBox, 'absolute.json')),
              local('c', outside),
              local('d', 'missing.srs'),
              {'type': 'local', 'tag': ['x', 'y'], 'path': 'tags/{tag}.srs'},
              {'type': 'remote', 'tag': 'e', 'path': 'unnamed.srs'},
            ],
          },
        }),
      );

      final archivePath = await backup();

      final names = ZipDecoder()
          .decodeStream(InputFileStream(archivePath))
          .files
          .map((file) => file.name)
          .where((name) => name.startsWith('$singBoxDirectoryName/'))
          .toSet();
      expect(names, {
        'sing-box/rule-sets/geosite-cn.srs',
        'sing-box/rule-sets/nested/ads.json',
        'sing-box/own/named.srs',
        'sing-box/tags/x.srs',
        'sing-box/absolute.json',
      });
    });

    test('a staged sing-box file is a rule set inside its directory', () {
      const isSingBoxFile = BackupEntries.isSingBoxFile;
      expect(isSingBoxFile('sing-box/rule-sets/a.srs'), isTrue);
      expect(isSingBoxFile('sing-box/a.json'), isTrue);
      expect(isSingBoxFile('sing-box/cache.db'), isFalse);
      expect(isSingBoxFile('sing-box/../a.json'), isFalse);
      expect(isSingBoxFile('profiles/1.json'), isFalse);
    });

    test('restoring returns the rows and stages the files', () async {
      await seedDatabase();
      writeFile(join(home.path, 'profiles', '1.json'), 'proxies: []');
      writeFile(join(home.path, 'profiles', '1.override.json'), '{"log":{}}');
      writeFile(join(home.path, 'profiles', '1.extend.json'), '{"dns":{}}');
      writeFile(join(home.path, 'scripts', '2.js'), 'body');
      writeFile(join(home.path, singBoxAdvancedFileName), '{"rules":{}}');
      final archivePath = await backup();

      final data = await restore(archivePath);

      expect(data.snapshot!.profiles.single.label, 'Backed up');
      expect(data.snapshot!.scripts.single.label, 'Script');
      expect(data.configMap?['version'], 1);
      expect(
        BackupEntries.ofData(data.snapshot!).map(
          (entry) => File(
            BackupEntries.resolve(staging.path, entry),
          ).readAsStringSync(),
        ),
        ['proxies: []', '{"log":{}}', '{"dns":{}}', 'body', '{"rules":{}}'],
      );
    });

    test('an archive without a data version is rejected', () async {
      final archivePath = await zipOf({
        configJsonName: utf8.encode(json.encode({'version': 0})),
      });

      await expectLater(restore(archivePath), failsWith(BackupFailure.invalid));
    });

    test(
      'an entry that climbs out of the staging directory is dropped',
      () async {
        final archivePath = await zipOf({
          configJsonName: utf8.encode(json.encode({'version': 1})),
          '../escaped.txt': utf8.encode('outside'),
        });

        await restore(archivePath);

        expect(
          File(join(staging.parent.path, 'escaped.txt')).existsSync(),
          isFalse,
        );
      },
    );

    test('an archive without a config document is rejected', () async {
      final archivePath = await zipOf({'unrelated.txt': utf8.encode('x')});

      await expectLater(restore(archivePath), failsWith(BackupFailure.invalid));
    });

    test('a file that is not a zip archive is rejected', () async {
      final archivePath = writeFile(
        join(root.path, 'archive', '$uniqueId.zip'),
        'not a zip',
      ).path;

      await expectLater(restore(archivePath), failsWith(BackupFailure.invalid));
    });

    test('a config from a newer data version is rejected', () async {
      final archivePath = await zipOf({
        configJsonName: utf8.encode(
          json.encode({'version': Migration.currentVersion + 1}),
        ),
      });

      await expectLater(
        restore(archivePath),
        failsWith(BackupFailure.newerVersion),
      );
    });

    test('a database from a newer schema is rejected', () async {
      await seedDatabase();
      final raw = db.Database(NativeDatabase(File(databasePath)));
      await raw.customStatement(
        'PRAGMA user_version = ${raw.schemaVersion + 1}',
      );
      await raw.close();
      final archivePath = await backup();

      await expectLater(
        restore(archivePath),
        failsWith(BackupFailure.newerVersion),
      );
    });

    test('an archive without a database yields just the config', () async {
      final archivePath = await zipOf({
        configJsonName: utf8.encode(json.encode({'version': 1})),
      });

      final data = await restore(archivePath);

      expect(data.configMap?['version'], 1);
      expect(data.snapshot, isNull);
    });

    test('export refuses more entries than an import accepts', () async {
      await seedDatabase();
      final entries = [
        for (var i = 0; i < maxBackupEntries; i++) 'profiles/$i.json',
      ];
      for (final entry in entries) {
        writeFile(join(home.path, entry), '');
      }
      final archivePath = join(root.path, 'archive', '$uniqueId.zip');

      await expectLater(
        writeBackupArchive(
          archivePath: archivePath,
          configMap: const {'version': 1},
          databaseSnapshotPath: databasePath,
          homeDirPath: home.path,
          entries: entries,
        ),
        failsWith(BackupFailure.tooManyEntries),
      );
      expect(File(archivePath).existsSync(), isFalse);
    });
  });
}
