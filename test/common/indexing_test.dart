import 'package:mew_box/common/indexing.dart';
import 'package:test/test.dart';

void main() {
  final indexing = Indexing();

  group('generateKeyBetween', () {
    test('returns integerZero when both bounds are null', () {
      final key = indexing.generateKeyBetween(null, null);
      expect(key, Indexing.integerZero);
    });

    test('generates key after a when b is null', () {
      const a = 'a0V';
      final key = indexing.generateKeyBetween(a, null);
      expect(key, isNotNull);
      expect(key!.compareTo(a), greaterThan(0));
    });

    test('generates key before b when a is null', () {
      const b = 'a0V';
      final key = indexing.generateKeyBetween(null, b);
      expect(key, isNotNull);
      expect(key!.compareTo(b), lessThan(0));
    });

    test('generates key between two keys', () {
      const a = 'a0V';
      const b = 'a0W';
      final key = indexing.generateKeyBetween(a, b);
      expect(key, isNotNull);
      expect(key!.compareTo(a), greaterThan(0));
      expect(key.compareTo(b), lessThan(0));
    });

    test('throws when a >= b', () {
      expect(
        () => indexing.generateKeyBetween('a0V', 'a0V'),
        throwsA(isA<Exception>()),
      );
      expect(
        () => indexing.generateKeyBetween('a0W', 'a0V'),
        throwsA(isA<Exception>()),
      );
    });

  });
}
