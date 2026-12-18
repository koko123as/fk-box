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

  test('no pid is alive below one', () async {
    expect(await isProcessAlive(0), isFalse);
    expect(await isProcessAlive(-1), isFalse);
  });
}
