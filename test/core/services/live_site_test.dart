import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/core/services/live_site.dart';
import 'package:my_portfolio/core/services/site_analytics_service.dart';
import 'package:my_portfolio/features/blog_detail/data/datasources/blog_detail_remote_data_source.dart';
import 'package:my_portfolio/features/contact/data/repositories/email_js_contact_repository.dart';
import 'package:my_portfolio/features/contact/domain/models/contact_message.dart';

LiveSite _site(String address) => LiveSite(Uri.parse(address));

void main() {
  test('only aabhashrai.com is the live site', () {
    expect(_site('https://aabhashrai.com/blog').isLive, isTrue);
    expect(_site('http://localhost:8080/').isLive, isFalse);
    expect(_site('http://127.0.0.1:8099/').isLive, isFalse);
    expect(_site('https://aabhashrai.com.example.test/').isLive, isFalse);
  });

  test('a copy of the site is told apart before it writes or sends', () {
    expect(_site('https://aabhashrai.com/').requireLive, returnsNormally);
    expect(
      _site('http://localhost/').requireLive,
      throwsA(isA<NotLiveSiteException>()),
    );
  });

  group('on a copy of the site', () {
    final copy = _site('http://localhost/');

    test('a view, like or comment never reaches Firestore', () {
      final posts = BlogDetailRemoteDataSource(
        firestore: () => fail('Firestore was touched'),
        requireLiveSite: copy.requireLive,
      );
      final isRefused = throwsA(isA<NotLiveSiteException>());
      expect(() => posts.createView('post', 'session'), isRefused);
      expect(() => posts.createLike('post', 'browser'), isRefused);
      expect(
        () => posts.createComment(
          postId: 'post',
          authorName: 'Reader',
          message: 'Hello',
        ),
        isRefused,
      );
    });

    test('a contact message is not sent', () {
      final contact = EmailJsContactRepository(
        analytics: SiteAnalyticsService(
          analytics: () => fail('Analytics was touched'),
        ),
        requireLiveSite: copy.requireLive,
      );
      expect(
        contact.submitContactMessage(
          const ContactMessage(name: 'A', email: 'a@b.co', message: 'Hi'),
        ),
        throwsA(isA<NotLiveSiteException>()),
      );
    });
  });
}
