import 'dart:convert';

/// Where a barcode → medicine link came from.
///
/// [user] links are made on this device and are personal and unverified.
/// [pharmacy] is reserved for a future verified backend mapping.
enum BarcodeLinkSource {
  user,
  pharmacy;

  static BarcodeLinkSource fromWire(String? value) {
    return BarcodeLinkSource.values.firstWhere(
      (source) => source.name == value,
      orElse: () => BarcodeLinkSource.user,
    );
  }
}

/// A barcode mapped to a medicine on this device.
///
/// A link is only a shortcut: it never changes alternatives, ranking, stock or
/// prescription status.
class BarcodeLink {
  const BarcodeLink({
    required this.barcode,
    required this.productId,
    required this.source,
    required this.createdAt,
  });

  final String barcode;
  final String productId;
  final BarcodeLinkSource source;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'barcode': barcode,
    'product_id': productId,
    'source': source.name,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  static BarcodeLink? fromJson(Map<String, dynamic> json) {
    final barcode = json['barcode'];
    final productId = json['productId'] ?? json['product_id'];
    final createdAt = json['createdAt'] ?? json['created_at'];
    if (barcode is! String || productId is! String || createdAt is! int) {
      return null;
    }
    return BarcodeLink(
      barcode: barcode,
      productId: productId,
      source: BarcodeLinkSource.values.firstWhere(
        (value) => value.name == json['source'],
        orElse: () => BarcodeLinkSource.user,
      ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
    );
  }

  String toJsonString() => jsonEncode(toJson());

  static BarcodeLink? fromJsonString(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return BarcodeLink.fromJson(decoded);
    } on FormatException {
      return null;
    }
  }
}
