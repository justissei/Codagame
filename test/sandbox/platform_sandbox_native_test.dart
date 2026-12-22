@TestOn('vm')
library;

import 'package:codagame/sandbox/platform_sandbox.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

final _loaded = <String>[];

class _Platform extends WebViewPlatform {
  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => _Controller(params);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => _Navigation(params);
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params) : super.implementation();

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async {}
  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}
  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async =>
      _loaded.add(html);
}

class _Navigation extends PlatformNavigationDelegate {
  _Navigation(super.params) : super.implementation();

  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback _) async {}
}

void main() {
  test('a disposed sandbox stops the code by loading another page', () {
    WebViewPlatform.instance = _Platform();
    final sandbox = createPlatformSandbox(hidden: true, onMessage: (_) {})
      ..load('<script>/* learner */</script>');
    sandbox.dispose();
    expect(_loaded, hasLength(2));
    expect(_loaded.last, isNot(contains('learner')));
  });
}
