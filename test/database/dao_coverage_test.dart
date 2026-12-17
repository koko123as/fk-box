import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:mew_box/database/database.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Database database;

  setUp(() {
    database = Database(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'profiles DAO round-trips fields, ordering, filenames, and setAll',
    () async {
      final first = Profile(
        id: 1,
        label: 'First',
        overrides: const ProfileOverrides(tailscaleDialerProxy: 'X'),
        currentGroupName: 'Selector',
        url: 'https://first.example',
        lastUpdateDate: DateTime(2026, 1, 2),
        autoUpdateDuration: const Duration(hours: 6),
        subscriptionInfo: const SubscriptionInfo(
          upload: 1,
          download: 2,
          total: 3,
          expire: 4,
        ),
        autoUpdate: false,
        selectedMap: const {'Selector': 'Proxy'},
        unfoldSet: const {'Selector'},
        type: ProfileType.url,
        scriptId: 7,
        order: 1,
      );
      const second = Profile(
        id: 2,
        label: 'Second',
        autoUpdateDuration: Duration.zero,
        order: 0,
      );

      await database.profilesDao.putAll([
        first.toCompanion(),
        second.toCompanion(),
      ]);

      final profiles = await database.profilesDao.query().get();
      expect(profiles.map((profile) => profile.id), [2, 1]);
      expect(profiles.last, first);
      expect(await database.profilesDao.fileNames().get(), [
        '1.yaml',
        '2.yaml',
      ]);
      expect(await database.profiles.count.getSingle(), 2);

      final replacement = first.copyWith(label: 'Replaced', order: 0);
      await database.profilesDao.setAll([replacement]);

      expect(await database.profilesDao.query().get(), [replacement]);
      expect(await database.profiles.remove((table) => table.id.equals(1)), 1);
      expect(await database.profiles.count.getSingle(), 0);
    },
  );

  test('profiles query skips a row it cannot read and keeps it', () async {
    const readable = Profile(
      id: 1,
      label: 'Readable',
      autoUpdateDuration: Duration.zero,
    );
    await database.profilesDao.putAll([readable.toCompanion()]);
    await database.customStatement(
      'INSERT INTO profiles (id, type, label, url, extend_type, '
      'auto_update_duration_millis, auto_update, selected_map, unfold_set) '
      "VALUES (2, 'future', 'Future', '', 'standard', 0, 1, '{}', '[]')",
    );

    expect(await database.profilesDao.query().get(), [readable]);
    expect(await database.profilesDao.ids().get(), [1, 2]);
  });

  test('profiles query resets damaged JSON columns of a profile', () async {
    await database.customStatement(
      'INSERT INTO profiles (id, type, label, url, extend_type, '
      'auto_update_duration_millis, auto_update, selected_map, unfold_set, '
      'subscription_info, overrides) '
      "VALUES (1, 'url', 'Damaged', '', 'standard', 0, 1, 'x', '{}', '[', '{')",
    );

    final profile = (await database.profilesDao.query().get()).single;
    expect(profile.label, 'Damaged');
    expect(profile.selectedMap, isEmpty);
    expect(profile.unfoldSet, isEmpty);
    expect(profile.subscriptionInfo, null);
    expect(profile.overrides, const ProfileOverrides());
  });

  test(
    'generated table managers create, filter, order, and update rows',
    () async {
      final date = DateTime.utc(2026, 7, 26);
      await database.managers.profiles.create(
        (row) => row(
          type: ProfileType.url,
          label: 'Managed profile',
          url: 'https://example.com/profile.yaml',
          extendType: 'standard',
          autoUpdateDurationMillis: 60000,
          autoUpdate: true,
          selectedMap: const {'Proxy': 'DIRECT'},
          unfoldSet: const {'Proxy'},
        ),
      );
      await database.managers.scripts.create(
        (row) => row(label: 'Managed script', lastUpdateTime: date),
      );
      await database.managers.iconRecords.create(
        (row) => row(url: 'https://example.com/icon.png', lastAccessed: 1),
      );

      final profiles = await database.managers.profiles
          .filter((row) => row.label.contains('Managed'))
          .orderBy((row) => row.label.asc())
          .get();
      expect(profiles.single.label, 'Managed profile');

      await database.managers.profiles
          .filter((row) => row.id.equals(profiles.single.id))
          .update((row) => row(label: const Value('Updated profile')));
      expect(
        (await database.managers.profiles
                .filter((row) => row.currentGroupName.isNull())
                .getSingle())
            .label,
        'Updated profile',
      );

      expect(
        await database.managers.scripts
            .filter((row) => row.lastUpdateTime.equals(date))
            .getSingle(),
        isA<RawScript>(),
      );
      expect(
        await database.managers.iconRecords
            .filter((row) => row.lastAccessed.equals(1))
            .getSingle(),
        isA<IconRecord>(),
      );
    },
  );

  test(
    'scripts DAO supports insert, update, lookup, filenames, and replacement',
    () async {
      final first = Script(
        id: 10,
        label: 'First',
        lastUpdateTime: DateTime(2026),
      );
      final second = Script(
        id: 11,
        label: 'Second',
        lastUpdateTime: DateTime(2026, 2),
      );

      await database.scripts.put(first.toCompanion());
      expect(await database.scriptsDao.get(10).getSingle(), first);
      expect(await database.scriptsDao.fileNames().get(), ['10.js']);

      await database.scripts.put(
        first.copyWith(label: 'Updated').toCompanion(),
      );
      expect((await database.scriptsDao.get(10).getSingle()).label, 'Updated');

      await database.scriptsDao.setAll([second]);
      expect(await database.scriptsDao.query().get(), [second]);
      expect(await database.scriptsDao.get(10).getSingleOrNull(), null);
    },
  );

  test('an override restore replaces the profiles and scripts', () async {
    const gone = Profile(id: 9, autoUpdateDuration: Duration.zero);
    const profile = Profile(
      id: 1,
      type: ProfileType.url,
      url: 'https://example.com/sub',
      autoUpdateDuration: Duration.zero,
    );
    final script = Script(
      id: 40,
      label: 'Script',
      lastUpdateTime: DateTime(2026),
    );
    await database.profilesDao.putAll([gone.toCompanion()]);

    await database.restore(
      DatabaseSnapshot(complete: true, profiles: [profile], scripts: [script]),
      isOverride: true,
    );

    expect(await database.profilesDao.query().get(), [
      profile.copyWith(order: 0),
    ]);
    expect(await database.scriptsDao.query().get(), [script]);
  });

  test(
    'a compatible restore keeps records the backup does not carry',
    () async {
      const keptProfile = Profile(id: 1, autoUpdateDuration: Duration.zero);
      await database.restore(
        const DatabaseSnapshot(complete: true, profiles: [keptProfile]),
        isOverride: true,
      );

      const backupProfile = Profile(id: 2, autoUpdateDuration: Duration.zero);
      await database.restore(
        const DatabaseSnapshot(complete: true, profiles: [backupProfile]),
      );

      expect(await database.profilesDao.ids().get(), [1, 2]);
    },
  );

  test('icon records evict down to their capacity', () async {
    final dao = database.iconRecordsDao;
    for (var index = 0; index <= dao.maxCapacity; index++) {
      await dao.put('https://example.com/$index.png');
    }

    expect(await database.iconRecords.count.getSingle(), dao.maxCapacity);
  });

  test(
    'icon records update access time, avoid duplicates, and filter queries',
    () async {
      await database.iconRecordsDao.put('https://example.com/a.png');
      await database.iconRecordsDao.put('https://example.com/a.png');
      await database.iconRecordsDao.put('https://other.com/b.png');

      final before = await database.iconRecordsDao.query('example.com');
      expect(before.map((record) => record.url), ['https://example.com/a.png']);
      final record = await database.iconRecordsDao.get(
        'https://example.com/a.png',
      );
      expect(record?.url, 'https://example.com/a.png');
      expect(await database.iconRecordsDao.get('missing'), null);
      expect(await database.iconRecords.count.getSingle(), 2);

      await database.iconRecordsDao.del('https://example.com/a.png');

      expect(
        (await database.iconRecordsDao.query('')).map((record) => record.url),
        ['https://other.com/b.png'],
      );
    },
  );

  test('icon sets round-trip their icons and keep their order', () async {
    const icons = [
      IconSetIcon(name: 'Hong_Kong.png', url: 'https://example.com/hk.png'),
      IconSetIcon(name: 'Japan.svg', url: 'https://example.com/jp.svg'),
    ];
    await database.iconSetsDao.putAll([
      const IconSet(
        id: 2,
        name: 'Second',
        icons: icons,
        order: 0,
      ).toCompanion(),
      const IconSet(
        id: 1,
        name: 'First',
        url: 'https://example.com/set.json',
      ).toCompanion(),
      const IconSet(id: 3, name: 'Unordered').toCompanion(1),
    ]);

    final iconSets = await database.iconSetsDao.query().get();

    expect(iconSets.map((iconSet) => iconSet.id), [2, 3, 1]);
    expect(iconSets.first.icons, icons);
    expect(iconSets.last.url, 'https://example.com/set.json');
  });

  test('ip qualities DAO keeps fresh records and drops expired ones', () async {
    const maxAge = Duration(days: 3);
    const stale = IpQuality(
      ip: '203.0.113.1',
      type: IpType.hosting,
      reports: [],
    );
    const current = IpQuality(
      ip: '203.0.113.2',
      type: IpType.residential,
      reports: [IpSourceReport(source: IpQualitySource.ipLocate, tor: false)],
      organization: 'Example Broadband',
      asn: 64500,
    );
    final now = DateTime.now();
    await database.ipQualities.put(
      IpQualitiesCompanion.insert(
        ip: stale.ip,
        quality: stale,
        checkedAt: now.subtract(const Duration(days: 4)),
      ),
    );

    expect(await database.ipQualitiesDao.fresh(stale.ip, maxAge), equals(null));

    await database.ipQualitiesDao.put(current, now, maxAge);

    final record = await database.ipQualitiesDao.fresh(current.ip, maxAge);
    expect(record?.quality, current);
    expect(await database.ipQualities.count.getSingle(), 1);
  });
}
