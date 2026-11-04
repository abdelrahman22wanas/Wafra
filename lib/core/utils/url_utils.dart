import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens an arbitrary external URL (browser / store / mail). Returns false when
/// the platform cannot handle it.
Future<bool> openExternalUrl(Uri uri) => _launch(uri);

/// Opens Google Maps (web fallback on desktop) for [query].
Future<bool> openInGoogleMaps({required String query}) {
  final uri = Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': query,
  });
  return _launch(uri);
}

/// Places a phone call to [phone].
Future<bool> callPhone(String phone) {
  return _launch(Uri(scheme: 'tel', path: phone));
}

Future<bool> _launch(Uri uri) async {
  if (!await canLaunchUrl(uri)) {
    return false;
  }
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  } catch (_) {
    return false;
  }
}