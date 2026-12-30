import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:my_portfolio/features/contact/domain/models/contact_message.dart';
import 'package:my_portfolio/phone/phone_host.dart';

/// The page's side of the phone, as `site/src/features/home/phone/phone.ts` writes it.
extension type _Page._(JSObject _) implements JSObject {
  external void listen(JSFunction onSetting);
  external JSPromise<JSAny?> send(String name, String email, String message);
  external void open(String route);
  external void openOutside(String url);
  // ignore: avoid_positional_boolean_parameters, JavaScript has no named ones.
  external void showForward(bool isForward);
  external void showDrawn();
}

extension type _Setting._(JSObject _) implements JSObject {
  external bool get isDark;
  external bool get isInView;
  external double get left;
  external double get top;
  external double get scale;
}

class PageHost implements PhoneHost {
  PageHost(int viewId) : _page = ui_web.views.getInitialData(viewId)! as _Page {
    _page.listen(_update.toJS);
  }

  final _Page _page;

  final ValueNotifier<PhoneSetting> _setting = ValueNotifier(
    const PhoneSetting(
      isDark: false,
      isInView: true,
      corner: Offset.zero,
      scale: 1,
    ),
  );

  @override
  ValueListenable<PhoneSetting> get setting => _setting;

  void _update(_Setting setting) => _setting.value = PhoneSetting(
    isDark: setting.isDark,
    isInView: setting.isInView,
    corner: Offset(setting.left, setting.top),
    scale: setting.scale,
  );

  @override
  Future<void> send(ContactMessage message) =>
      _page.send(message.name, message.email, message.message).toDart;

  @override
  void open(String route) => _page.open(route);

  @override
  void openOutside(String url) => _page.openOutside(url);

  @override
  void showForward({required bool isForward}) => _page.showForward(isForward);

  @override
  void showDrawn() => _page.showDrawn();
}
