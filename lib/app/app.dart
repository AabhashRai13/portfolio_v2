import 'package:flutter/material.dart';
import 'package:my_portfolio/app/router/app_router.dart';
import 'package:my_portfolio/core/resources/styles/theme.dart';
import 'package:my_portfolio/core/services/smooth_wheel_scroll_controller.dart';

class PortfolioApp extends StatelessWidget {
  const PortfolioApp({super.key});

  static const String title =
      'Aabhash Rai | Senior Mobile Engineer, Flutter & Android';

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      scrollBehavior: const PortfolioScrollBehavior(),
      theme: kLightTheme,
      title: title,
      routerConfig: AppRouter.router,
    );
  }
}
