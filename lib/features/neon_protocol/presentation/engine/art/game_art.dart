import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle;
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/ground_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hunter_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/item_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/sky_panorama.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/sprite_brush.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/wall_textures.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4;

final Size _spriteAtlasSize = Size(
  ItemSprite.values.length * itemFrameSize,
  itemFrameSize,
);

/// Every texture, ready to draw with: the hunters as they were designed, and
/// the rest painted here. The sprites keep the light they give in a second
/// texture, which is added on top.
class GameArt {
  GameArt._({
    required _Texture walls,
    required Map<LevelTheme, _Texture> grounds,
    required _Texture ceiling,
    required Map<LevelTheme, _Texture> skies,
    required _Texture sprites,
    required _Texture spriteLight,
    required Map<HunterProfile, _WalkSheets> hunters,
    required _WalkSheets player,
  }) : _walls = walls,
       _farWalls = walls.smoothed(),
       _grounds = grounds,
       _farGrounds = {
         for (final MapEntry(key: theme, value: ground) in grounds.entries)
           theme: ground.smoothed(),
       },
       _ceiling = ceiling,
       _farCeiling = ceiling.smoothed(),
       _skies = skies,
       _sprites = sprites,
       _farSprites = sprites.smoothed(),
       _spriteLight = spriteLight,
       _hunters = hunters,
       _player = player;

  /// The walk sheets come first, because only they can fail, and by then
  /// nothing else is made that would be left undisposed.
  static Future<GameArt> paint() async {
    final [...hunters, player] = await _everyWalk();
    final sprites = SpriteSheet();
    paintItems(sprites);
    final spritePictures = sprites.finish();
    return GameArt._(
      walls: await _Texture.of(
        paintWallAtlas(),
        wallAtlasSize,
        // The foot of a wall must not show a line of its top.
        tileModeDown: TileMode.clamp,
      ),
      grounds: {
        for (final theme in LevelTheme.values)
          theme: await _Texture.of(
            paintGround(theme),
            const Size.square(groundSize),
          ),
      },
      ceiling: await _Texture.of(
        paintCeiling(),
        const Size.square(ceilingSize),
      ),
      skies: {
        for (final theme in LevelTheme.values)
          if (theme.isOutdoors)
            theme: await _Texture.of(
              paintSky(theme),
              skySize,
              // Above its top edge the sky goes on in the same colour.
              tileModeDown: TileMode.clamp,
            ),
      },
      sprites: await _Texture.of(spritePictures.body, _spriteAtlasSize),
      spriteLight: await _Texture.of(
        spritePictures.light,
        _spriteAtlasSize,
        quality: _smooth,
        blendMode: BlendMode.plus,
      ),
      hunters: Map.fromIterables(HunterProfile.values, hunters),
      player: player,
    );
  }

  /// The hunters' sheets and then the player's, all loaded at once.
  static Future<List<_WalkSheets>> _everyWalk() => Future.wait(
    [
      for (final profile in HunterProfile.values)
        _walkSheets((view) => hunterSheetAsset(profile, view)),
      _walkSheets(playerSheetAsset),
    ],
    cleanUp: (sheets) => sheets.values.forEach(_dispose),
  );

  static Future<_WalkSheets> _walkSheets(
    String Function(WalkerView view) assetOf,
  ) async {
    final sheets = await Future.wait(
      WalkerView.values.map((view) => _Texture.ofAsset(assetOf(view))),
      cleanUp: _dispose,
    );
    return Map.fromIterables(WalkerView.values, sheets);
  }

  static void _dispose(_Texture texture) => texture.dispose();

  /// Averages the many texels that share a pixel far away.
  static const FilterQuality _smooth = FilterQuality.medium;

  final _Texture _walls;
  final _Texture _farWalls;
  final Map<LevelTheme, _Texture> _grounds;
  final Map<LevelTheme, _Texture> _farGrounds;
  final _Texture _ceiling;
  final _Texture _farCeiling;
  final Map<LevelTheme, _Texture> _skies;
  final _Texture _sprites;
  final _Texture _farSprites;
  final _Texture _spriteLight;
  final Map<HunterProfile, _WalkSheets> _hunters;
  final _WalkSheets _player;

  /// Crisp pixels up close; smoothed where several texels share a pixel.
  Paint walls({required bool isShrunk}) =>
      (isShrunk ? _farWalls : _walls).paint;
  Paint sprites({required bool isShrunk}) =>
      (isShrunk ? _farSprites : _sprites).paint;

  Paint ground(LevelTheme theme, {required bool isShrunk}) =>
      (isShrunk ? _farGrounds : _grounds)[theme]!.paint;

  /// The ground under a roof.
  Paint floor({required bool isShrunk}) =>
      ground(LevelTheme.corridors, isShrunk: isShrunk);
  Paint ceiling({required bool isShrunk}) =>
      (isShrunk ? _farCeiling : _ceiling).paint;

  Paint get spriteLight => _spriteLight.paint;

  Paint hunter(HunterProfile profile, WalkerView view) =>
      _hunters[profile]![view]!.paint;
  Paint player(WalkerView view) => _player[view]!.paint;

  /// Only outdoor themes have one.
  Paint sky(LevelTheme theme) => _skies[theme]!.paint;

  Rect item(ItemSprite item) => item.frame;

  void dispose() {
    for (final texture in [
      _walls,
      _farWalls,
      ..._grounds.values,
      ..._farGrounds.values,
      _ceiling,
      _farCeiling,
      ..._skies.values,
      _sprites,
      _farSprites,
      _spriteLight,
      for (final sheets in _hunters.values) ...sheets.values,
      ..._player.values,
    ]) {
      texture.dispose();
    }
  }
}

/// Somebody's walk, drawn from every side.
typedef _WalkSheets = Map<WalkerView, _Texture>;

class _Texture {
  _Texture._(
    this._image, {
    required FilterQuality quality,
    BlendMode blendMode = BlendMode.srcOver,
    TileMode tileModeAcross = TileMode.repeated,
    TileMode tileModeDown = TileMode.repeated,
  }) : _tileModeDown = tileModeDown,
       _shader = ImageShader(
         _image,
         tileModeAcross,
         tileModeDown,
         Matrix4.identity().storage,
         filterQuality: quality,
       ) {
    paint
      ..shader = _shader
      ..blendMode = blendMode;
  }

  static Future<_Texture> of(
    Picture picture,
    Size size, {
    FilterQuality quality = FilterQuality.none,
    BlendMode blendMode = BlendMode.srcOver,
    TileMode tileModeAcross = TileMode.repeated,
    TileMode tileModeDown = TileMode.repeated,
  }) async {
    final image = await picture.toImage(
      size.width.toInt(),
      size.height.toInt(),
    );
    picture.dispose();
    return _Texture._(
      image,
      quality: quality,
      blendMode: blendMode,
      tileModeAcross: tileModeAcross,
      tileModeDown: tileModeDown,
    );
  }

  /// A drawing made elsewhere, which is smooth at any size.
  static Future<_Texture> ofAsset(String asset) async {
    final bytes = await rootBundle.load(asset);
    final codec = await instantiateImageCodec(bytes.buffer.asUint8List());
    final Image image;
    try {
      image = (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
    return _Texture._(
      image,
      quality: FilterQuality.medium,
      tileModeAcross: TileMode.decal,
      tileModeDown: TileMode.decal,
    );
  }

  final Image _image;
  final TileMode _tileModeDown;
  final ImageShader _shader;
  final Paint paint = Paint();

  _Texture smoothed() => _Texture._(
    _image.clone(),
    quality: FilterQuality.medium,
    tileModeDown: _tileModeDown,
  );

  void dispose() {
    _shader.dispose();
    _image.dispose();
  }
}
