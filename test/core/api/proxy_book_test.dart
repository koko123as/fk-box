import 'package:mew_box/core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/core_mocks.dart';

GroupInfo _group(String name, {String? now}) => GroupInfo(
  name: name,
  type: 'Selector',
  now: now,
  testUrl: '',
  hidden: false,
  icon: '',
  emptyFallback: '',
);

NodeInfo _node(String name, {String type = 'ss'}) =>
    NodeInfo(name: name, type: type);

void main() {
  late ProxyBook book;

  setUp(() {
    book = ProxyBook()
      ..apply(
        DecodedProxiesReset(
          ProxyGroupsDto(
            order: const ['G'],
            groups: [_group('G', now: 'a')],
            nodes: [_node('a'), _node('b')],
          ),
        ),
      );
  });

  test('a Core with no config lists nothing and leaves nothing behind', () {
    book.apply(const DecodedProxiesReset(ProxyGroupsDto()));

    expect(book.order, isEmpty);
    expect(book.groupOf('G'), isNull);
    expect(book.nodeOf('a'), isNull);

    book.apply(
      DecodedProxiesReset(
        ProxyGroupsDto(order: const ['H'], groups: [_group('H')]),
      ),
    );

    expect(book.order, ['H']);
    expect(book.groupOf('H')?.name, 'H');
    expect(book.groupOf('G'), isNull);
    expect(book.nodeOf('b'), isNull);
  });

  test('a snapshot replaces everything', () {
    book.apply(
      DecodedProxiesReset(
        ProxyGroupsDto(order: const ['H'], groups: [_group('H')]),
      ),
    );

    expect(book.order, ['H']);
    expect(book.groupOf('H')?.name, 'H');
    expect(book.groupOf('G'), isNull);
    expect(book.nodeOf('a'), isNull);
    expect(book.nodeOf('b'), isNull);
  });
}
