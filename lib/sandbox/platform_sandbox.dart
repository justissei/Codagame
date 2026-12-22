import 'package:flutter/widgets.dart';

export 'platform_sandbox_native.dart'
    if (dart.library.js_interop) 'platform_sandbox_web.dart';

/// The iframe or WebView that runs one document at a time.
abstract class PlatformSandbox {
  void load(String document);
  Widget get view;
  void dispose();
}
