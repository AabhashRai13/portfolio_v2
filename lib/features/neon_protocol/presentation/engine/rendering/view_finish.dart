import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/view_look.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4;

/// The last touches to the picture of the world: a glow around whatever is
/// bright in it, the look of the place the player is in, and a little grain.
class ViewFinish {
  /// Only what is brighter than this glows, and by this much for each bit
  /// brighter that it is.
  static const double _glowsFrom = 0.82;
  static const double _glowGain = 1.6;

  /// As a share of the view's height.
  static const double _glowReach = 0.025;

  static const double _secondsToSettle = 0.6;

  /// How much each colour counts towards how bright something looks.
  static const double _redInGrey = 0.2126;
  static const double _greenInGrey = 0.7152;
  static const double _blueInGrey = 0.0722;

  static const int _grainTile = 64;
  static const double _speckSize = 2;
  static const double _grainStrength = 0.025;
  static const double _grainChangesPerSecond = 12;

  final Paint _gradePaint = Paint();

  /// Screened on, so that the glow shows around what is bright and does not
  /// burn it out.
  final Paint _glowPaint = Paint()..blendMode = BlendMode.screen;
  final Image _grain = _paintGrain();
  late final ImageShader _grainShader = ImageShader(
    _grain,
    TileMode.repeated,
    TileMode.repeated,
    Matrix4.identity().storage,
  );
  late final Paint _grainPaint = Paint()..shader = _grainShader;
  double? _glowHeight;

  double _contrast = ViewLook.plain.contrast;
  double _saturation = ViewLook.plain.saturation;
  double _warmth = ViewLook.plain.warmth;

  /// Takes a [look] on at once, as on arriving somewhere.
  void settleOn(ViewLook look) {
    _contrast = look.contrast;
    _saturation = look.saturation;
    _warmth = look.warmth;
  }

  /// Takes a [look] on little by little, as on walking through a door.
  void easeTowards(ViewLook look, double seconds) {
    final share = 1 - math.exp(-seconds / _secondsToSettle);
    _contrast += (look.contrast - _contrast) * share;
    _saturation += (look.saturation - _saturation) * share;
    _warmth += (look.warmth - _warmth) * share;
  }

  /// Draws what [paintWorld] does, finished as far as the [detail] goes.
  void render(
    Canvas canvas,
    Size size, {
    required RenderDetail detail,
    required double time,
    required void Function(Canvas canvas) paintWorld,
    double pixelsPerPoint = 1,
  }) {
    final share = detail.shareOf(size, pixelsPerPoint: pixelsPerPoint);
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..saveLayer(Offset.zero & size * share, _gradeBlownUpFrom(share))
      ..scale(share);
    if (detail.glows) {
      _paintGlowing(canvas, size, paintWorld);
    } else {
      paintWorld(canvas);
    }
    canvas.restore();
    if (detail.hasGrain) _drawGrain(canvas, size, time);
    canvas.restore();
  }

  /// The layer keeps the size it is drawn at until it is laid down, so a
  /// device without much of a GPU has only that many pixels to fill.
  Paint _gradeBlownUpFrom(double share) => _gradePaint
    ..colorFilter = _grade
    ..imageFilter = share == 1
        ? null
        : ImageFilter.matrix(
            Matrix4.diagonal3Values(1 / share, 1 / share, 1).storage,
            filterQuality: FilterQuality.none,
          );

  void dispose() {
    _grainShader.dispose();
    _grain.dispose();
  }

  void _paintGlowing(
    Canvas canvas,
    Size size,
    void Function(Canvas canvas) paintWorld,
  ) {
    final recorder = PictureRecorder();
    paintWorld(Canvas(recorder));
    final world = recorder.endRecording();
    canvas
      ..drawPicture(world)
      ..saveLayer(Offset.zero & size, _glowOver(size))
      ..drawPicture(world)
      ..restore();
    world.dispose();
  }

  Paint _glowOver(Size size) {
    if (size.height == _glowHeight) return _glowPaint;
    _glowHeight = size.height;
    final reach = size.height * _glowReach;
    return _glowPaint
      ..imageFilter = ImageFilter.compose(
        outer: ImageFilter.blur(
          sigmaX: reach,
          sigmaY: reach,
          tileMode: TileMode.clamp,
        ),
        inner: _onlyTheBrightest,
      );
  }

  /// Half the colour of what glows and half white, or the warm ground in
  /// the sun would glow orange.
  static const ColorFilter _onlyTheBrightest = ColorFilter.matrix([
    ..._glowOfRed,
    ..._glowOfGreen,
    ..._glowOfBlue,
    ..._alphaAsItWas,
  ]);

  ColorFilter get _grade {
    final (red, green, blue) = (
      _redInGrey * (1 - _saturation),
      _greenInGrey * (1 - _saturation),
      _blueInGrey * (1 - _saturation),
    );
    final lift = (1 - _contrast) / 2 * 255;
    List<double> channel(double gain, double r, double g, double b) => [
      gain * _contrast * r,
      gain * _contrast * g,
      gain * _contrast * b,
      0,
      gain * lift,
    ];
    return ColorFilter.matrix([
      ...channel(1 + _warmth, red + _saturation, green, blue),
      ...channel(1, red, green + _saturation, blue),
      ...channel(1 - _warmth, red, green, blue + _saturation),
      ..._alphaAsItWas,
    ]);
  }

  /// The specks jump to another place a few times a second.
  void _drawGrain(Canvas canvas, Size size, double time) {
    final moment = (time * _grainChangesPerSecond).floor();
    final across = moment * 0.618 % 1 * _grainTile;
    final down = moment * 0.382 % 1 * _grainTile;
    canvas
      ..save()
      ..scale(_speckSize)
      ..translate(-across, -down)
      ..drawRect(
        Rect.fromLTWH(
          0,
          0,
          size.width / _speckSize + _grainTile,
          size.height / _speckSize + _grainTile,
        ),
        _grainPaint,
      )
      ..restore();
  }

  /// Specks of black and of white in equal measure, so that what they lie
  /// over stays as bright as it was.
  static Image _paintGrain() {
    final random = math.Random(7);
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final speck = Paint()..isAntiAlias = false;
    for (var y = 0; y < _grainTile; y++) {
      for (var x = 0; x < _grainTile; x++) {
        final shade = random.nextBool() ? 0xFF : 0;
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
          speck
            ..color = Color.fromARGB(
              (random.nextDouble() * _grainStrength * 255).round(),
              shade,
              shade,
              shade,
            ),
        );
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(_grainTile, _grainTile);
    picture.dispose();
    return image;
  }
}

/// A row of a colour matrix. Its last entry counts in 255ths.
const List<double> _alphaAsItWas = [0, 0, 0, 1, 0];
const double _halfGain = ViewFinish._glowGain / 2;
const double _redOfGrey = ViewFinish._redInGrey * _halfGain;
const double _greenOfGrey = ViewFinish._greenInGrey * _halfGain;
const double _blueOfGrey = ViewFinish._blueInGrey * _halfGain;
const double _belowTheGlow =
    -ViewFinish._glowsFrom * ViewFinish._glowGain * 255;
const List<double> _glowOfRed = [
  _redOfGrey + _halfGain,
  _greenOfGrey,
  _blueOfGrey,
  0,
  _belowTheGlow,
];
const List<double> _glowOfGreen = [
  _redOfGrey,
  _greenOfGrey + _halfGain,
  _blueOfGrey,
  0,
  _belowTheGlow,
];
const List<double> _glowOfBlue = [
  _redOfGrey,
  _greenOfGrey,
  _blueOfGrey + _halfGain,
  0,
  _belowTheGlow,
];
