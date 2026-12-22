import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/item_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/robot_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/sprite_brush.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/wall_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/weapon_sprites.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4;

final double _itemRow = EnemyType.values.length * robotFrameSize;
final Size _spriteAtlasSize = Size(
  RobotPose.values.length * robotFrameSize,
  _itemRow + itemFrameSize,
);
final Size _weaponAtlasSize = Size(
  WeaponType.values.length * weaponFrameSize.width,
  weaponFrameSize.height,
);
final Size _wallAtlasSize = Size(wallAtlasWidth.toDouble(), textureSize);
const Size _tileSize = Size(textureSize, textureSize);

/// Every painted texture, ready to draw with. The sprites and weapons keep
/// their lights in a second texture, which is added on top.
class GameArt {
  GameArt._({
    required _Texture walls,
    required _Texture wallGlow,
    required Map<LevelTheme, _Texture> floors,
    required Map<LevelTheme, _Texture> ceilings,
    required _LitTexture sprites,
    required _LitTexture weapons,
  }) : _walls = walls,
       _wallGlow = wallGlow,
       _floors = floors,
       _ceilings = ceilings,
       _sprites = sprites,
       _farSprites = sprites.smoothed(),
       _weapons = weapons;

  static Future<GameArt> paint() async => GameArt._(
    walls: await _Texture.of(paintWallAtlas(), size: _wallAtlasSize),
    wallGlow: await _Texture.of(
      paintWallGlowAtlas(),
      size: _wallAtlasSize,
      blendMode: BlendMode.plus,
    ),
    floors: await _paintPerTheme(paintFloor),
    ceilings: await _paintPerTheme(paintCeiling),
    sprites: await _LitTexture.of(_spriteAtlasSize, (sheet) {
      paintRobots(sheet);
      paintItems(sheet, top: _itemRow);
    }),
    weapons: await _LitTexture.of(_weaponAtlasSize, paintWeapons),
  );

  final _Texture _walls;
  final _Texture _wallGlow;
  final Map<LevelTheme, _Texture> _floors;
  final Map<LevelTheme, _Texture> _ceilings;
  final _LitTexture _sprites;
  final _LitTexture _farSprites;
  final _LitTexture _weapons;

  Paint get walls => _walls.paint;
  Paint get wallGlow => _wallGlow.paint;
  Paint floor(LevelTheme theme) => _floors[theme]!.paint;
  Paint ceiling(LevelTheme theme) => _ceilings[theme]!.paint;

  /// Crisp pixels up close; smoothed where several texels share a pixel.
  Paint sprites({required bool isShrunk}) =>
      (isShrunk ? _farSprites : _sprites).body.paint;
  Paint spriteGlow({required bool isShrunk}) =>
      (isShrunk ? _farSprites : _sprites).light.paint;

  Paint get weapons => _weapons.body.paint;
  Paint get weaponGlow => _weapons.light.paint;

  Rect item(ItemSprite item) => itemFrame(item, top: _itemRow);

  void dispose() {
    for (final texture in [
      _walls,
      _wallGlow,
      ..._floors.values,
      ..._ceilings.values,
      for (final lit in [_sprites, _farSprites, _weapons]) ...[
        lit.body,
        lit.light,
      ],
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
        size: _tileSize,
        // Smooths the many texels that share a pixel on far floor rows.
        quality: FilterQuality.medium,
      ),
  };
}

class _LitTexture {
  const _LitTexture(this.body, this.light);

  static Future<_LitTexture> of(
    Size size,
    void Function(SpriteSheet sheet) paint,
  ) async {
    final sheet = SpriteSheet();
    paint(sheet);
    final (:body, :light) = sheet.finish();
    return _LitTexture(
      await _Texture.of(body, size: size),
      await _Texture.of(light, size: size, blendMode: BlendMode.plus),
    );
  }

  final _Texture body;
  final _Texture light;

  _LitTexture smoothed() => _LitTexture(body.smoothed(), light.smoothed());
}

class _Texture {
  _Texture._(this._image, FilterQuality quality, BlendMode blendMode)
    : _shader = ImageShader(
        _image,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.identity().storage,
        filterQuality: quality,
      ) {
    paint
      ..shader = _shader
      ..blendMode = blendMode;
  }

  static Future<_Texture> of(
    Picture picture, {
    required Size size,
    FilterQuality quality = FilterQuality.none,
    BlendMode blendMode = BlendMode.srcOver,
  }) async {
    final image = await picture.toImage(
      size.width.toInt(),
      size.height.toInt(),
    );
    picture.dispose();
    return _Texture._(image, quality, blendMode);
  }

  final Image _image;
  final ImageShader _shader;
  final Paint paint = Paint();

  _Texture smoothed() =>
      _Texture._(_image.clone(), FilterQuality.medium, paint.blendMode);

  void dispose() {
    _shader.dispose();
    _image.dispose();
  }
}
