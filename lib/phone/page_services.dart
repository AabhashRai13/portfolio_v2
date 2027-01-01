import 'package:my_portfolio/core/services/app_launch_service.dart';
import 'package:my_portfolio/features/contact/domain/models/contact_message.dart';
import 'package:my_portfolio/features/contact/domain/repositories/contact_repository.dart';
import 'package:my_portfolio/phone/phone_host.dart';

class PageContactRepository implements ContactRepository {
  const PageContactRepository(this._host);

  final PhoneHost _host;

  @override
  Future<void> submitContactMessage(ContactMessage message) =>
      _host.send(message);
}

class PageLaunchService implements AppLaunchService {
  const PageLaunchService(this._host);

  final PhoneHost _host;

  @override
  Future<void> openExternalUrl(String url) async => _host.openOutside(url);

  @override
  Future<void> openPage(String route) async => _host.open(route);
}
