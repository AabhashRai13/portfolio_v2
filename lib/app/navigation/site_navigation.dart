import 'dart:async';

import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/constants/sns_links.dart';
import 'package:my_portfolio/core/services/app_launch_service.dart';

/// Opens a page that is served beside the app rather than drawn by it.
void openHtmlPage(String route) =>
    unawaited(getIt<AppLaunchService>().openPage(route));

Future<void> openResume() => openExternal(SnsLinks.resume);

Future<void> openExternal(String url) =>
    getIt<AppLaunchService>().openExternalUrl(url);
