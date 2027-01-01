import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Where the HUD and the touch controls are laid out over the game, for what
/// the game writes on its own canvas to keep clear of. They are laid out
/// before the canvas is painted, so this is never a frame behind.
class HudAreas {
  /// Marks what fills the same space as the canvas.
  final GlobalKey canvasKey = GlobalKey(debugLabel: 'Game canvas');
  final Set<RenderBox> _boxes = {};

  Iterable<Rect> get all sync* {
    final canvas = canvasKey.currentContext?.findRenderObject();
    if (canvas == null) return;
    for (final box in _boxes) {
      if (!box.hasSize || box.size.isEmpty) continue;
      yield MatrixUtils.transformRect(
        box.getTransformTo(canvas),
        Offset.zero & box.size,
      );
    }
  }
}

/// Collects every [HudArea] below it in [areas].
class HudAreasScope extends InheritedWidget {
  const HudAreasScope({required this.areas, required super.child, super.key});

  final HudAreas areas;

  static HudAreas? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HudAreasScope>()?.areas;

  @override
  bool updateShouldNotify(HudAreasScope old) => areas != old.areas;
}

/// A part of the HUD that nothing may be written under.
class HudArea extends SingleChildRenderObjectWidget {
  const HudArea({required Widget super.child, super.key});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHudArea(HudAreasScope._of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderHudArea).moveTo(HudAreasScope._of(context));
}

class _RenderHudArea extends RenderProxyBox {
  _RenderHudArea(this._areas);

  HudAreas? _areas;

  void moveTo(HudAreas? areas) {
    if (areas == _areas) return;
    _areas?._boxes.remove(this);
    _areas = areas;
    if (attached) _areas?._boxes.add(this);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _areas?._boxes.add(this);
  }

  @override
  void detach() {
    _areas?._boxes.remove(this);
    super.detach();
  }
}
