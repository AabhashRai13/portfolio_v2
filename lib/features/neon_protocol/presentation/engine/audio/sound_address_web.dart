import 'dart:ui_web' as ui_web;

/// The audio package ignores the folder the app is served from, but leaves a
/// whole address as it is.
String soundAddress(String file, [ui_web.AssetManager? assets]) {
  final path = (assets ?? ui_web.assetManager).getAssetUrl(
    'assets/audio/neon_protocol/$file',
  );
  return Uri.base.resolve(path).toString();
}
