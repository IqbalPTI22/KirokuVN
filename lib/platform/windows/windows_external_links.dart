import 'package:kirokuvn/core/system/external_links.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [url] in an external application. Injectable for tests.
typedef UrlOpener = Future<bool> Function(Uri url);

class WindowsExternalLinks implements ExternalLinks {
  WindowsExternalLinks({UrlOpener? opener}) : _open = opener ?? _launch;

  final UrlOpener _open;

  @override
  Future<bool> open(Uri url) async {
    // Only web links: never launch arbitrary schemes (e.g. file:) from data
    // that came from the network.
    if (url.scheme != 'https' && url.scheme != 'http') return false;
    try {
      return await _open(url);
    } on Exception {
      return false;
    }
  }

  static Future<bool> _launch(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);
}
