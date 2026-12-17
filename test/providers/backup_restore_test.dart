import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/common/dav_client.dart';
import 'package:mew_box/database/backup.dart';
import 'package:mew_box/database/database.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/action.dart';
import 'package:mew_box/providers/config.dart';
import 'package:mew_box/providers/core.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/app_paths.dart';
import '../helpers/core_mocks.dart';
import '../helpers/preferences.dart';

enum _Source { local, webDAV }

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory home;
  late File archive;
  late File target;
  late ProviderContainer container;

  ProviderContainer restoreContainer() {
    final mocks = coreMocks();
    return ProviderContainer(
      overrides: [coreHandlerProvider.overrideWithValue(mocks.controller)],
    )..listen(configProvider, (_, _) {});
  }

  setUpAll(() async {
    await mockPreferences({'version': 1});
    loadAppLocalizations(const Locale('en'));
  });

  setUp(() async {
    home = await Directory.systemTemp.createTemp('backup-restore-');
    addTearDown(() => home.delete(recursive: true));
    await useAppPaths(home);
    archive = File(join(home.path, 'source.zip'));
    target = File(join(home.path, 'target.sqlite'));
    final previous = database;
    database = Database.onFile(target);
    addTearDown(() async {
      await database.close();
      database = previous;
    });
    container = restoreContainer();
    addTearDown(container.dispose);
  });

  Future<void> reopen() async {
    await database.close();
    database = Database.onFile(target);
  }

  Future<bool> restore(
    _Source source,
    RestoreOption option,
    RestoreStrategy strategy,
  ) async {
    container
        .read(appSettingProvider.notifier)
        .update((state) => state.copyWith(restoreStrategy: strategy));
    final action = container.read(backupActionProvider.notifier);
    if (source == _Source.local) {
      return action.restore(option, (_) async => archive.path);
    }
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final client = DAVClient(
      DAVProps(uri: 'http://127.0.0.1:${server.port}', user: ''),
    );
    server.listen((request) async {
      expect(request.method, 'GET');
      expect(request.uri.path, client.backupFile);
      await archive.openRead().pipe(request.response);
    });
    final overrides = HttpOverrides.current;
    HttpOverrides.global = null;
    try {
      return await action.restore(option, (downloadPath) async {
        await client.download(downloadPath);
        return downloadPath;
      });
    } finally {
      HttpOverrides.global = overrides;
      await server.close(force: true);
    }
  }

  for (final source in _Source.values) {
    for (final option in RestoreOption.values) {
      test(
        'negative version with empty database via ${source.name} ${option.name}',
        () async {
          final empty = join(home.path, 'empty.sqlite');
          await database.customStatement('VACUUM INTO ?', [empty]);
          await writeBackupArchive(
            archivePath: archive.path,
            configMap: const {
              'version': -1,
              'excludeSSIDs': ['incoming'],
            },
            databaseSnapshotPath: empty,
            homeDirPath: home.path,
            entries: const [],
          );
          const profile = Profile(
            id: 9,
            label: 'Target',
            autoUpdateDuration: Duration.zero,
          );
          await database.profilesDao.putAll([profile.toCompanion()]);
          final file = File(await appPath.getProfilePath('9'));
          await file.safeWriteAsString('kept');
          container.read(excludeSSIDsProvider.notifier).value = ['target'];
          MessageException? failure;
          try {
            await restore(source, option, RestoreStrategy.override);
          } on MessageException catch (error) {
            failure = error;
          }
          await reopen();
          expect(await database.profilesDao.query().get(), [profile]);
          expect(container.read(excludeSSIDsProvider), ['target']);
          expect(await file.readAsString(), 'kept');
          expect(failure?.message, currentAppLocalizations.invalidBackupFile);
        },
      );
    }
  }
}
