import 'dart:async';
import 'dart:io';

import 'package:mew_box/common/common.dart';
import 'package:mew_box/core/singbox/advanced.dart';
import 'package:mew_box/pages/editor.dart';
import 'package:mew_box/providers/action.dart';
import 'package:mew_box/providers/app.dart';
import 'package:mew_box/state.dart';
import 'package:mew_box/views/config/added_rules.dart';
import 'package:mew_box/views/config/advanced.dart';
import 'package:mew_box/views/config/advanced_editor.dart';
import 'package:mew_box/views/config/custom_proxies.dart';
import 'package:mew_box/views/config/dns.dart';
import 'package:mew_box/views/config/rule_sets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:prism_ui/prism_ui.dart';

import '../helpers/app_paths.dart';
import '../helpers/context_menu.dart';
import '../helpers/test_app.dart';

class _MemoryProfilesAction extends ProfilesAction {
  _MemoryProfilesAction(this.advanced);

  SingBoxAdvanced advanced;
  final saved = <SingBoxAdvanced>[];
  Exception? failure;
  Completer<void>? gate;

  @override
  Future<SingBoxAdvanced> loadSingBoxAdvanced() async => advanced;

  @override
  Future<void> saveSingBoxAdvanced(SingBoxAdvanced next) async {
    await gate?.future;
    if (failure case final failure?) throw failure;
    saved.add(next);
    advanced = next;
  }

  @override
  Future<SingBoxTags> currentSingBoxTags() async =>
      (outbounds: ['direct', 'proxy'], ruleSets: ['geosite-cn']);
}

Future<_MemoryProfilesAction> _pump(
  WidgetTester tester,
  Widget child, [
  SingBoxAdvanced advanced = const SingBoxAdvanced(),
]) async {
  const size = Size(1400, 1000);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final action = _MemoryProfilesAction(advanced);
  final container = ProviderContainer(
    overrides: [profilesActionProvider.overrideWith(() => action)],
  );
  addTearDown(container.dispose);
  globalState.container = container;
  container.read(viewSizeProvider.notifier).update((_) => size);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(child: child),
    ),
  );
  await tester.pumpAndSettle();
  return action;
}

Future<void> _tapRow(WidgetTester tester, String row) async {
  if (find.text(row).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.text(row),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }
  final target = find.text(row).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String row, String text) async {
  await _tapRow(tester, row);
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).last, text);
  await tester.tap(find.text(currentAppLocalizations.submit).last);
  await tester.pumpAndSettle();
}

Future<void> _pick(WidgetTester tester, String row, String option) async {
  await _tapRow(tester, row);
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

SingBoxAdvanced _enabled(
  SingBoxAdvancedSection section, [
  Map<String, Object?> json = const {},
]) => SingBoxAdvanced({
  section.key: {'enabled': true, ...json},
});

void main() {
  final l10n = currentAppLocalizations;
  late Directory home;

  setUpAll(() async {
    home = Directory.systemTemp.createTempSync('mewbox-advanced-');
    await useAppPaths(home);
  });

  tearDownAll(() {
    if (home.existsSync()) home.deleteSync(recursive: true);
  });

  for (final (title, view) in [
    ('DNS', DnsView),
    (l10n.addedRules, AddedRulesView),
    (l10n.proxies, CustomProxiesView),
    (l10n.ruleSets, RuleSetsView),
  ]) {
    testWidgets('advanced configuration opens $view', (tester) async {
      await _pump(tester, const AdvancedConfigView());

      await _tapRow(tester, title);

      expect(find.byType(view), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  group('DNS', () {
    testWidgets('switches on and keeps the servers typed', (tester) async {
      final action = await _pump(tester, const DnsView());

      await _tapRow(tester, l10n.globalAdvancedSwitch);
      await _type(
        tester,
        l10n.dnsNameservers,
        'https://dns.google/dns-query, 1.1.1.1',
      );
      await _type(tester, l10n.dnsBootstrap, '223.5.5.5');

      const dns = SingBoxAdvancedSection.dns;
      expect(action.advanced.enabled(dns), isTrue);
      expect(action.advanced.strings(dns, 'nameservers'), [
        'https://dns.google/dns-query',
        '1.1.1.1',
      ]);
      expect(action.advanced.text(dns, 'bootstrap'), '223.5.5.5');
      expect(find.text('https://dns.google/dns-query, 1.1.1.1'), findsOne);
    });

    testWidgets('refuses a server it cannot read', (tester) async {
      final action = await _pump(tester, const DnsView());

      await _type(tester, l10n.dnsNameservers, 'ftp://dns.test');

      expect(find.text(l10n.urlTip('ftp://dns.test')), findsOne);
      expect(action.saved, isEmpty);
    });

    testWidgets('writes an option only once one is picked', (tester) async {
      final action = await _pump(
        tester,
        const DnsView(),
        _enabled(SingBoxAdvancedSection.dns),
      );

      await _pick(tester, l10n.dnsStrategy, 'ipv4_only');
      await _pick(tester, l10n.dnsDisableCache, l10n.disabled);
      await _type(tester, l10n.dnsCacheCapacity, '4096');
      await _tapRow(tester, 'Fake-IP');
      await _type(tester, l10n.fakeIpFilter, 'lan, local');

      const dns = SingBoxAdvancedSection.dns;
      expect(action.advanced.value(dns, 'strategy'), 'ipv4_only');
      expect(action.advanced.value(dns, 'disable_cache'), isFalse);
      expect(action.advanced.value(dns, 'cache_capacity'), 4096);
      expect(action.advanced.value(dns, 'fakeip'), isTrue);
      expect(action.advanced.strings(dns, 'fakeip_filter'), ['lan', 'local']);

      await _pick(tester, l10n.dnsStrategy, l10n.defaultText);
      expect(action.advanced.value(dns, 'strategy'), isNull);
    });

    SingBoxAdvancedEditor<DnsView> editorOf(WidgetTester tester) =>
        tester.state(find.byType(DnsView)) as SingBoxAdvancedEditor<DnsView>;

    testWidgets('a save keeps what another page wrote since this one '
        'opened', (tester) async {
      const dns = SingBoxAdvancedSection.dns;
      const rules = SingBoxAdvancedSection.rules;
      final action = await _pump(tester, const DnsView(), _enabled(dns));
      action.advanced = action.advanced.put(rules, 'enabled', true);

      await _tapRow(tester, 'Fake-IP');

      expect(action.advanced.enabled(rules), isTrue);
      expect(action.advanced.value(dns, 'fakeip'), isTrue);
      expect(editorOf(tester).advanced?.enabled(rules), isTrue);
    });

    testWidgets('saves made together each keep the other', (tester) async {
      const dns = SingBoxAdvancedSection.dns;
      final action = await _pump(tester, const DnsView(), _enabled(dns));
      final gate = action.gate = Completer<void>();
      final editor = editorOf(tester);

      final saves = [
        editor.put('fakeip', true),
        editor.put('bootstrap', '223.5.5.5'),
      ];
      await tester.pump();
      gate.complete();
      await tester.pumpAndSettle();

      expect(await Future.wait(saves), [true, true]);
      expect(action.advanced.value(dns, 'fakeip'), isTrue);
      expect(action.advanced.text(dns, 'bootstrap'), '223.5.5.5');
      expect(action.saved, hasLength(2));
    });

    testWidgets('edits its servers as JSON', (tester) async {
      await _pump(tester, const DnsView());

      await _tapRow(tester, l10n.extendDnsServers);

      expect(find.byType(EditorPage), findsOneWidget);
    });

    testWidgets('keeps nothing sing-box refuses', (tester) async {
      final action = await _pump(tester, const DnsView());
      action.failure = Exception('refused');

      await _tapRow(tester, l10n.globalAdvancedSwitch);

      expect(action.saved, isEmpty);
      expect(action.advanced.isEmpty, isTrue);
    });
  });

  group('Added rules', () {
    testWidgets('adds a rule through the form', (tester) async {
      final action = await _pump(
        tester,
        const AddedRulesView(),
        _enabled(SingBoxAdvancedSection.rules),
      );

      await tester.tap(find.byTooltip(l10n.add));
      await tester.pumpAndSettle();
      await _type(tester, l10n.content, 'ads.test, track.test');
      await _pick(tester, l10n.outbound, 'proxy');
      await tester.tap(find.text(l10n.save).last);
      await tester.pumpAndSettle();

      expect(action.advanced.objects(SingBoxAdvancedSection.rules, 'items'), [
        {
          'domain_suffix': ['ads.test', 'track.test'],
          'outbound': 'proxy',
        },
      ]);
      expect(find.text('domain_suffix: ads.test, track.test'), findsOne);
    });

    testWidgets('a rule without content is not added', (tester) async {
      final action = await _pump(tester, const AddedRulesView());

      await tester.tap(find.byTooltip(l10n.add));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.save).last);
      await tester.pumpAndSettle();

      expect(find.text(l10n.emptyTip(l10n.content)), findsOne);
      expect(action.saved, isEmpty);
    });

    testWidgets('edits and deletes a kept rule', (tester) async {
      final action = await _pump(
        tester,
        const AddedRulesView(),
        _enabled(SingBoxAdvancedSection.rules, {
          'items': [
            {'port': 53, 'action': 'hijack-dns'},
            {
              'type': 'logical',
              'mode': 'or',
              'rules': <Object?>[],
              'outbound': 'direct',
            },
          ],
        }),
      );

      await tester.tap(find.text('port: 53'));
      await tester.pumpAndSettle();
      await _pick(tester, l10n.action, 'reject');
      await tester.tap(find.text(l10n.save).last);
      await tester.pumpAndSettle();
      expect(
        action.advanced.objects(SingBoxAdvancedSection.rules, 'items').first,
        {
          'port': [53],
          'action': 'reject',
        },
      );

      await rightClick(tester, find.text('port: 53'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.delete).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.delete).last);
      await tester.pumpAndSettle();
      expect(
        action.advanced.objects(SingBoxAdvancedSection.rules, 'items'),
        hasLength(1),
      );
    });

    testWidgets('a rule the form cannot show opens as JSON', (tester) async {
      await _pump(
        tester,
        const AddedRulesView(),
        _enabled(SingBoxAdvancedSection.rules, {
          'items': [
            {
              'domain': ['a.test'],
              'port': [443],
              'outbound': 'direct',
            },
          ],
        }),
      );

      await tester.tap(find.textContaining('a.test'));
      await tester.pumpAndSettle();

      expect(find.byType(EditorPage), findsOneWidget);
    });
  });

  group('Custom proxies', () {
    testWidgets('lists the proxies and joins them to selectors', (
      tester,
    ) async {
      final action = await _pump(
        tester,
        const CustomProxiesView(),
        _enabled(SingBoxAdvancedSection.proxies, {
          'outbounds': [
            {'type': 'socks', 'tag': 'home'},
          ],
          'endpoints': [
            {'type': 'wireguard', 'tag': 'wg'},
          ],
        }),
      );

      expect(find.text('home'), findsOne);
      expect(find.text('wireguard'), findsOne);

      await _tapRow(tester, l10n.joinSelectors);
      expect(
        action.advanced.value(SingBoxAdvancedSection.proxies, 'join_selectors'),
        isTrue,
      );

      await tester.tap(find.text('home'));
      await tester.pumpAndSettle();
      expect(find.byType(EditorPage), findsOneWidget);
    });
  });

  group('Rule sets', () {
    testWidgets('adds a remote rule set through the form', (tester) async {
      final action = await _pump(tester, const RuleSetsView());

      await tester.tap(find.byTooltip(l10n.add));
      await tester.pumpAndSettle();
      await _type(tester, l10n.tag, 'ads');
      await _type(tester, l10n.url, 'https://a.test/ads.srs');
      await _pick(tester, l10n.downloadDetour, 'proxy');
      await _type(tester, l10n.interval, '1d');
      await tester.tap(find.text(l10n.save).last);
      await tester.pumpAndSettle();

      expect(
        action.advanced.objects(SingBoxAdvancedSection.ruleSets, 'items'),
        [
          {
            'tag': 'ads',
            'type': 'remote',
            'format': 'binary',
            'url': 'https://a.test/ads.srs',
            'download_detour': 'proxy',
            'update_interval': '1d',
          },
        ],
      );
      expect(find.text('remote · binary'), findsOne);
    });

    testWidgets('a local one needs its path and a free tag', (tester) async {
      final action = await _pump(
        tester,
        const RuleSetsView(),
        _enabled(SingBoxAdvancedSection.ruleSets, {
          'items': [
            {
              'tag': 'ads',
              'type': 'local',
              'format': 'source',
              'path': 'ads.json',
            },
          ],
        }),
      );

      await tester.tap(find.byTooltip(l10n.add));
      await tester.pumpAndSettle();
      await _pick(tester, l10n.entryType, 'local');
      await _type(tester, l10n.tag, 'ads');
      await tester.tap(find.text(l10n.save).last);
      await tester.pumpAndSettle();
      expect(find.text(l10n.existsTip(l10n.tag)), findsOne);

      await _type(tester, l10n.tag, 'cn');
      await tester.tap(find.text(l10n.save).last);
      await tester.pumpAndSettle();
      expect(find.text(l10n.emptyTip(l10n.ruleSetPath)), findsOne);
      expect(action.saved, isEmpty);

      Navigator.of(tester.element(find.byType(SingBoxRuleSetForm))).pop();
      await tester.pumpAndSettle();
      await rightClick(tester, find.text('ads'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.edit).last);
      await tester.pumpAndSettle();
      expect(find.text('ads.json'), findsOne);
    });

    testWidgets('a desktop import copies the file into the core directory', (
      tester,
    ) async {
      final core = p.join(home.path, 'import-core');
      await _pump(
        tester,
        SingBoxRuleSetForm(
          coreDirectory: core,
          pickFile: () async => (name: 'cn.json', bytes: [7]),
        ),
      );
      await _pick(tester, l10n.entryType, 'local');
      expect(find.text(l10n.ruleSetImportDesc), findsOne);

      await tester.runAsync(() async {
        await tester.tap(find.text(l10n.importFile));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();

      final path = p.join(singBoxRuleSetDirectory, 'cn.json');
      expect(find.text(path), findsOne);
      expect(find.text('source'), findsOne);
      expect(File(p.join(core, path)).readAsBytesSync(), [7]);

      await _type(tester, l10n.ruleSetPath, p.join(home.parent.path, 'x.srs'));
      expect(find.text(l10n.ruleSetOutsideTip), findsOne);
    });

    testWidgets('the list warns of a local path outside the core directory '
        'on desktop', (tester) async {
      Future<void> pumpWith(String path) => _pump(
        tester,
        RuleSetsView(key: ValueKey(path)),
        _enabled(SingBoxAdvancedSection.ruleSets, {
          'items': [
            {'tag': 'ads', 'type': 'local', 'format': 'binary', 'path': path},
          ],
        }),
      );

      await pumpWith(p.join(home.parent.path, 'ads.srs'));
      expect(
        find.textContaining(l10n.ruleSetOutsideTip),
        system.isDesktop ? findsOne : findsNothing,
      );

      await pumpWith(p.join(singBoxRuleSetDirectory, 'ads.srs'));
      expect(find.textContaining(l10n.ruleSetOutsideTip), findsNothing);
    });
  });
}
