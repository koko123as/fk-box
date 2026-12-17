import 'package:mew_box/core/api/dto.dart';
import 'package:mew_box/core/api/errors.dart';
import 'package:mew_box/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/core_mocks.dart';

void main() {
  late CoreMocks mocks;

  setUp(() {
    mocks = coreMocks();
  });

  test('warnings surface the Core error too', () async {
    when(() => mocks.api.lastWarnings()).thenThrow(
      const CoreMethodException(code: 'core_unavailable', message: ''),
    );

    await expectLater(
      mocks.controller.getConfigWarnings(),
      throwsA(isA<CoreMethodException>()),
    );
  });

  test('warnings map, and only the warning level counts', () async {
    when(() => mocks.api.lastWarnings()).thenAnswer(
      (_) async => const [
        WarningInfo(level: 'warning', path: 'proxies[12]', message: 'removed'),
        WarningInfo(level: 'info', path: 'experimental', message: 'ignored'),
      ],
    );

    final warnings = await mocks.controller.getConfigWarnings();

    expect(warnings, hasLength(2));
    expect(warnings.warnings.map((item) => item.path), ['proxies[12]']);
  });

  test('no warnings is an empty list', () async {
    when(() => mocks.api.lastWarnings()).thenAnswer((_) async => const []);

    expect(await mocks.controller.getConfigWarnings(), isEmpty);
  });
}
