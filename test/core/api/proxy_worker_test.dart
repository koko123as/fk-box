import 'dart:collection';

import 'package:mew_box/core/core.dart';
import 'package:mew_box/enum/enum.dart';
import 'package:mew_box/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freezed_annotation/freezed_annotation.dart'
    show EqualUnmodifiableListView;

import '../../helpers/core_mocks.dart';

GroupInfo _group(
  String name, {
  String type = 'Selector',
  String? now,
  List<String>? all,
  String testUrl = '',
  bool hidden = false,
  String icon = '',
}) => GroupInfo(
  name: name,
  type: type,
  now: now,
  all: all,
  testUrl: testUrl,
  hidden: hidden,
  icon: icon,
  emptyFallback: '',
);

NodeInfo _node(String name, {String type = 'ss', String? provider}) =>
    NodeInfo(name: name, type: type, provider: provider);

class _ThrowingGroupsDto extends ProxyGroupsDto {
  const _ThrowingGroupsDto();

  @override
  List<GroupInfo> get groups => throw const FormatException('bad groups dto');
}

class _ThrowingDelayMap extends MapBase<String, Map<String, int?>> {
  const _ThrowingDelayMap();

  @override
  Map<String, int?>? operator [](Object? key) =>
      throw StateError('delay map lookup failed');

  @override
  void operator []=(String key, Map<String, int?> value) {}

  @override
  void clear() {}

  @override
  Iterable<String> get keys => const [];

  @override
  Map<String, int?>? remove(Object? key) => null;
}

Future<List<Group>?> _build(
  ProxyWorker worker, {
  ProxiesSortType sortType = ProxiesSortType.none,
  DelayMap delayMap = const {},
  Map<String, String> selectedMap = const {},
  String defaultTestUrl = 'https://example.com/generate_204',
}) => worker.build(
  sortType: sortType,
  delayMap: delayMap,
  selectedMap: selectedMap,
  defaultTestUrl: defaultTestUrl,
);

void main() {
  late ProxyWorker worker;

  setUp(() {
    worker = ProxyWorker();
  });

  tearDown(() {
    worker.close();
  });

  test(
    'converts, filters missing members, and sorts core proxy data',
    () async {
      worker.apply(
        DecodedProxiesReset(
          ProxyGroupsDto(
            order: const ['Selector', 'Unknown'],
            groups: [
              _group(
                'Selector',
                now: 'Beta',
                all: const ['Zulu', 'Beta', 'missing'],
              ),
              _group('Unknown', type: 'Direct'),
            ],
            nodes: [
              _node('Direct', type: 'Direct'),
              _node('Zulu', type: 'Direct'),
              _node('Beta', type: 'Direct'),
            ],
          ),
        ),
      );

      final unsorted = await _build(worker, sortType: ProxiesSortType.none);
      expect(unsorted, hasLength(1));
      expect(unsorted!.single.name, 'Selector');
      expect(unsorted.single.all, isA<EqualUnmodifiableListView<Proxy>>());
      expect(identical(unsorted.single.all, unsorted.single.all), isTrue);
      expect(unsorted.single.all.map((proxy) => proxy.name), ['Zulu', 'Beta']);

      final byName = await _build(worker, sortType: ProxiesSortType.name);
      expect(byName!.single.all.map((proxy) => proxy.name), ['Beta', 'Zulu']);

      final byDelay = await _build(
        worker,
        sortType: ProxiesSortType.delay,
        delayMap: const {
          'https://example.com/generate_204': {'Zulu': 40, 'Beta': 180},
        },
      );
      expect(byDelay!.single.all.map((proxy) => proxy.name), ['Zulu', 'Beta']);

      final backToNone = await _build(worker, sortType: ProxiesSortType.none);
      expect(backToNone!.single.all.map((proxy) => proxy.name), [
        'Zulu',
        'Beta',
      ]);
    },
  );

  test(
    'owns ProxyBook in a separate isolate isolated from caller mutations',
    () async {
      worker.apply(
        DecodedProxiesReset(
          ProxyGroupsDto(
            order: const ['Warm'],
            groups: [
              _group('Warm', all: const ['Beta']),
            ],
            nodes: [_node('Beta', type: 'Direct')],
          ),
        ),
      );
      expect(await _build(worker), hasLength(1));

      final members = ['Beta'];
      worker.apply(
        DecodedProxiesReset(
          ProxyGroupsDto(
            order: const ['Selector'],
            groups: [_group('Selector', all: members)],
            nodes: [
              _node('Beta', type: 'Direct'),
              _node('Mutated', type: 'Direct'),
            ],
          ),
        ),
      );
      members.add('Mutated');

      final groups = await _build(worker);
      expect(groups!.single.all.map((proxy) => proxy.name), ['Beta']);
    },
  );

  test(
    'reports a build that answered with groups, not one that had none',
    () async {
      var built = 0;
      worker.onBuilt = () => built++;

      expect(await _build(worker), isNull);
      expect(built, 0);

      worker.apply(
        DecodedProxiesReset(
          ProxyGroupsDto(order: const ['G'], groups: [_group('G')]),
        ),
      );
      expect(await _build(worker), hasLength(1));
      expect(built, 1);
    },
  );

  test('returns null before any update and on empty Core reset', () async {
    expect(await _build(worker), isNull);

    worker.apply(
      DecodedProxiesReset(
        ProxyGroupsDto(
          order: const ['G'],
          groups: [
            _group('G', all: const ['a']),
          ],
          nodes: [_node('a')],
        ),
      ),
    );
    expect((await _build(worker))!.map((g) => g.name), ['G']);

    worker.apply(const DecodedProxiesReset(ProxyGroupsDto()));
    expect(await _build(worker), isNull);

    worker.apply(
      DecodedProxiesReset(
        ProxyGroupsDto(
          order: const ['H'],
          groups: [
            _group('H', all: const ['b']),
          ],
          nodes: [_node('b')],
        ),
      ),
    );
    final recovered = await _build(worker);
    expect(recovered!.map((g) => g.name), ['H']);
    expect(recovered.single.all.map((p) => p.name), ['b']);
  });

  test(
    'processes interleaved apply and build requests in strict FIFO order',
    () async {
      worker.apply(
        DecodedProxiesReset(
          ProxyGroupsDto(
            order: const ['First'],
            groups: [
              _group('First', all: const ['a']),
            ],
            nodes: [_node('a')],
          ),
        ),
      );
      final first = _build(worker);
      worker.apply(
        DecodedProxiesReset(
          ProxyGroupsDto(
            order: const ['Second'],
            groups: [
              _group('Second', all: const ['a']),
            ],
            nodes: [_node('a')],
          ),
        ),
      );
      worker.apply(
        DecodedProxiesReset(
          ProxyGroupsDto(
            order: const ['Third'],
            groups: [
              _group('Third', all: const ['a']),
            ],
            nodes: [_node('a')],
          ),
        ),
      );
      final third = _build(worker);

      final results = await Future.wait([first, third]);
      expect(results[0]!.map((g) => g.name), ['First']);
      expect(results[1]!.map((g) => g.name), ['Third']);
    },
  );

  test(
    'close settles in-flight builds with null and makes further calls no-ops',
    () async {
      worker.apply(
        DecodedProxiesReset(
          ProxyGroupsDto(
            order: const ['G'],
            groups: [
              _group('G', all: const ['a']),
            ],
            nodes: [_node('a')],
          ),
        ),
      );
      final inFlight = _build(worker);
      worker.close();

      expect(await inFlight.timeout(const Duration(seconds: 2)), isNull);
      worker.apply(
        DecodedProxiesReset(
          ProxyGroupsDto(
            order: const ['After'],
            groups: [
              _group('After', all: const ['a']),
            ],
            nodes: [_node('a')],
          ),
        ),
      );
      expect(await _build(worker), isNull);
      worker.close();
    },
  );

  test(
    'apply error settles in-flight build and recovers on reset',
    () async {
      worker.apply(
        DecodedProxiesReset(
          ProxyGroupsDto(
            order: const ['Initial'],
            groups: [
              _group('Initial', all: const ['a']),
            ],
            nodes: [_node('a')],
          ),
        ),
      );
      expect((await _build(worker))!.map((g) => g.name), ['Initial']);

      worker.apply(const DecodedProxiesReset(_ThrowingGroupsDto()));
      final inFlight = _build(worker);
      await expectLater(
        inFlight.timeout(const Duration(seconds: 2)),
        throwsA(isA<FormatException>()),
      );

      expect(await _build(worker), isNull);

      worker.apply(
        DecodedProxiesReset(
          ProxyGroupsDto(
            order: const ['Recovered'],
            groups: [
              _group('Recovered', all: const ['r']),
            ],
            nodes: [_node('r')],
          ),
        ),
      );
      final recovered = await _build(worker);
      expect(recovered!.map((g) => g.name), ['Recovered']);
      expect(recovered.single.all.map((p) => p.name), ['r']);
    },
  );

}
