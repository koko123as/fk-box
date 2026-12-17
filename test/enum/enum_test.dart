import 'dart:io';

import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/ui/ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  group('GroupType', () {
    test('parses clash group type aliases case-insensitively', () {
      expect(GroupType.parse('url-test'), GroupType.URLTest);
      expect(GroupType.parse('URLTEST'), GroupType.URLTest);
      expect(GroupType.parse('selector'), GroupType.Selector);
      expect(GroupType.parse('loadbalance'), GroupType.LoadBalance);
      expect(GroupType.parse('Smart'), GroupType.Smart);
      expect(GroupType.parse('smart'), GroupType.Smart);
    });

    test('throws for unsupported group type', () {
      expect(() => GroupType.parse('unknown'), throwsUnimplementedError);
    });
  });

  group('GroupTypeExtension', () {
    test('maps display names back to enum values', () {
      expect(GroupTypeExtension.getGroupType('Selector'), GroupType.Selector);
      expect(GroupTypeExtension.getGroupType('URLTest'), GroupType.URLTest);
      expect(GroupTypeExtension.getGroupType('missing'), isNull);
    });

    test('marks only computed selection types', () {
      expect(GroupType.URLTest.isComputedSelected, isTrue);
      expect(GroupType.Fallback.isComputedSelected, isTrue);
      expect(GroupType.Smart.isComputedSelected, isTrue);
      expect(GroupType.Selector.isComputedSelected, isFalse);
    });
  });

  group('KeyboardModifier', () {
    test('keeps platform key variants for paired modifiers', () {
      expect(KeyboardModifier.alt.physicalKeys, [
        PhysicalKeyboardKey.altLeft,
        PhysicalKeyboardKey.altRight,
      ]);
      expect(KeyboardModifier.meta.physicalKeys, [
        PhysicalKeyboardKey.metaLeft,
        PhysicalKeyboardKey.metaRight,
      ]);
    });
  });

  group('RuleAction', () {
    test('excludes actions that cannot be manually added', () {
      expect(RuleAction.addedRuleActions, isNot(contains(RuleAction.MATCH)));
      expect(RuleAction.addedRuleActions, isNot(contains(RuleAction.RULE_SET)));
      expect(RuleAction.addedRuleActions, isNot(contains(RuleAction.SUB_RULE)));
      expect(RuleAction.addedRuleActions, contains(RuleAction.DOMAIN));
    });

    test('identifies actions with extra params', () {
      expect(RuleAction.GEOIP.hasParams, isTrue);
      expect(RuleAction.IP_CIDR.hasParams, isTrue);
      expect(RuleAction.DOMAIN.hasParams, isFalse);
    });
  });

  group('RuleTarget', () {
    test('contains built-in target names', () {
      expect(RuleTarget.baseTargets, {
        'DIRECT',
        'REJECT',
        'REJECT-DROP',
        'PASS',
        'PASS-RULE',
        'COMPATIBLE',
      });
    });

    test('lets a rule name the GLOBAL the core adds', () {
      expect(RuleTarget.ruleTargets, {...RuleTarget.baseTargets, 'GLOBAL'});
    });
  });

  group('SupportPlatform', () {
    test('names the platform the tests run on', () {
      if (Platform.isLinux) {
        expect(SupportPlatform.currentPlatform, SupportPlatform.Linux);
      } else if (Platform.isMacOS) {
        expect(SupportPlatform.currentPlatform, SupportPlatform.MacOS);
      } else if (Platform.isWindows) {
        expect(SupportPlatform.currentPlatform, SupportPlatform.Windows);
      }
    });
  });

  group('GeoResource', () {
    test('reads each config key, the legacy geo-site included', () {
      expect(GeoResource.fromJson('mmdb'), GeoResource.MMDB);
      expect(GeoResource.fromJson('asn'), GeoResource.ASN);
      expect(GeoResource.fromJson('geosite'), GeoResource.GEOSITE);
      expect(GeoResource.fromJson('geo-site'), GeoResource.GEOSITE);
      expect(() => GeoResource.fromJson('geoip'), throwsArgumentError);
    });

    test('writes back the key it reads', () {
      for (final resource in GeoResource.values) {
        expect(GeoResource.fromJson(resource.configKey), resource);
        expect(resource.updatingKey, 'geo_resource_${resource.name}');
      }
    });
  });

  group('ServiceStartFailure', () {
    test('reads only the codes it sends', () {
      for (final failure in ServiceStartFailure.values) {
        expect(ServiceStartFailure.fromCode(failure.code), failure);
      }
      expect(ServiceStartFailure.fromCode('other'), isNull);
      expect(ServiceStartFailure.fromCode(null), isNull);
    });
  });

  testWidgets('every record tone has its colors', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      TestApp(
        child: Builder(
          builder: (built) {
            context = built;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(RecordTone.neutral.accentColor(context), isNull);
    for (final tone in RecordTone.values) {
      if (tone != RecordTone.neutral) {
        expect(tone.accentColor(context), isNotNull);
      }
      expect(tone.labelColor(context), isA<Color>());
      expect(tone.labelContainerColor(context), isA<Color>());
    }
  });

  group('ItemPosition', () {
    test('calculates simple list positions', () {
      expect(ItemPosition.get(0, 1), ItemPosition.startAndEnd);
      expect(ItemPosition.get(0, 3), ItemPosition.start);
      expect(ItemPosition.get(1, 3), ItemPosition.middle);
      expect(ItemPosition.get(2, 3), ItemPosition.end);
    });
  });
}
