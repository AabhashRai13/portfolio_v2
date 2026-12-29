import 'package:url_launcher/url_launcher.dart';

/// Leaves the app, for another site or for a page of this one that the app does
/// not draw.
abstract class AppLaunchService {
  Future<void> openExternalUrl(String url);

  Future<void> openPage(String route);
}

class UrlLauncherAppLaunchService implements AppLaunchService {
  const UrlLauncherAppLaunchService();

  @override
  Future<void> openExternalUrl(String url) async {
    final uri = Uri.parse(url);
    final launched = await launchUrl(
      uri,
      webOnlyWindowName: '_blank',
    );

    if (!launched) {
      throw Exception('Unable to open $url');
    }
  }

  @override
  Future<void> openPage(String route) async {
    await launchUrl(Uri.base.resolve(route), webOnlyWindowName: '_self');
  }
}
