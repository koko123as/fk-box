import 'package:mew_box/common/path.dart';
import 'package:mew_box/core/api/core_api.dart';

import 'desktop_runner.dart';
import 'singbox_core_api.dart';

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

/// The Core API the app talks to: sing-box's Clash API client while sing-box
/// is selected, otherwise what [concord] makes.
CoreApi coreApiFor(CoreApi Function() concord, {ProxyCoreKind? core}) {
  if ((core ?? selectedProxyCore) == ProxyCoreKind.singBox) {
    return singBoxCoreApi;
  }
  return concord();
}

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
