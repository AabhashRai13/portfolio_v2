import 'dart:async';

import 'package:emailjs/emailjs.dart' as emailjs;
import 'package:my_portfolio/core/services/site_analytics_service.dart';
import 'package:my_portfolio/features/contact/domain/models/contact_message.dart';
import 'package:my_portfolio/features/contact/domain/repositories/contact_repository.dart';
import 'package:my_portfolio/keys.dart';

class EmailJsContactRepository implements ContactRepository {
  EmailJsContactRepository({
    required SiteAnalyticsService analytics,
    required void Function() requireLiveSite,
  }) : _analytics = analytics,
       _requireLiveSite = requireLiveSite;

  final SiteAnalyticsService _analytics;
  final void Function() _requireLiveSite;

  @override
  Future<void> submitContactMessage(ContactMessage message) async {
    _requireLiveSite();
    await emailjs.send(
      emailJsServiceId,
      emailJsTemplateId,
      message.toTemplateParams(),
      const emailjs.Options(publicKey: emailJsPublicKey),
    );
    // Only a delivered message counts; the send above throws otherwise.
    unawaited(_analytics.logContactSubmitted());
  }
}
