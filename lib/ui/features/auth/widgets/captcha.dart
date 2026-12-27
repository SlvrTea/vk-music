import 'dart:collection';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:in_app_webview_flutter/flutter_inappwebview.dart';

@RoutePage()
class CaptchaScreen extends StatelessWidget {
  const CaptchaScreen({super.key, required this.uri});

  final String uri;

  final String _interceptorJs = '''
    (function() {
      const origFetch = window.fetch;
      window.fetch = async function(...args) {
        const response = await origFetch.apply(this, args);
        const url = args[0] ? args[0].toString() : '';
        if (url.includes('captchaNotRobot.check')) {
          const clone = response.clone();
          clone.json().then(data => {
            if (data && data.response && data.response.success_token) {
              window.flutter_inappwebview.callHandler(
                'onVkCaptchaSolved',
                data.response.success_token
              );
            }
          }).catch(() => {});
        }
        return response;
      };
    })();
  ''';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: InAppWebView(
        initialUrlRequest: URLRequest(url: WebUri(uri)),
        initialUserScripts: UnmodifiableListView([
          UserScript(
            source: _interceptorJs,
            injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
          ),
        ]),
        initialSettings: InAppWebViewSettings(
          useShouldInterceptFetchRequest: true,
          javaScriptEnabled: true,
          domStorageEnabled: true,
          databaseEnabled: true,
          thirdPartyCookiesEnabled: true,
          cacheEnabled: true,
          useShouldOverrideUrlLoading: true,
          userAgent:
              "KateMobileAndroid/109.1 lite-550 (Android 13; SDK 33; x86_64; Google Pixel 5; ru)",
        ),
        onWebViewCreated: (controller) {
          controller.addJavaScriptHandler(
            handlerName: 'onVkCaptchaSolved',
            callback: (args) {
              if (args.isNotEmpty && context.mounted) {
                final successToken = args[0].toString();
                context.maybePop(successToken);
              }
            },
          );
        },
        onUpdateVisitedHistory: (controller, uri, _) async {
          if (uri != null && uri.queryParameters.containsKey('success_token')) {
            final token = uri.queryParameters['success_token'];
            if (context.mounted) context.maybePop(token);
          }
        },
      ),
    );
  }
}
