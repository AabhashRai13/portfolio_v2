import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/dark_theme.dart';
import 'package:my_portfolio/core/resources/styles/theme.dart';
import 'package:my_portfolio/features/contact/presentation/controllers/contact_controller.dart';
import 'package:my_portfolio/features/landing/presentation/controllers/landing_phone_motion_controller.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_phone.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_phone_stage.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_widget_grid.dart';
import 'package:my_portfolio/phone/page_services.dart';
import 'package:my_portfolio/phone/phone_host.dart';

/// The phone alone, on a see-through box over the page that holds it.
class PhoneApp extends StatefulWidget {
  const PhoneApp({required this.host, super.key});

  final PhoneHost host;

  @override
  State<PhoneApp> createState() => _PhoneAppState();
}

class _PhoneAppState extends State<PhoneApp> with TickerProviderStateMixin {
  late final LandingPhoneMotionController _motion =
      LandingPhoneMotionController(vsync: this);
  bool _isForward = false;

  PhoneHost get _host => widget.host;

  @override
  void initState() {
    super.initState();
    _motion.addListener(_reportPose);
    _host.setting.addListener(_syncMotion);
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeOver());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
    // Tab goes on to the page after the last tile, instead of round again.
    FocusScope.of(context).traversalEdgeBehavior =
        TraversalEdgeBehavior.leaveFlutterView;
  }

  @override
  void dispose() {
    _host.setting.removeListener(_syncMotion);
    _motion.dispose();
    super.dispose();
  }

  /// The drawing of the page has its pictures already, so it stays until the
  /// phone has them too. One that is lost counts as there.
  Future<void> _takeOver() async {
    await Future.wait([
      for (final picture in LandingWidgetGrid.pictures)
        precacheImage(picture, context),
    ]);
    if (mounted) _host.showDrawn();
  }

  void _syncMotion() => _motion.sync(
    isInView: _host.setting.value.isInView,
    reduceMotion: MediaQuery.disableAnimationsOf(context),
  );

  void _reportPose() {
    final isForward = _motion.isForward;
    if (isForward == _isForward) return;
    _isForward = isForward;
    _host.showForward(isForward: isForward);
  }

  ContactController _newContact() => ContactController(
    contactRepository: PageContactRepository(_host),
    launchService: PageLaunchService(_host),
  );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _host.setting,
    child: LandingPhoneStage(
      motion: _motion,
      newContact: _newContact,
      onFollowByKey: _host.open,
    ),
    builder: (context, setting, phone) => MaterialApp(
      debugShowCheckedModeBanner: false,
      // The default empty title would replace the page's own.
      title: null,
      theme: setting.isDark ? kDarkTheme : kLightTheme,
      themeAnimationDuration: Duration.zero,
      // Not a `home`: a first route takes the keyboard's focus from the page.
      builder: (context, _) => Overlay.wrap(
        child: TickerMode(
          enabled: setting.isInView,
          child: Material(
            type: MaterialType.transparency,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fromRect(
                  rect: setting.corner & (LandingPhone.size * setting.scale),
                  child: FittedBox(
                    child: _ReadableWords(
                      scale: setting.scale,
                      child: phone!,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Lets the words shrink less than the phone around them in a short window, as
/// `--word` does for the drawn phone.
class _ReadableWords extends StatelessWidget {
  const _ReadableWords({required this.scale, required this.child});

  static const double _smallestScale = 0.8;

  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final enlarged = scale > 0 ? math.max(1, _smallestScale / scale) : 1;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(
          MediaQuery.textScalerOf(context).scale(1) * enlarged,
        ),
      ),
      child: child,
    );
  }
}
