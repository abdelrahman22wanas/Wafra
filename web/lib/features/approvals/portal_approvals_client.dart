abstract interface class PortalApprovalsClient {
  Future<List<PortalApproval>> listApprovals({
    required String status,
    String? query,
    int limit = 50,
    int offset = 0,
  });

  Future<void> decide({
    required String profileId,
    required String decision,
    String? pharmacyId,
    required String note,
  });
}

class PortalApproval {
  const PortalApproval({
    required this.profileId,
    required this.displayName,
    required this.phoneMasked,
    required this.pharmacyName,
    required this.submittedAt,
    required this.status,
    required this.source,
    this.requestId,
    this.pharmacyId,
  });

  final String profileId;
  final String? requestId;
  final String? displayName;
  final String? phoneMasked;
  final String? pharmacyId;
  final String? pharmacyName;
  final DateTime? submittedAt;
  final String status;
  final String source;

  factory PortalApproval.fromJson(Map<String, dynamic> json) {
    return PortalApproval(
      profileId: json['profile_id'] as String,
      requestId: json['request_id'] as String?,
      displayName: json['display_name'] as String?,
      phoneMasked: json['phone_masked'] as String?,
      pharmacyId: json['pharmacy_id'] as String?,
      pharmacyName: json['pharmacy_name'] as String?,
      submittedAt: DateTime.tryParse(json['submitted_at'] as String? ?? ''),
      status: json['status'] as String? ?? 'pending',
      source: json['source'] as String? ?? 'request',
    );
  }
}
