import 'package:mew_box/core/singbox/selection.dart';
import 'package:mew_box/core/singbox/singbox_core_api.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/core_mocks.dart';

void main() {
  test('sing-box is the default core', () {
    expect(selectedProxyCore, ProxyCoreKind.singBox);
  });

  test('there is no sing-box runner for Concord', () async {
    final runner = await bundledSingBoxRunner(core: ProxyCoreKind.concord);

    expect(runner, isNull);
  });

  test('the default core talks through the Clash API client', () {
    final concord = MockCoreApi();

    expect(coreApiFor(() => concord), same(singBoxCoreApi));
    expect(
      coreApiFor(() => concord, core: ProxyCoreKind.concord),
      same(concord),
    );
  });
}
