import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:my_portfolio/features/contact/domain/models/contact_message.dart';

/// What the page decides about the phone it holds.
@immutable
class PhoneSetting {
  const PhoneSetting({
    required this.isDark,
    required this.isInView,
    required this.corner,
    required this.scale,
  });

  final bool isDark;

  /// False once the visitor has scrolled past, when the phone rests.
  final bool isInView;

  /// The phone's top left corner in the box Flutter draws in.
  final Offset corner;
  final double scale;
}

/// The HTML page around the phone. It owns the address, analytics, the theme
/// and the contact service; the phone only tells it what happened.
abstract interface class PhoneHost {
  ValueListenable<PhoneSetting> get setting;

  Future<void> send(ContactMessage message);

  void open(String route);

  void openOutside(String url);

  /// The phone came forward or went back, so the page's text can make room.
  void showForward({required bool isForward});

  /// The phone is on screen, so its still picture can go.
  void showDrawn();
}
