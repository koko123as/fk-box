import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

const _iconDir = 'assets_source/images/icon';
const _statuses = ['status_1', 'status_2', 'status_3'];
const _scales = [1, 2, 3, 4];

// The first point of the SeasonCat glyph's path.
const _oldCat = 'M103.05,153.28';

String _read(String path) => File(path).readAsStringSync();

String _svgPath(String svg, String id) =>
    RegExp('<path id="$id"[^>]*\\sd="([^"]+)"').firstMatch(svg)!.group(1)!;

String? _attribute(String tag, String name) =>
    RegExp('android:$name="([^"]+)"').firstMatch(tag)?.group(1);

List<double> _numbers(String path) =>
    RegExp(r'-?\d*\.?\d+')
        .allMatches(path)
        .map((match) => double.parse(match.group(0)!))
        .toList();

String _commands(String path) => path.replaceAll(RegExp('[^A-Za-z]'), '');

List<String> _stops(String svg) =>
    RegExp(r'stop-color="([^"]+)"')
        .allMatches(svg)
        .map((match) => match.group(1)!)
        .toList();

(int, int) _pngSize(Uint8List bytes) {
  expect(bytes.sublist(1, 4), 'PNG'.codeUnits);
  final data = ByteData.sublistView(bytes);
  return (data.getUint32(16), data.getUint32(20));
}

void main() {
  final tile = _svgPath(_read('$_iconDir/tile.svg'), 'tile');
  final glyph = _svgPath(_read('$_iconDir/glyph.svg'), 'cat');

  test('the tray glyph is tile.svg scaled into its 240 unit box', () {
    expect(_commands(glyph), _commands(tile));
    final from = _numbers(tile);
    final to = _numbers(glyph);
    expect(to, hasLength(from.length));
    double fit(int axis) {
      final xs = [for (var i = axis; i < from.length; i += 2) from[i]];
      final ys = [for (var i = axis; i < to.length; i += 2) to[i]];
      final k =
          (ys.reduce(max) - ys.reduce(min)) / (xs.reduce(max) - xs.reduce(min));
      final offset = ys.first - k * xs.first;
      for (var i = 0; i < xs.length; i++) {
        expect(ys[i], closeTo(k * xs[i] + offset, 0.05));
      }
      return k;
    }

    expect(fit(0), closeTo(fit(1), 0.05));
    expect(to.reduce(max), lessThanOrEqualTo(240));
    expect(to.reduce(min), greaterThanOrEqualTo(0));
  });

  test('each tray status keeps the glyph and its own gradient', () {
    final gradients = <String>{};
    for (final name in _statuses) {
      final svg = _read('$_iconDir/$name.svg');
      expect(_svgPath(svg, 'cat'), glyph, reason: name);
      expect(svg, isNot(contains('stroke-width')), reason: name);
      gradients.add(_stops(svg).join(','));
    }
    expect(gradients, hasLength(_statuses.length));
    expect(
      _stops(_read('$_iconDir/glyph.svg')),
      _stops(_read('$_iconDir/status_2.svg')),
    );
  });

  test('the generated tray rasters exist at every size', () {
    for (final name in _statuses) {
      for (final scale in _scales) {
        final dir = scale == 1 ? '' : '$scale.0x/';
        final png = File('assets/images/tray/unix/$dir$name.png');
        expect(_pngSize(png.readAsBytesSync()), (18 * scale, 18 * scale));
      }
      final ico = ByteData.sublistView(
        File('assets/images/tray/windows/$name.ico').readAsBytesSync(),
      );
      expect(ico.getUint16(2, Endian.little), 1);
      expect(ico.getUint16(4, Endian.little), 7);
    }
    for (final scale in _scales) {
      final dir = scale == 1 ? '' : '$scale.0x/';
      final png = File('assets/images/tray/macos/${dir}status_1.png');
      expect(_pngSize(png.readAsBytesSync()), (18 * scale, 18 * scale));
    }
  });

  test('the notification and files root icon is the white silhouette', () {
    final drawable = _read(
      'android/service/src/main/res/drawable/ic_service.xml',
    );
    expect(drawable, startsWith('<vector '));
    expect(_attribute(drawable, 'width'), '24dp');
    expect(drawable, isNot(contains('gradient')));
    final fills = RegExp(r'android:fillColor="([^"]+)"')
        .allMatches(drawable)
        .map((match) => match.group(1))
        .toSet();
    expect(fills, {'#FFFFFFFF'});
    expect(_attribute(drawable, 'pathData'), tile);

    const service = 'android/service/src/main/java/com/season/box/service';
    expect(
      _read('$service/modules/NotificationModule.kt'),
      contains('setSmallIcon(R.drawable.ic_service)'),
    );
    expect(
      _read('$service/FilesProvider.kt'),
      contains('COLUMN_ICON, R.drawable.ic_service'),
    );
  });

  test('the site favicon and nav mark draw the glyph', () {
    final html = _read('site/index.html');
    expect(html, contains('<link rel="icon" href="favicon.svg"'));
    expect(
      _read('tool/build_site.sh'),
      contains('assets_source/images/icon/glyph.svg" "\$out/favicon.svg"'),
    );
    final nav = RegExp(r'<svg class="glyph"[^>]*>(.*?)</svg>')
        .firstMatch(html)!
        .group(1)!;
    expect(nav, '<path fill="currentColor" d="$glyph"/>');
  });

  test('no icon source or resource still carries the SeasonCat cat', () {
    for (final dir in [
      _iconDir,
      'android/app/src/main/res',
      'android/service/src/main/res',
      'site',
    ]) {
      for (final file in Directory(dir).listSync(recursive: true)) {
        if (file is! File ||
            !RegExp(r'\.(svg|xml|html)$').hasMatch(file.path)) {
          continue;
        }
        expect(
          file.readAsStringSync(),
          isNot(contains(_oldCat)),
          reason: file.path,
        );
      }
    }
  });
}
