import 'package:mew_box/common/path.dart';

import 'desktop_runner.dart';

enum ProxyCoreKind {
  concord,
  singBox;

  static ProxyCoreKind fromDefine(String value) {
    return value == 'sing-box' ? singBox : concord;
  }
}

const _coreDefine = String.fromEnvironment('MEWBOX_CORE');

/// `--dart-define=MEWBOX_CORE=sing-box` selects sing-box.
final selectedProxyCore = ProxyCoreKind.fromDefine(_coreDefine);

Future<SingBoxDesktopRunner?> bundledSingBoxRunner({
  ProxyCoreKind? core,
  void Function(String line)? onLog,
}) async {
  if ((core ?? selectedProxyCore) != ProxyCoreKind.singBox) return null;
  return SingBoxDesktopRunner(
    executable: appPath.singBoxPath,
    workingDirectory: await appPath.singBoxDirPath,
    onLog: onLog,
  );
}
