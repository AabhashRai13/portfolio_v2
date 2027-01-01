import 'package:flutter/foundation.dart';
import 'package:my_portfolio/features/landing/presentation/controllers/landing_phone_motion_controller.dart';

enum _Opened { contact, games }

/// What the desktop phone's screen shows: the tile grid, the games folder
/// over it, or the contact form. While either is open the phone holds its
/// forward-facing pose and ignores drag, so using the screen never moves it.
///
/// Owned by the phone stage (built in `initState`, disposed in `dispose`).
/// The phone's motion controller is borrowed and outlives it.
class LandingPhoneScreenViewModel extends ChangeNotifier {
  LandingPhoneScreenViewModel({required LandingPhoneMotionController motion})
    : _motion = motion;

  final LandingPhoneMotionController _motion;
  _Opened? _opened;

  bool get contactOpen => _opened == _Opened.contact;

  bool get gamesOpen => _opened == _Opened.games;

  /// Something is open over the tiles, so a drag belongs to the screen.
  bool get inUse => _opened != null;

  void openContact() => _show(_Opened.contact);

  void closeContact() {
    if (contactOpen) _show(null);
  }

  void openGames() => _show(_Opened.games);

  void closeGames() {
    if (gamesOpen) _show(null);
  }

  void _show(_Opened? opened) {
    if (_opened == opened) return;
    _opened = opened;
    _motion.setLocked(isLocked: inUse);
    notifyListeners();
  }

  /// Frees the phone if the stage goes away with something open, e.g. when
  /// the page takes its box away.
  @override
  void dispose() {
    if (inUse) _motion.setLocked(isLocked: false);
    super.dispose();
  }
}
