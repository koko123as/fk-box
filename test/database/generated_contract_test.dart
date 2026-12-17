import 'package:drift/drift.dart';
import 'package:mew_box/database/database.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('profile and script generated data classes preserve all fields', () {
    final date = DateTime.utc(2026, 7, 26);
    final profile = RawProfile(
      id: 1,
      type: ProfileType.url,
      label: 'Profile',
      currentGroupName: 'Select',
      url: 'https://example.com/profile.yaml',
      ageSecretKey: 'AGE-SECRET-KEY-1',
      lastUpdateDate: date,
      extendType: 'script',
      scriptId: 2,
      matchTarget: 'Proxy',
      exitTargets: const {'MATCH': 'Proxy'},
      autoUpdateDurationMillis: 3600000,
      subscriptionInfo: const SubscriptionInfo(
        upload: 1,
        download: 2,
        total: 3,
        expire: 4,
      ),
      autoUpdate: true,
      trustInbounds: true,
      selectedMap: const {'Select': 'DIRECT'},
      unfoldSet: const {'Select'},
      order: 3,
      overrides: const ProfileOverrides(
        dnsOverrideKeys: {DnsOverrideKey.nameserver},
      ),
    );

    expect(profile.toColumns(true), hasLength(19));
    expect(profile.toCompanion(true).toColumns(true), hasLength(19));
    expect(RawProfile.fromJson(profile.toJson()).toJson(), profile.toJson());
    expect(profile.copyWith(label: 'Next').label, 'Next');
    expect(
      profile
          .copyWithCompanion(
            const ProfilesCompanion(
              currentGroupName: Value(null),
              scriptId: Value(null),
              order: Value(9),
            ),
          )
          .order,
      9,
    );
    expect(profile.copyWith(), profile);
    expect(profile.hashCode, isNonZero);
    expect(profile.toString(), contains('Profile'));

    const emptyProfile = RawProfile(
      id: 2,
      type: ProfileType.file,
      label: 'Empty',
      url: '',
      extendType: 'standard',
      autoUpdateDurationMillis: 0,
      autoUpdate: false,
      trustInbounds: false,
      selectedMap: {},
      unfoldSet: {},
    );
    expect(emptyProfile.toColumns(true), hasLength(10));
    expect(emptyProfile.toColumns(false), hasLength(19));
    expect(emptyProfile.toCompanion(true).toColumns(true), hasLength(10));

    final insertedProfile = ProfilesCompanion.insert(
      type: ProfileType.file,
      label: 'Inserted',
      url: 'url',
      extendType: 'script',
      autoUpdateDurationMillis: 60,
      autoUpdate: true,
      selectedMap: const {},
      unfoldSet: const {},
    ).copyWith(id: const Value(8), order: const Value(1));
    expect(insertedProfile.toColumns(true), hasLength(10));
    expect(insertedProfile.toString(), contains('Inserted'));
    expect(
      ProfilesCompanion.custom(
        id: const Variable(1),
        type: const Variable('file'),
        label: const Variable('custom'),
        currentGroupName: const Variable('group'),
        url: const Variable('url'),
        ageSecretKey: const Variable('AGE-SECRET-KEY-1'),
        lastUpdateDate: Variable(date),
        extendType: const Variable('standard'),
        scriptId: const Variable(2),
        matchTarget: const Variable('Proxy'),
        autoUpdateDurationMillis: const Variable(60),
        subscriptionInfo: const Variable('{}'),
        autoUpdate: const Variable(true),
        selectedMap: const Variable('{}'),
        unfoldSet: const Variable('[]'),
        order: const Variable(1),
        overrides: const Variable('{}'),
      ).toColumns(false),
      hasLength(17),
    );

    final script = RawScript(id: 2, label: 'Script', lastUpdateTime: date);
    expect(script.toColumns(true), hasLength(3));
    expect(script.toCompanion(true).toColumns(true), hasLength(3));
    final restoredScript = RawScript.fromJson(script.toJson());
    expect(restoredScript.id, script.id);
    expect(restoredScript.label, script.label);
    expect(restoredScript.lastUpdateTime.isAtSameMomentAs(date), true);
    expect(script.copyWith(label: 'Changed').label, 'Changed');
    expect(
      script
          .copyWithCompanion(
            ScriptsCompanion(
              label: const Value('Companion'),
              lastUpdateTime: Value(date.add(const Duration(days: 1))),
            ),
          )
          .label,
      'Companion',
    );
    expect(script.toString(), contains('Script'));
    expect(script.hashCode, isNonZero);

    final scriptCompanion = ScriptsCompanion.insert(
      label: 'Inserted',
      lastUpdateTime: date,
    ).copyWith(id: const Value(3));
    expect(scriptCompanion.toColumns(true), hasLength(3));
    expect(scriptCompanion.toString(), contains('Inserted'));
    expect(
      ScriptsCompanion.custom(
        id: const Variable(1),
        label: const Variable('custom'),
        lastUpdateTime: Variable(date),
      ).toColumns(false),
      hasLength(3),
    );
  });

  test('icon generated classes preserve every field', () {
    const icon = IconRecord(
      url: 'https://example.com/icon.png',
      lastAccessed: 1,
    );
    expect(icon.toColumns(true), hasLength(2));
    expect(icon.toCompanion(true).toColumns(true), hasLength(2));
    expect(IconRecord.fromJson(icon.toJson()), icon);
    expect(icon.copyWith(lastAccessed: 2).lastAccessed, 2);
    expect(
      icon
          .copyWithCompanion(const IconRecordsCompanion(lastAccessed: Value(3)))
          .lastAccessed,
      3,
    );
    expect(icon.toString(), contains('icon.png'));
    expect(icon.hashCode, isNonZero);

    final iconCompanion = IconRecordsCompanion.insert(
      url: 'url',
      lastAccessed: 4,
    ).copyWith(rowid: const Value(1));
    expect(iconCompanion.toColumns(true), hasLength(3));
    expect(iconCompanion.toString(), contains('url'));
    expect(
      IconRecordsCompanion.custom(
        url: const Variable('url'),
        lastAccessed: const Variable(1),
        rowid: const Variable(2),
      ).toColumns(false),
      hasLength(3),
    );
  });
}
