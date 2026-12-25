import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'platform_sandbox.dart';

PlatformSandbox createPlatformSandbox({
  required bool hidden,
  required ValueChanged<String> onMessage,
}) => _IframeSandbox(hidden, onMessage);

class _IframeSandbox implements PlatformSandbox {
  _IframeSandbox(bool hidden, this._onMessage) {
    web.window.addEventListener('message', _listener);
    if (hidden) {
      final frame = web.HTMLIFrameElement();
      _prepare(frame);
      frame
        ..setAttribute('aria-hidden', 'true')
        ..tabIndex = -1
        ..style.cssText =
            'position:fixed;left:-9999px;width:360px;height:640px;border:0';
      web.document.body!.append(frame);
    }
  }

  final ValueChanged<String> _onMessage;
  late final _listener = _receive.toJS;
  web.HTMLIFrameElement? _frame;
  String _document = '';

  // A shown iframe is made anew each time its view appears, and then runs the
  // last document again.
  void _prepare(web.HTMLIFrameElement frame) {
    _frame = frame
      ..setAttribute('sandbox', 'allow-scripts')
      ..title = 'Hasil kode'
      ..srcdoc = _document.toJS;
  }

  void _receive(web.MessageEvent e) {
    final data = e.data;
    if (e.source.strictEquals(_frame?.contentWindow).toDart &&
        data.isA<JSString>()) {
      _onMessage((data! as JSString).toDart);
    }
  }

  @override
  void load(String document) {
    _document = document;
    _frame?.srcdoc = document.toJS;
  }

  // The browser already passes on what the page does not scroll.
  @override
  set scrolls(bool value) {}

  @override
  Widget get view => HtmlElementView.fromTagName(
    tagName: 'iframe',
    onElementCreated: (e) {
      final frame = e as web.HTMLIFrameElement;
      _prepare(frame);
      frame.style.cssText =
          'width:100%;height:100%;border:0;background:#ffffff';
    },
  );

  @override
  void dispose() {
    web.window.removeEventListener('message', _listener);
    _frame?.remove();
  }
}
