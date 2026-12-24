import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/menu_button.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/overlay_frame.dart';

class SettingsOverlay extends StatelessWidget {
  const SettingsOverlay({required this.controller, super.key});

  final NeonProtocolController controller;

  @override
  Widget build(BuildContext context) => OverlayFrame(
    controller: controller,
    title: 'Settings',
    children: [
      ListenableBuilder(
        listenable: controller,
        builder: (context, _) => _controls(controller.settings),
      ),
    ],
  );

  Widget _controls(GameSettings settings) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _SettingSlider(
        label: 'Look sensitivity',
        range: GameSettings.sensitivityRange,
        value: settings.sensitivity,
        describe: (value) => '${value.toStringAsFixed(1)}×',
        onChanged: (value) =>
            controller.updateSettings(settings.copyWith(sensitivity: value)),
      ),
      _SettingSlider(
        label: 'Volume',
        range: GameSettings.volumeRange,
        value: settings.volume,
        describe: (value) => '${(value * 100).round()}%',
        onChanged: (value) =>
            controller.updateSettings(settings.copyWith(volume: value)),
      ),
      _SettingSlider(
        label: 'Field of view',
        range: GameSettings.fieldOfViewRange,
        value: settings.fieldOfView,
        describe: (value) => '${value.round()}°',
        onChanged: (value) =>
            controller.updateSettings(settings.copyWith(fieldOfView: value)),
      ),
      const SizedBox(height: 8),
      _GraphicsChoice(
        value: settings.quality,
        onChanged: (quality) =>
            controller.updateSettings(settings.copyWith(quality: quality)),
      ),
      const SizedBox(height: 12),
      _SettingSwitch(
        label: 'Reduced motion',
        isOn: controller.reducedMotion,
        onChanged: (isOn) => controller.updateSettings(
          settings.copyWith(reducedMotion: () => isOn),
        ),
      ),
    ],
  );
}

final TextStyle _labelStyle = SiteText.tagline(GamePalette.chalk, size: 18);

class _SettingSlider extends StatelessWidget {
  const _SettingSlider({
    required this.label,
    required this.range,
    required this.value,
    required this.describe,
    required this.onChanged,
  });

  final String label;
  final SettingRange range;
  final double value;
  final String Function(double value) describe;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: _labelStyle),
            ExcludeSemantics(child: Text(describe(value), style: _labelStyle)),
          ],
        ),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 4,
            trackShape: const RectangularSliderTrackShape(),
            activeTrackColor: GamePalette.chalkDim,
            inactiveTrackColor: GamePalette.slateLight,
            thumbColor: GamePalette.chalk,
            thumbShape: const _BlockThumb(),
            overlayColor: GamePalette.chalk.withValues(alpha: 0.18),
          ),
          child: SizedBox(
            height: menuControlHeight,
            child: Slider(
              padding: EdgeInsets.symmetric(
                horizontal: _BlockThumb.size.width / 2,
              ),
              min: range.min,
              max: range.max,
              value: value,
              semanticFormatterCallback: describe,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    ),
  );
}

class _BlockThumb extends SliderComponentShape {
  const _BlockThumb();

  static const Size size = Size(12, 24);

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => size;

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) => context.canvas.drawRect(
    Rect.fromCenter(center: center, width: size.width, height: size.height),
    Paint()..color = sliderTheme.thumbColor!,
  );
}

class _GraphicsChoice extends StatelessWidget {
  const _GraphicsChoice({required this.value, required this.onChanged});

  final GraphicsQuality value;
  final ValueChanged<GraphicsQuality> onChanged;

  static String _name(GraphicsQuality quality) => switch (quality) {
    GraphicsQuality.auto => 'Auto',
    GraphicsQuality.low => 'Low',
    GraphicsQuality.medium => 'Medium',
    GraphicsQuality.high => 'High',
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Graphics', style: _labelStyle),
      const SizedBox(height: 8),
      Row(
        spacing: 4,
        children: [
          for (final quality in GraphicsQuality.values)
            Expanded(child: _option(quality)),
        ],
      ),
    ],
  );

  Widget _option(GraphicsQuality quality) {
    final isChosen = quality == value;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isChosen,
      child: MenuPressable(
        onPressed: () => onChanged(quality),
        builder: ({required isHovered, required isFocused}) => Container(
          height: menuControlHeight,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: switch (isChosen) {
              true => GamePalette.chalkDim,
              false when isHovered || isFocused => GamePalette.slateLight,
              false => GamePalette.slate,
            },
            border: isFocused
                ? const Border.fromBorderSide(menuFocusEdge)
                : null,
          ),
          child: Text(
            _name(quality),
            style: SiteText.tagline(
              isChosen ? GamePalette.ink : GamePalette.chalk,
              size: 17,
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  const _SettingSwitch({
    required this.label,
    required this.isOn,
    required this.onChanged,
  });

  final String label;
  final bool isOn;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: isOn,
    child: MenuPressable(
      onPressed: () => onChanged(!isOn),
      builder: ({required isHovered, required isFocused}) => SizedBox(
        height: menuControlHeight,
        child: Row(
          children: [
            Expanded(child: Text(label, style: _labelStyle)),
            _track(isActive: isHovered || isFocused, isFocused: isFocused),
          ],
        ),
      ),
    ),
  );

  Widget _track({required bool isActive, required bool isFocused}) => Container(
    width: 56,
    height: 30,
    padding: const EdgeInsets.all(5),
    alignment: isOn ? Alignment.centerRight : Alignment.centerLeft,
    decoration: BoxDecoration(
      color: switch (isOn) {
        true => GamePalette.chalkDim,
        false when isActive => GamePalette.slateLight,
        false => GamePalette.slateLight,
      },
      border: isFocused ? const Border.fromBorderSide(menuFocusEdge) : null,
    ),
    child: SizedBox(
      width: 20,
      height: 20,
      child: ColoredBox(color: isOn ? GamePalette.ink : GamePalette.chalkDim),
    ),
  );
}
