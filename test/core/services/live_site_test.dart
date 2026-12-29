import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/core/services/live_site.dart';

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
}
