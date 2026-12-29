import 'dart:async';

import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/app/router/app_routes.dart';
import 'package:my_portfolio/constants/sns_links.dart';
import 'package:my_portfolio/core/services/app_launch_service.dart';

/// The site's sections, in display order. Each is an HTML page served beside
/// the app, so opening one leaves it.
enum SiteSection {
  work('Work', AppRoutes.work),
  about('About', AppRoutes.about),
  writing('Writing', AppRoutes.blog),
  contact('Contact', AppRoutes.contact);

  const SiteSection(this.label, this.route);

  final String label;
  final String route;
}

/// Opens a page that is served beside the app rather than drawn by it.
void openHtmlPage(String route) =>
    unawaited(getIt<AppLaunchService>().openPage(route));

Future<void> openResume() => openExternal(SnsLinks.resume);

Future<void> openExternal(String url) =>
    getIt<AppLaunchService>().openExternalUrl(url);
