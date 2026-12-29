import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/app/router/app_routes.dart';
import 'package:my_portfolio/constants/sns_links.dart';
import 'package:my_portfolio/core/services/app_launch_service.dart';
import 'package:my_portfolio/features/contact/presentation/views/contact_panel.dart';

/// The landing hub's destinations, in display order.
enum SiteSection {
  work('Work', AppRoutes.work),
  about('About', AppRoutes.about),
  writing('Writing', AppRoutes.blog, isHtmlPage: true),
  contact('Contact', AppRoutes.contact);

  const SiteSection(this.label, this.route, {this.isHtmlPage = false});

  final String label;
  final String route;

  /// Served beside the app rather than drawn by it, so opening it loads a page.
  final bool isHtmlPage;
}

/// Contact opens as a panel over the current page; the rest are routes.
void openSiteSection(
  BuildContext context,
  SiteSection section,
) {
  if (section == SiteSection.contact) {
    unawaited(showContactPanel(context));
    return;
  }
  if (section.isHtmlPage) {
    openHtmlPage(section.route);
    return;
  }
  unawaited(context.push<void>(section.route));
}

/// Opens a page that is served beside the app rather than drawn by it.
void openHtmlPage(String route) =>
    unawaited(getIt<AppLaunchService>().openPage(route));

Future<void> openResume() => openExternal(SnsLinks.resume);

Future<void> openExternal(String url) =>
    getIt<AppLaunchService>().openExternalUrl(url);
