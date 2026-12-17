import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/core.dart';
import 'package:mew_box/database/database.dart' as db;
import 'package:mew_box/models/models.dart';
import 'package:mew_box/providers/providers.dart';
import 'package:mew_box/state.dart';
import 'package:flutter/widgets.dart' show Locale, debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' show join;
import 'package:riverpod/riverpod.dart';

import '../helpers/app_paths.dart';
import '../helpers/core_mocks.dart';
import '../helpers/test_profiles.dart';

class _Setup extends SetupAction {
  int applies = 0;

  @override
  void applyProfileDebounce({bool silence = false, bool force = false}) {
    applies++;
  }
}

void main() {
  late Directory home;
  late File sqlite;
  late db.Database store;
  late ProviderContainer container;
  late _Setup setup;
  late CoreMocks mocks;
  late HttpServer server;
  final holds =
      <String, ({Completer<void> arrived, Completer<void> release})>{};
  ({Completer<void> arrived, Completer<void> release}) hold(String key) =>
      holds[key] = (arrived: Completer(), release: Completer());
  final requests = <String>[];
  final bodies = <String, String>{};
  final old = DateTime.utc(2000);
  String url(String key) => 'http://127.0.0.1:${server.port}/$key';
  late String blocked;

  setUpAll(() {
    loadAppLocalizations(const Locale('en'));
    globalState.packageInfo = PackageInfo(
      appName: 'MewBox',
      packageName: 'com.season.box',
      version: '1.0.0',
      buildNumber: '1',
    );
  });

  setUp(() async {
    final overrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = overrides);
    home = await Directory.systemTemp.createTemp('resources');
    addTearDown(() => home.delete(recursive: true));
    await useAppPaths(home);
    final previous = db.database;
    sqlite = File('${home.path}/resources.sqlite');
    store = db.database = db.Database.onFile(sqlite);
    addTearDown(() async {
      db.database = previous;
      await store.close();
    });
    setup = _Setup();
    mocks = coreMocks();
    final profile = Profile.normal().copyWith(scriptId: 2);
    container = ProviderContainer(
      overrides: [
        currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
        profilesProvider.overrideWith(
          () => TestProfiles([profile, Profile.normal().copyWith(scriptId: 2)]),
        ),
        coreHandlerProvider.overrideWith((_) => mocks.controller),
        setupActionProvider.overrideWith(() => setup),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    container.listen(patchClashConfigProvider, (_, _) {});
    requests.clear();
    bodies
      ..clear()
      ..addAll({'a': 'first', 'u': 'stale', 'v': 'new'});
    blocked = 'a';
    holds.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() async {
      for (final gate in holds.values) {
        if (!gate.release.isCompleted) gate.release.complete();
      }
      await server.close(force: true);
    });
    server.listen((request) async {
      final key = request.uri.pathSegments.single;
      requests.add(key);
      final gate = holds[key];
      if (gate != null && !gate.arrived.isCompleted) {
        gate.arrived.complete();
        await gate.release.future;
      }
      if (!bodies.containsKey(key)) {
        request.response.statusCode = HttpStatus.notFound;
      }
      request.response.write(bodies[key]);
      await request.response.close();
    });
  });

  Future<void> during(Future<void> work, Future<void> Function() edit) async {
    final (:arrived, :release) = hold(blocked);
    try {
      await Future.any([arrived.future, work]);
      expect(arrived.isCompleted, isTrue, reason: 'no request for $blocked');
      await edit();
    } finally {
      release.complete();
      await work;
    }
  }

  Future<void> reopen() async {
    await store.close();
    store = db.database = db.Database.onFile(sqlite);
    requests.clear();
  }

  Future<void> batch() =>
      container.read(resourcesActionProvider.notifier).autoUpdate();

  group('WSF01', () {
    late ScriptsAction action;
    late Script b;
    late File file;
    setUp(() async {
      action = container.read(scriptsActionProvider.notifier);
      b = Script(
        id: 2,
        label: 'B',
        order: 1,
        url: url('u'),
        lastUpdateTime: old,
      );
      file = File(await b.path);
      await file.writeAsStringAtomically('old');
      await store.scriptsDao.setAll([
        b.copyWith(id: 1, label: 'A', order: 0, url: url('a')),
        b,
      ]);
    });

    Future<void> checkFirst() async {
      final first = await store.scriptsDao.get(1).getSingle();
      expect(await first.content, 'first');
      expect(first.lastUpdateTime.isAfter(old), isTrue);
    }

    for (final entry in ['single', 'all', 'auto']) {
      test('F2169 $entry repairs a non-UTF-8 script', () async {
        await file.writeAsBytes([0xff]);
        when(() => mocks.api.updateGeo(any())).thenAnswer((_) async {});
        switch (entry) {
          case 'single':
            await action.updateScript(b);
          case 'all':
            await container.read(resourcesActionProvider.notifier).updateAll();
          default:
            await batch();
        }
        expect(requests, contains('u'));
        await reopen();
        final saved = await store.scriptsDao.get(b.id).getSingle();
        expect(await saved.content, 'stale');
        expect(saved.lastUpdateTime.isAfter(old), isTrue);
      });
    }

    test('queued delete keeps both the row and JS absent', () async {
      await during(batch(), () => action.deleteScript(2));
      expect(container.read(profilesProvider).map((p) => p.scriptId), [
        null,
        null,
      ]);
      await reopen();
      await checkFirst();
      expect(await store.scriptsDao.ids().get(), [1]);
      expect(await file.exists(), isFalse);
      expect(setup.applies, 1);
    });

    test('queued url change keeps the new bytes and source', () async {
      await during(batch(), () => action.changeUrl(b, url('v')));
      await reopen();
      await checkFirst();
      final row = await store.scriptsDao.get(2).getSingle();
      expect(row.url, url('v'));
      expect(await row.content, 'new');
      expect(setup.applies, 1);
      await action.updateScript(row);
      expect(requests, ['v']);
    });

    test(
      'F2136 a move commits after the old source refresh finishes first',
      () async {
        final first = hold('a');
        final updating = batch();
        await Future.any([first.arrived.future, updating]);
        expect(first.arrived.isCompleted, isTrue);
        blocked = 'v';
        final move = action.changeUrl(b, url('v'));
        await during(move, () async {
          first.release.complete();
          await updating;
          expect(requests, ['a', 'v', 'u']);
          expect(await file.readAsString(), 'stale');
        });
        await reopen();
        await checkFirst();
        final row = await store.scriptsDao.get(2).getSingle();
        expect((row.url, await row.content), (url('v'), 'new'));
        expect(await move, isTrue);
        await action.updateScript(row);
        expect(requests, ['v']);
      },
    );

    test('a move reports a conflict when the editor saved new bytes', () async {
      blocked = 'v';
      final move = action.changeUrl(b, url('v'));
      await during(move, () => action.save('B', 'own', id: b.id));
      await reopen();
      final row = await store.scriptsDao.get(2).getSingle();
      expect((row.url, await row.content), (url('u'), 'own'));
      expect(await move, isFalse);
      expect(setup.applies, 1);
      expect(await action.changeUrl(row, url('v')), isTrue);
    });

    test(
      'a move keeps a rename and a reorder without a content conflict',
      () async {
        blocked = 'v';
        final move = action.changeUrl(b, url('v'));
        await during(move, () async {
          await action.save('Mine', 'old', id: b.id);
          final rows = await store.scriptsDao.query().get();
          await store.scriptsDao.reorder(rows.reversed.toList());
        });
        await reopen();
        final row = await store.scriptsDao.get(2).getSingle();
        expect(
          (row.label, row.order, row.url, await row.content),
          ('Mine', 0, url('v'), 'new'),
        );
        expect(await move, isTrue);
      },
    );

    test(
      'an old move cannot borrow the next operation after an edit',
      () async {
        final first = hold('v');
        final stale = action.changeUrl(b, url('v'));
        await Future.any([first.arrived.future, stale]);
        expect(first.arrived.isCompleted, isTrue);
        await action.save('B', 'own', id: b.id);
        bodies['w'] = 'latest';
        blocked = 'w';
        final next = action.changeUrl(b, url('w'));
        await during(next, () async {
          first.release.complete();
          expect(await stale, isFalse);
          expect(await file.readAsString(), 'own');
          expect(container.read(isUpdatingProvider(b.updatingKey)), isTrue);
        });
        expect(await next, isTrue);
        expect(container.read(isUpdatingProvider(b.updatingKey)), isFalse);
        await reopen();
        final row = await store.scriptsDao.get(b.id).getSingle();
        expect((row.url, await row.content), (url('w'), 'latest'));
      },
    );

    test('a failed editor save does not abandon a pending move', () async {
      blocked = 'v';
      final move = action.changeUrl(b, url('v'));
      await during(move, () async {
        await store.customStatement(
          "CREATE TRIGGER stop_save BEFORE UPDATE ON scripts BEGIN SELECT RAISE(ABORT, 'blocked'); END",
        );
        await expectLater(
          action.save('Edited', 'mine', id: b.id),
          throwsA(anything),
        );
        await store.customStatement('DROP TRIGGER stop_save');
      });
      expect(await move, isTrue);
      expect(await file.readAsString(), 'new');
    });

    test('deletion while moving never recreates the script', () async {
      blocked = 'v';
      final move = action.changeUrl(b, url('v'));
      await during(move, () => action.deleteScript(2));
      await reopen();
      expect(await store.scriptsDao.ids().get(), [1]);
      expect(await file.exists(), isFalse);
      expect(await move, isFalse);
    });

    test('a refresh in flight rejects a changed url alone', () async {
      blocked = 'u';
      await during(
        action.updateScript(b),
        () => store.scripts.put(b.copyWith(url: url('v')).toCompanion()),
      );
      await reopen();
      expect(await file.readAsString(), 'old');
      expect(setup.applies, 0);
    });

    test(
      'F2192 a script saved while it waits its turn is left alone',
      () async {
        await during(batch(), () => action.save('B', 'mine', id: b.id));
        expect(requests, ['a']);
        await reopen();
        await checkFirst();
        expect(await file.readAsString(), 'mine');
      },
    );

    test('an edit during the download wins and keeps its order', () async {
      blocked = 'u';
      await during(
        action.updateScript(b),
        () => action.save('Edited', 'mine', id: 2),
      );
      await reopen();
      final row = await store.scriptsDao.get(2).getSingle();
      expect(
        (row.label, row.order, row.url, await row.content),
        ('Edited', 1, url('u'), 'mine'),
      );
      expect(setup.applies, 1);
    });

    test(
      'creating, editing and deleting a remote script owns one file',
      () async {
        await action.save('Imported', 'before', url: url('v'));
        final added = (await store.scriptsDao.query().get()).singleWhere(
          (row) => row.label == 'Imported',
        );
        await action.save('Changed', 'after', id: added.id);
        final row = await store.scriptsDao.get(added.id).getSingle();
        expect(
          (row.label, row.url, await row.content),
          ('Changed', url('v'), 'after'),
        );
        await action.deleteScript(row.id);
        await action.save('Late', 'late', id: row.id);
        expect(await store.scriptsDao.get(row.id).getSingleOrNull(), isNull);
        expect(await File(await row.path).exists(), isFalse);
      },
    );

    test('failed deletion keeps the file, bindings and database row', () async {
      await store.customStatement(
        "CREATE TRIGGER stop_delete BEFORE DELETE ON scripts BEGIN SELECT RAISE(ABORT, 'blocked'); END",
      );
      await expectLater(action.deleteScript(2), throwsA(anything));
      expect(await file.readAsString(), 'old');
      expect((await store.scriptsDao.get(2).getSingle()).label, 'B');
      expect(container.read(profilesProvider).map((p) => p.scriptId), [2, 2]);
      expect(setup.applies, 0);
    });

    test(
      'a failed write leaves the previous script and does not block the next save',
      () async {
        await store.customStatement(
          "CREATE TRIGGER stop_write BEFORE UPDATE ON scripts BEGIN SELECT RAISE(ABORT, 'blocked'); END",
        );
        await expectLater(action.save('Bad', 'bad', id: 2), throwsA(anything));
        expect(await file.readAsString(), 'old');
        expect(setup.applies, 0);
        await store.customStatement('DROP TRIGGER stop_write');
        await action.save('Good', 'ok', id: 2);
        expect(await file.readAsString(), 'ok');
        expect(setup.applies, 1);
      },
    );
  });
  group('profiles', () {
    late Profile remote;
    late File file;
    late ProfilesAction action;
    late TestProfiles profiles;

    setUp(() async {
      when(() => mocks.api.validateConfig(any())).thenAnswer((_) async => []);
      remote = Profile.normal(url: url('u')).copyWith(lastUpdateDate: old);
      profiles = container.read(profilesProvider.notifier) as TestProfiles;
      profiles.put(remote);
      file = await (await remote.file).create(recursive: true);
      await file.writeAsString('old');
      action = container.read(profilesActionProvider.notifier);
      blocked = 'u';
    });

    Profile? saved() => container.read(profilesProvider).getProfile(remote.id);

    test('a pending download validates with the current Core', () async {
      final previous = mocks;
      await during(batch(), () async {
        mocks = coreMocks();
        when(() => mocks.api.validateConfig(any())).thenAnswer((_) async => []);
        container.invalidate(coreHandlerProvider);
      });
      verifyNever(() => previous.api.validateConfig(any()));
      verify(() => mocks.api.validateConfig(any())).called(1);
      expect(await file.readAsString(), 'stale');
    });

    test('a download lands on the profile it was started for', () async {
      await batch();
      expect(requests, ['u']);
      expect(await file.readAsString(), 'stale');
      expect(saved()!.lastUpdateDate!.isAfter(old), isTrue);
    });

    test(
      'a download from a replaced URL changes neither file nor row',
      () async {
        final moved = remote.copyWith(url: url('v'));
        await during(batch(), () async => profiles.put(moved));
        expect(await file.readAsString(), 'old');
        expect(saved(), moved);
        expect(setup.applies, 0);
      },
    );

    for (final edit in ['saved', 'refused']) {
      test('F2207 a download that outlasts a $edit edit '
          '${edit == 'saved' ? 'leaves it' : 'still lands'}', () async {
        when(() => mocks.api.validateConfig(any())).thenAnswer(
          (call) async =>
              File(
                    call.positionalArguments.single as String,
                  ).readAsStringSync() ==
                  'bad'
              ? const [IssueInfo(message: 'bad')]
              : const [],
        );
        when(() => mocks.api.convertSubscription(any())).thenThrow(Exception());
        final edited = remote.copyWith(autoUpdate: false);
        await during(batch(), () async {
          final saving = action.saveContent(
            edited,
            utf8.encode(edit == 'saved' ? 'mine' : 'bad'),
          );
          edit == 'saved'
              ? await saving
              : await expectLater(saving, throwsA(isA<MessageException>()));
        });

        expect(saved()!.autoUpdate, edit != 'saved');
        expect(await file.readAsString(), edit == 'saved' ? 'mine' : 'stale');
        expect(container.read(isUpdatingProvider(remote.updatingKey)), false);
      });
    }

    group('F2224 updating every subscription by hand', () {
      late Profile later;
      late File laterFile;

      setUp(() async {
        TestWidgetsFlutterBinding.ensureInitialized();
        HttpOverrides.global = null;
        later = Profile.normal(url: url('v'));
        profiles.put(later);
        laterFile = await (await later.file).create(recursive: true);
        await laterFile.writeAsString('old');
      });

      test('leaves a config saved while an earlier one downloads', () async {
        final gate = hold('v');
        final edited = later.copyWith(autoUpdate: false);
        await during(action.updateProfiles(), () async {
          await action.saveContent(edited, utf8.encode('mine'));
          gate.release.complete();
        });

        expect(await laterFile.readAsString(), 'mine');
        expect(container.read(profileProvider(later.id))!.autoUpdate, false);
        expect(container.read(updatingKeysProvider), isEmpty);
      });

      test('refreshes one whose automatic updates are off', () async {
        profiles.put(remote.copyWith(autoUpdate: false));
        await action.updateProfiles();
        expect(await file.readAsString(), 'stale');
        expect(await laterFile.readAsString(), 'new');
      });

      test('goes on past one that fails and reports it once', () async {
        bodies.remove('u');
        final logs = <String>[];
        final previous = debugPrint;
        addTearDown(() => debugPrint = previous);
        debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');

        await action.updateProfiles();

        expect(await file.readAsString(), 'old');
        expect(await laterFile.readAsString(), 'new');
        expect(
          logs.where((line) => line.contains('banner: ')).single,
          contains(remote.realLabel),
        );
      });
    });

    test('a subscription saved while it waits its turn is not fetched by the '
        'automatic update', () async {
      final later = Profile.normal(url: url('v')).copyWith(lastUpdateDate: old);
      profiles.put(later);
      final laterFile = await (await later.file).create(recursive: true);
      await during(
        batch(),
        () => action.saveContent(later, utf8.encode('mine')),
      );
      expect(requests, ['u']);
      expect(await laterFile.readAsString(), 'mine');
    });

    test('a download for a deleted profile writes no file', () async {
      await during(action.updateProfile(remote), () => profiles.del(remote.id));
      expect(await file.exists(), isFalse);
      expect(saved(), isNull);
    });
  });
  group('WSF02', () {
    late IconSetsAction action;
    late IconSet b;
    String gallery(String key) =>
        '{"icons":[{"url":"https://example.com/$key.png"}]}';
    setUp(() async {
      action = container.read(iconSetsActionProvider.notifier);
      b = IconSet(
        id: 2,
        name: 'B',
        order: 1,
        url: url('u'),
        icons: parseIconSet(gallery('initial')).icons,
        lastUpdateTime: old,
      );
      await store.iconSetsDao.putAll([
        b.copyWith(id: 1, name: 'A', order: 0, url: url('a')).toCompanion(),
        b.toCompanion(),
      ]);
      for (final key in bodies.keys.toList()) {
        bodies[key] = gallery(key);
      }
    });

    Future<List<IconSet>> saved() async {
      await reopen();
      final rows = await store.iconSetsDao.query().get();
      expect(
        rows.singleWhere((item) => item.id == 1).cover,
        endsWith('/a.png'),
      );
      return rows;
    }

    Future<void> restoreDuring(Future<void> work, IconSet restored) async {
      late IconSet snapshot;
      await during(work, () async {
        final a = (await store.iconSetsDao.query().get()).singleWhere(
          (item) => item.id == 1,
        );
        await store.transaction(() async {
          await store.batch((batch) {
            batch.deleteAll(store.iconSets);
            batch.insertAllOnConflictUpdate(store.iconSets, [
              restored.copyWith(order: 0, name: 'Restored').toCompanion(),
              a.copyWith(order: 1).toCompanion(),
            ]);
          });
        });
        snapshot = (await store.iconSetsDao.query().get()).first;
        expect(
          (snapshot.id, snapshot.url, snapshot.cover),
          (b.id, b.url, restored.cover),
        );
      });
      await reopen();
      final rows = await store.iconSetsDao.query().get();
      expect(rows.map((row) => row.id), [2, 1]);
      expect(rows.first, snapshot);
    }

    for (final entry in ['single', 'all', 'automatic', 'reimport']) {
      test(
        'F2141 $entry refresh cannot overwrite restored icons at the same time',
        () async {
          when(() => mocks.api.updateGeo(any())).thenAnswer((_) async {});
          final resources = container.read(resourcesActionProvider.notifier);
          blocked = 'u';
          final work = switch (entry) {
            'single' => resources.updateIconSet(b),
            'all' => resources.updateAll(),
            'automatic' => batch(),
            _ => action.importUrl(b.url, name: 'Import'),
          };
          await restoreDuring(
            work,
            b.copyWith(icons: parseIconSet(gallery('restored')).icons),
          );
        },
      );
    }

    test('F2141 restored time alone invalidates a download', () async {
      blocked = 'u';
      await restoreDuring(
        action.sync(b),
        b.copyWith(lastUpdateTime: DateTime.utc(2001)),
      );
    });

    test('a gallery without a timestamp can still refresh', () async {
      final initial = b.copyWith(lastUpdateTime: null);
      await store.iconSetsDao.putAll([initial.toCompanion()]);
      final saved = await action.sync(initial);
      expect(saved?.cover, endsWith('/u.png'));
      expect(saved?.lastUpdateTime, isNotNull);
    });

    test(
      'only a URL change invalidates an otherwise identical snapshot',
      () async {
        blocked = 'u';
        await during(action.sync(b), () async {
          await store.iconSetsDao.putAll([
            b.copyWith(url: url('v')).toCompanion(),
          ]);
        });
        await reopen();
        final row = (await store.iconSetsDao.query().get()).last;
        expect((row.url, row.cover), (url('v'), b.cover));
      },
    );

    test('explicit migration survives a same-source refresh', () async {
      blocked = 'v';
      await during(
        action.edit(b, 'Moved', url: url('v')),
        () => action.sync(b),
      );
      await reopen();
      final row = (await store.iconSetsDao.query().get()).last;
      expect((row.url, row.name), (url('v'), 'Moved'));
      expect(row.cover, endsWith('/v.png'));
    });

    test('queued deletion leaves the gallery absent', () async {
      await during(batch(), () async {
        await store.iconSets.remove((t) => t.id.equals(b.id));
      });
      expect((await saved()).map((row) => row.id), [1]);
    });

    test('queued migration keeps icons and timestamp from V', () async {
      late IconSet moved;
      await during(batch(), () async {
        await action.edit(b, 'New', url: url('v'));
        moved = (await store.iconSetsDao.query().get()).last;
      });
      final row = (await saved()).last;
      expect(row.cover, endsWith('/v.png'));
      expect(row, moved);
      expect(row.url, url('v'));
      await action.sync(row);
      expect(requests, ['v']);
    });

    test('queued rename and reorder still take new icons', () async {
      await during(batch(), () async {
        final rows = await store.iconSetsDao.query().get();
        await action.edit(b, 'Mine');
        await store.iconSetsDao.reorder(rows.reversed.toList());
      });
      final row = (await saved()).singleWhere((item) => item.id == 2);
      expect((row.name, row.order), ('Mine', 0));
      expect(row.cover, endsWith('/u.png'));
      expect(row.lastUpdateTime!.isAfter(old), isTrue);
    });

    test(
      'an explicit reimport and subsequent rename preserve the downloaded icons',
      () async {
        await action.importUrl(b.url, name: 'Named');
        expect((await store.iconSetsDao.query().get()).last.name, 'Named');
        await action.edit(b, 'Renamed');
        final rows = await store.iconSetsDao.query().get();
        expect(rows, hasLength(2));
        expect(rows.last.name, 'Renamed');
        expect(rows.last.cover, endsWith('/u.png'));
      },
    );

    test('an invalid gallery leaves both the name and source alone', () async {
      bodies['v'] = '{}';
      await expectLater(
        action.edit(b, 'Changed', url: url('v')),
        throwsA(isA<MessageException>()),
      );
      await reopen();
      expect(
        (await store.iconSetsDao.query().get()).last,
        b.copyWith(lastUpdateTime: old.toLocal()),
      );
    });

    test('reimport cannot recreate an item removed during download', () async {
      blocked = 'u';
      await during(action.importUrl(b.url, name: 'Named'), () async {
        await store.iconSets.remove((t) => t.id.equals(b.id));
      });
      await reopen();
      expect((await store.iconSetsDao.query().get()).map((row) => row.id), [1]);
    });
  });
}
