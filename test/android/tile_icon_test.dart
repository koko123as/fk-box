import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _serviceTag(String manifest) => RegExp(
  r'<service\s[^>]*android:name="\.TileService"[^>]*>',
).firstMatch(manifest)!.group(0)!;

String? _attribute(String tag, String name) =>
    RegExp('android:$name="([^"]+)"').firstMatch(tag)?.group(1);

void main() {
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();
  final drawable = File(
    'android/app/src/main/res/drawable/ic_tile.xml',
  ).readAsStringSync();

  test('the quick settings tile carries the MewBox glyph and name', () {
    final tile = _serviceTag(manifest);
    expect(_attribute(tile, 'icon'), '@drawable/ic_tile');
    expect(_attribute(tile, 'label'), '@string/app_name');
    final strings = File(
      'android/common/src/main/res/values/strings.xml',
    ).readAsStringSync();
    expect(strings, contains('<string name="app_name">MewBox</string>'));
  });

  test('the tile glyph is a white 24 dp vector drawn from tile.svg', () {
    expect(drawable, startsWith('<vector '));
    expect(_attribute(drawable, 'width'), '24dp');
    expect(_attribute(drawable, 'height'), '24dp');
    expect(drawable, isNot(contains('gradient')));
    final fills = RegExp(
      r'android:fillColor="([^"]+)"',
    ).allMatches(drawable).map((match) => match.group(1)).toSet();
    expect(fills, {'#FFFFFFFF'});

    final source = File(
      'assets_source/images/icon/tile.svg',
    ).readAsStringSync();
    final path = RegExp(
      r'<path id="tile"[^>]*\sd="([^"]+)"',
    ).firstMatch(source)!.group(1)!;
    expect(_attribute(drawable, 'pathData'), path);
  });

  test('no Android resource still points at the old tile glyph', () {
    expect(
      File('android/service/src/main/res/drawable/ic.xml').existsSync(),
      isFalse,
    );
    expect(manifest, isNot(contains('@drawable/ic"')));
  });
}
