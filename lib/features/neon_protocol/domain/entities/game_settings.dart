import 'package:equatable/equatable.dart';

enum GraphicsQuality { auto, low, medium, high }

typedef SettingRange = ({double min, double max});

class GameSettings extends Equatable {
  const GameSettings({
    this.sensitivity = 1,
    this.volume = 0.7,
    this.quality = GraphicsQuality.auto,
    this.reducedMotion,
    this.fieldOfView = 70,
  });

  static const SettingRange sensitivityRange = (min: 0.3, max: 2.5);
  static const SettingRange volumeRange = (min: 0, max: 1);
  static const SettingRange fieldOfViewRange = (min: 60, max: 95);

  final double sensitivity;
  final double volume;
  final GraphicsQuality quality;

  /// Null follows the system setting.
  final bool? reducedMotion;

  /// In degrees.
  final double fieldOfView;

  /// [reducedMotion] is a function so that it can be set back to null.
  GameSettings copyWith({
    double? sensitivity,
    double? volume,
    GraphicsQuality? quality,
    bool? Function()? reducedMotion,
    double? fieldOfView,
  }) => GameSettings(
    sensitivity: sensitivity ?? this.sensitivity,
    volume: volume ?? this.volume,
    quality: quality ?? this.quality,
    reducedMotion: reducedMotion == null ? this.reducedMotion : reducedMotion(),
    fieldOfView: fieldOfView ?? this.fieldOfView,
  );

  GameSettings clamped() => copyWith(
    sensitivity: _within(sensitivityRange, sensitivity),
    volume: _within(volumeRange, volume),
    fieldOfView: _within(fieldOfViewRange, fieldOfView),
  );

  static double _within(SettingRange range, double value) =>
      value.clamp(range.min, range.max);

  @override
  List<Object?> get props => [
    sensitivity,
    volume,
    quality,
    reducedMotion,
    fieldOfView,
  ];
}
