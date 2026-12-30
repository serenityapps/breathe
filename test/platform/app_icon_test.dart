// BRE-14: the app icon and the localized launcher name, as files. The PNGs
// are made by tool/gen_icons.py from assets/icon/*.svg (docs/icon.md); this
// checks that every output is where the platforms look for it, at its size,
// and that the launcher label is Breathe / Respirar.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

const _res = 'android/app/src/main/res';
const _ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';

/// A PNG's width, height and colour type from its IHDR chunk.
({int width, int height, int colourType}) _png(String path) {
  final bytes = File(path).readAsBytesSync();
  expect(
    bytes.sublist(0, 8),
    [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
    reason: '$path is a PNG',
  );
  final data = ByteData.sublistView(bytes);
  return (
    width: data.getUint32(16),
    height: data.getUint32(20),
    colourType: bytes[25],
  );
}

void main() {
  test('the adaptive icon has a background, a foreground and a themed '
      '(monochrome) layer', () {
    final xml = File(
      '$_res/mipmap-anydpi-v26/ic_launcher.xml',
    ).readAsStringSync();
    for (final layer in ['background', 'foreground', 'monochrome']) {
      expect(xml, contains('<$layer android:drawable="@mipmap/ic_launcher_'));
    }
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('android:icon="@mipmap/ic_launcher"'),
    );
  });

  test('every density has the three 108 dp layers and the 48 dp legacy '
      'icon', () {
    const densities = {
      'mdpi': 1.0,
      'hdpi': 1.5,
      'xhdpi': 2.0,
      'xxhdpi': 3.0,
      'xxxhdpi': 4.0,
    };
    for (final MapEntry(key: d, value: scale) in densities.entries) {
      for (final layer in ['background', 'foreground', 'monochrome']) {
        final png = _png('$_res/mipmap-$d/ic_launcher_$layer.png');
        expect(
          (png.width, png.height),
          (
            (108 * scale).round(),
            (108 * scale).round(),
          ),
        );
      }
      final legacy = _png('$_res/mipmap-$d/ic_launcher.png');
      expect(legacy.width, (48 * scale).round());
    }
  });

  test('iOS has the 1024 px default, dark and tinted icons, and nothing '
      'else', () {
    final contents = jsonDecode(
      File('$_ios/Contents.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final images = (contents['images']! as List).cast<Map<String, Object?>>();
    final appearances = [
      for (final i in images)
        ((i['appearances'] as List?)?.single as Map?)?['value'],
    ];
    expect(appearances, [null, 'dark', 'tinted']);
    for (final i in images) {
      final png = _png('$_ios/${i['filename']}');
      expect((png.width, png.height), (1024, 1024));
    }
    // The default and tinted icons are opaque (RGB); the dark one keeps
    // its transparent background (RGBA).
    expect(
      [for (final i in images) _png('$_ios/${i['filename']}').colourType],
      [2, 6, 2],
    );
    expect(
      Directory(_ios).listSync().whereType<File>().where(
        (f) => f.path.endsWith('.png'),
      ),
      hasLength(3),
    );
  });

  test('the Play icon is 512 px with no alpha', () {
    final png = _png('store/icon-512.png');
    expect((png.width, png.height, png.colourType), (512, 512, 2));
  });

  test('the launcher label is Breathe in English and Respirar in pt and es '
      '(Android and iOS)', () {
    String android(String folder) =>
        RegExp('name="app_name">([^<]+)<')
            .firstMatch(
              File('$_res/$folder/strings.xml').readAsStringSync(),
            )!
            .group(1)!;
    String ios(String locale) =>
        RegExp('"CFBundleDisplayName" = "([^"]+)"')
            .firstMatch(
              File('ios/Runner/$locale.lproj/InfoPlist.strings')
                  .readAsStringSync(),
            )!
            .group(1)!;
    expect(android('values'), 'Breathe');
    expect(android('values-pt'), 'Respirar');
    expect(android('values-es'), 'Respirar');
    expect(ios('en'), 'Breathe');
    expect(ios('pt'), 'Respirar');
    expect(ios('es'), 'Respirar');
  });
}
