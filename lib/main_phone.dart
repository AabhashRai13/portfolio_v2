import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:my_portfolio/phone/phone_views.dart';

/// The phone on the HTML home page: a build of its own, without the games.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // The page owns its address; without this Flutter adds `#/` to it.
  setUrlStrategy(null);
  SemanticsBinding.instance.ensureSemantics();
  runWidget(const PhoneViews());
}
