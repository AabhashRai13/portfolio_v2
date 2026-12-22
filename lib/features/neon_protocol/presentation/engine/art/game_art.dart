import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/wall_textures.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4;

/// Every painted texture, ready to draw with.
class GameArt {
  GameArt._(this._walls, this._wallGlow, this._floors, this._ceilings);

  static Future<GameArt> paint() async => GameArt._(
    await _Texture.of(
      paintWallAtlas(),
      width: wallAtlasWidth,
      quality: FilterQuality.none,
    ),
    await _Texture.of(
      paintWallGlowAtlas(),
      width: wallAtlasWidth,
      quality: FilterQuality.none,
      blendMode: BlendMode.plus,
    ),
    await _paintPerTheme(paintFloor),
    await _paintPerTheme(paintCeiling),
  );

  final _Texture _walls;
  final _Texture _wallGlow;
  final Map<LevelTheme, _Texture> _floors;
  final Map<LevelTheme, _Texture> _ceilings;

  Paint get walls => _walls.paint;
  Paint get wallGlow => _wallGlow.paint;
  Paint floor(LevelTheme theme) => _floors[theme]!.paint;
  Paint ceiling(LevelTheme theme) => _ceilings[theme]!.paint;

  void dispose() {
    for (final texture in [
      _walls,
      _wallGlow,
      ..._floors.values,
      ..._ceilings.values,
    ]) {
      texture.dispose();
    }
  }

  static Future<Map<LevelTheme, _Texture>> _paintPerTheme(
    Picture Function(LevelTheme theme) paint,
  ) async => {
    for (final theme in LevelTheme.values)
      theme: await _Texture.of(
        paint(theme),
        width: textureSize.toInt(),
        // Smooths the many texels that share a pixel on far floor rows.
        quality: FilterQuality.medium,
      ),
  };
}

class _Texture {
  _Texture._(this._image, this._shader, BlendMode blendMode)
    : paint = Paint()
        ..shader = _shader
        ..blendMode = blendMode;

  static Future<_Texture> of(
    Picture picture, {
    required int width,
    required FilterQuality quality,
    BlendMode blendMode = BlendMode.srcOver,
  }) async {
    final image = await picture.toImage(width, textureSize.toInt());
    picture.dispose();
    return _Texture._(
      image,
      ImageShader(
        image,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.identity().storage,
        filterQuality: quality,
      ),
      blendMode,
    );
  }

  final Image _image;
  final ImageShader _shader;
  final Paint paint;

  void dispose() {
    _shader.dispose();
    _image.dispose();
  }
}
