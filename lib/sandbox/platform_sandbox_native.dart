import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'platform_sandbox.dart';

PlatformSandbox createPlatformSandbox({
  required bool hidden,
  required ValueChanged<String> onMessage,
}) => _WebViewSandbox(onMessage);

/// A WebView runs without being shown, so hidden needs nothing extra.
class _WebViewSandbox implements PlatformSandbox {
  _WebViewSandbox(ValueChanged<String> onMessage) {
    _controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFFFFFFF))
      ..addJavaScriptChannel(
        'Sandbox',
        onMessageReceived: (m) => onMessage(m.message),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          // Links and redirects must not leave the learner's page.
          onNavigationRequest: (r) => r.url == 'about:blank'
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
        ),
      );
  }

  final _controller = WebViewController();

  /// True until the page says otherwise.
  @override
  bool scrolls = true;

  @override
  void load(String document) {
    scrolls = true;
    _controller.loadHtmlString(document);
  }

  @override
  Widget get view => WebViewWidget(
    controller: _controller,
    // Otherwise the lesson around it takes every swipe, and a page taller
    // than the preview could not be scrolled.
    gestureRecognizers: {Factory(() => _PageSwipes(() => scrolls))},
  );

  /// The controller has no dispose; an empty page stops running code. An empty
  /// string would be refused in debug builds.
  @override
  void dispose() => _controller.loadHtmlString('<!doctype html>');
}

/// Takes every touch for the page, but only while the page can scroll.
class _PageSwipes extends EagerGestureRecognizer {
  _PageSwipes(this._scrolls);

  final ValueGetter<bool> _scrolls;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      _scrolls() && super.isPointerAllowed(event);
}
