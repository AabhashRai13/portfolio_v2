import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_portfolio/features/contact/presentation/controllers/contact_controller.dart';
import 'package:my_portfolio/features/contact/presentation/views/phone_contact_form.dart';
import 'package:my_portfolio/features/landing/domain/models/home_tile.dart';
import 'package:my_portfolio/features/landing/presentation/controllers/landing_phone_motion_controller.dart';
import 'package:my_portfolio/features/landing/presentation/controllers/landing_phone_screen_view_model.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_home_screen.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_phone.dart';

/// [LandingPhoneScreenViewModel] decides.
class LandingPhoneStage extends StatefulWidget {
  const LandingPhoneStage({
    required this.motion,
    required this.newContact,
    required this.onFollowByKey,
    super.key,
  });

  final LandingPhoneMotionController motion;
  final ContactController Function() newContact;

  /// Opens a tile's page for a key press.
  final ValueChanged<String> onFollowByKey;

  @override
  State<LandingPhoneStage> createState() => _LandingPhoneStageState();
}

/// Owns the screen view model's lifetime.
class _LandingPhoneStageState extends State<LandingPhoneStage> {
  late final _screen = LandingPhoneScreenViewModel(motion: widget.motion);

  /// The next key goes on from the tile that the form came from.
  bool _contactClosedByKey = false;

  @override
  void dispose() {
    _screen.dispose();
    super.dispose();
  }

  void _open(HomeTile tile) {
    switch (tile) {
      case HomeTile.contact:
        _screen.openContact();
      case HomeTile.games:
        _screen.openGames();
      case HomeTile.work || HomeTile.about || HomeTile.writing:
        throw ArgumentError('${tile.label} is a link to its page');
    }
  }

  void _closeContact() {
    _contactClosedByKey =
        HardwareKeyboard.instance.logicalKeysPressed.isNotEmpty;
    _screen.closeContact();
  }

  Widget _layOut(Widget? arriving, List<Widget> leaving) => Stack(
    alignment: Alignment.center,
    children: [
      for (final child in leaving) _place(child, isLeaving: true),
      if (arriving != null) _place(arriving, isLeaving: false),
    ],
  );

  /// What leaves is only a picture. Still there for the keyboard and for screen
  /// readers, it would take the focus from what arrives.
  Widget _place(Widget child, {required bool isLeaving}) => ExcludeFocus(
    key: child.key,
    excluding: isLeaving,
    child: ExcludeSemantics(excluding: isLeaving, child: child),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _screen,
      builder: (context, _) => LandingPhone(
        motion: widget.motion,
        interactive: !_screen.inUse,
        child: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          // Flutter's own brings back a screen that is still leaving, and one
          // that comes back that way does not take the focus again.
          transitionBuilder: (child, fading) =>
              FadeTransition(opacity: fading, child: child),
          layoutBuilder: _layOut,
          child: _screen.contactOpen
              ? PhoneContactForm(
                  key: const ValueKey<String>('phone-contact-form'),
                  newController: widget.newContact,
                  onClose: _closeContact,
                )
              : LandingHomeScreen(
                  key: const ValueKey<String>('phone-home-screen'),
                  gamesOpen: _screen.gamesOpen,
                  onOpen: _open,
                  onCloseGames: _screen.closeGames,
                  onFollowByKey: widget.onFollowByKey,
                  focusesContact: _contactClosedByKey,
                ),
        ),
      ),
    );
  }
}
