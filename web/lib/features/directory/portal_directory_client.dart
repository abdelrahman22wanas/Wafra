/// Data needed by the portal pharmacy directory.
///
/// Reads use the permission-checked RPC and updates use the audited RPC; the
/// web client never writes directly to pharmacy tables.
abstract interface class PortalDirectoryClient {
  Future<List<PortalPharmacy>> listPharmacies({
    int limit = 100,
    int offset = 0,
  });

  Future<void> setPharmacyVerified({
    required String pharmacyId,
    required bool verified,
    required String reason,
  });
}

class PortalPharmacy {
  const PortalPharmacy({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.address,
    required this.addressAr,
    required this.phoneMasked,
    required this.isVerified,
    required this.isMock,
    this.hoursLastUpdatedAt,
  });

  final String id;
  final String name;
  final String? nameAr;
  final String? address;
  final String? addressAr;
  final String? phoneMasked;
  final bool isVerified;
  final bool isMock;
  final DateTime? hoursLastUpdatedAt;

  factory PortalPharmacy.fromJson(Map<String, dynamic> json) {
    return PortalPharmacy(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      nameAr: json['name_ar'] as String?,
      address: json['address'] as String?,
      addressAr: json['address_ar'] as String?,
      phoneMasked: json['phone_masked'] as String?,
      isVerified: json['is_verified'] as bool? ?? false,
      isMock: json['is_mock'] as bool? ?? false,
      hoursLastUpdatedAt: DateTime.tryParse(
        json['hours_last_updated_at'] as String? ?? '',
      ),
    );
  }
}
