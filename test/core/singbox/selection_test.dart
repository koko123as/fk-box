import 'package:mew_box/core/singbox/selection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only the sing-box define selects sing-box', () {
    expect(ProxyCoreKind.fromDefine('sing-box'), ProxyCoreKind.singBox);
    expect(ProxyCoreKind.fromDefine(''), ProxyCoreKind.concord);
    expect(ProxyCoreKind.fromDefine('concord'), ProxyCoreKind.concord);
  });

  test('Concord stays the default core', () {
    expect(selectedProxyCore, ProxyCoreKind.concord);
  });

  test('there is no sing-box runner while Concord is selected', () async {
    final runner = await bundledSingBoxRunner(core: ProxyCoreKind.concord);

    expect(runner, isNull);
  });
}
