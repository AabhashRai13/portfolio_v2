import 'dart:ui' show FlutterView;

import 'package:flutter/widgets.dart';
import 'package:my_portfolio/phone/page_host.dart';
import 'package:my_portfolio/phone/phone_app.dart';

/// A phone for each box the page has added. The page takes its box away on a
/// narrow window and adds a new one when there is room again.
class PhoneViews extends StatefulWidget {
  const PhoneViews({super.key});

  @override
  State<PhoneViews> createState() => _PhoneViewsState();
}

class _PhoneViewsState extends State<PhoneViews> with WidgetsBindingObserver {
  Iterable<FlutterView> get _views =>
      WidgetsBinding.instance.platformDispatcher.views;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() => setState(() {});

  @override
  Widget build(BuildContext context) => ViewCollection(
    views: [
      for (final view in _views)
        View(
          key: ValueKey(view.viewId),
          view: view,
          child: _PhoneView(viewId: view.viewId),
        ),
    ],
  );
}

class _PhoneView extends StatefulWidget {
  const _PhoneView({required this.viewId});

  final int viewId;

  @override
  State<_PhoneView> createState() => _PhoneViewState();
}

class _PhoneViewState extends State<_PhoneView> {
  late final PageHost _host = PageHost(widget.viewId);

  @override
  Widget build(BuildContext context) => PhoneApp(host: _host);
}
