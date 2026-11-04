import 'package:shared_preferences/shared_preferences.dart';

import '../domain/barcode_link.dart';

/// Stores personal barcode → medicine links for this device.
///
/// A link is only a shortcut: it never changes alternatives, ranking, stock or
/// prescription status. Wafra never guesses a medicine from a barcode.
abstract interface class BarcodeRepository {
  Future<List<BarcodeLink>> allLinks();

  Future<BarcodeLink?> linkOf(String barcode);

  /// Stores [link], replacing any existing link for the same barcode (one
  /// barcode maps to one medicine on this device).
  Future<void> upsertLink(BarcodeLink link);

  Future<void> removeLink(String barcode);
}

/// [BarcodeRepository] backed by one SharedPreferences string list of JSON.
class LocalBarcodeRepository implements BarcodeRepository {
  static const String _linksKey = 'barcode_links_v1';

  @override
  Future<List<BarcodeLink>> allLinks() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeAll(prefs.getStringList(_linksKey) ?? const []);
  }

  @override
  Future<BarcodeLink?> linkOf(String barcode) async {
    final links = await allLinks();
    for (final link in links) {
      if (link.barcode == barcode) return link;
    }
    return null;
  }

  @override
  Future<void> upsertLink(BarcodeLink link) async {
    final prefs = await SharedPreferences.getInstance();
    final links = _decodeAll(prefs.getStringList(_linksKey) ?? const [])
      ..removeWhere((existing) => existing.barcode == link.barcode)
      ..add(link);
    await prefs.setStringList(
      _linksKey,
      [for (final value in links) value.toJsonString()],
    );
  }

  @override
  Future<void> removeLink(String barcode) async {
    final prefs = await SharedPreferences.getInstance();
    final links = _decodeAll(prefs.getStringList(_linksKey) ?? const [])
      ..removeWhere((existing) => existing.barcode == barcode);
    await prefs.setStringList(
      _linksKey,
      [for (final value in links) value.toJsonString()],
    );
  }

  List<BarcodeLink> _decodeAll(List<String> raw) => [
    for (final value in raw) ?BarcodeLink.fromJsonString(value),
  ];
}
