import 'dart:io';

import 'package:flutter/services.dart';

/// Family names under which Flutter looks up the system font on iOS and by default.
const _systemFamilies = [
  'CupertinoSystemText',
  'CupertinoSystemDisplay',
  '.AppleSystemUIFont',
  '.SF Pro Text',
  '.SF Pro Display',
  '.SF UI Text',
  '.SF UI Display',
  'Roboto',
  // Default test font; text without an explicit family is drawn with it.
  'FlutterTest',
];

/// Loads real fonts instead of the "boxy" test font, so screenshots
/// look like on a device. Works only on a macOS host.
Future<void> loadRealFonts() async {
  final sf = _read('/System/Library/Fonts/SFNS.ttf');
  for (final family in _systemFamilies) {
    await (FontLoader(family)..addFont(Future.value(sf))).load();
  }

  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
      '/Volumes/DEV/SDK/Flutter/stable';
  await (FontLoader('MaterialIcons')
        ..addFont(Future.value(_read(
            '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'))))
      .load();

  final pubCache = Platform.environment['PUB_CACHE'] ??
      '${Platform.environment['HOME']}/.pub-cache';
  final cupertino = Directory('$pubCache/hosted/pub.dev')
      .listSync()
      .whereType<Directory>()
      .where((d) => d.path.contains('cupertino_icons-'))
      .map((d) => '${d.path}/assets/CupertinoIcons.ttf')
      .where((path) => File(path).existsSync())
      .toList()
    ..sort();
  if (cupertino.isNotEmpty) {
    await (FontLoader('packages/cupertino_icons/CupertinoIcons')
          ..addFont(Future.value(_read(cupertino.last))))
        .load();
  }
}

ByteData _read(String path) =>
    ByteData.sublistView(File(path).readAsBytesSync());
