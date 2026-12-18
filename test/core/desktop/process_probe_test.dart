import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mew_box/core/desktop/process_probe.dart';

void main() {
  test('the running app is alive and a reaped child is not', () async {
    expect(await isProcessAlive(pid), isTrue);

    final child = await Process.start('true', const []);
    await child.exitCode;

    expect(await isProcessAlive(child.pid), isFalse);
  }, testOn: 'linux || mac-os');

  test('a sing-box run is told apart by its command line', () async {
    final directory = Directory.systemTemp.createTempSync('mewbox_probe_');
    final child = await Process.start('sleep', ['30', 'run', directory.path]);
    try {
      expect(await isSingBoxRun(child.pid, 'sleep', directory.path), isTrue);
      expect(await isSingBoxRun(child.pid, 'box', directory.path), isFalse);
      expect(await isSingBoxRun(child.pid, 'sleep', '/elsewhere'), isFalse);
    } finally {
      child.kill(ProcessSignal.sigkill);
      await child.exitCode;
      directory.deleteSync();
    }
  }, testOn: 'linux');

  test('no pid is alive below one', () async {
    expect(await isProcessAlive(0), isFalse);
    expect(await isProcessAlive(-1), isFalse);
    expect(await isSingBoxRun(0, 'sing-box', '/run'), isFalse);
  });
}
