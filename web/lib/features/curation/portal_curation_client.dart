abstract interface class PortalCurationClient {
  Future<List<PortalCurationProposal>> listProposals({
    required String kind,
    int limit = 50,
    int offset = 0,
  });
  Future<Map<String, dynamic>?> currentRelease();
  Future<PortalCurationProposalDetail> proposalDiff(String proposalId);
  Future<String> createProposal({
    required String kind,
    required String title,
    required String rationale,
    String? baseReleaseId,
  });
  Future<void> upsertItem({
    required String proposalId,
    required String itemType,
    required String matchKey,
    required Map<String, dynamic> value,
    required String rationale,
    String? sourceUrl,
  });
  Future<void> deleteItem(String itemId);
  Future<void> submit(String proposalId);
  Future<void> withdraw(String proposalId, String note);
  Future<void> review(String proposalId, String decision, String note);
  Future<void> publish(String proposalId, String notes);
}

class PortalCurationProposal {
  const PortalCurationProposal({
    required this.id,
    required this.title,
    required this.status,
    required this.createdAt,
    this.proposedByName,
    this.reviewedByName,
    this.bundleVersion,
  });

  final String id;
  final String title;
  final String status;
  final DateTime? createdAt;
  final String? proposedByName;
  final String? reviewedByName;
  final int? bundleVersion;

  factory PortalCurationProposal.fromJson(Map<String, dynamic> json) =>
      PortalCurationProposal(
        id: json['proposal_id'] as String,
        title: json['title'] as String? ?? '',
        status: json['status'] as String? ?? 'draft',
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
        proposedByName: json['proposed_by_name'] as String?,
        reviewedByName: json['reviewed_by_name'] as String?,
        bundleVersion: (json['bundle_version'] as num?)?.toInt(),
      );
}

class PortalCurationProposalDetail {
  const PortalCurationProposalDetail({
    required this.proposal,
    required this.items,
    required this.proposedPayload,
    required this.staleBase,
    required this.validation,
  });

  final Map<String, dynamic> proposal;
  final List<Map<String, dynamic>> items;
  final Map<String, dynamic> proposedPayload;
  final bool staleBase;
  final Map<String, dynamic> validation;

  factory PortalCurationProposalDetail.fromJson(Map<String, dynamic> json) =>
      PortalCurationProposalDetail(
        proposal: Map<String, dynamic>.from(json['proposal'] as Map),
        items: (json['items'] as List<dynamic>? ?? const [])
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList(growable: false),
        proposedPayload: Map<String, dynamic>.from(
          json['proposed_payload'] as Map? ?? const {},
        ),
        staleBase: json['stale_base'] as bool? ?? false,
        validation: Map<String, dynamic>.from(
          json['validation'] as Map? ?? const {},
        ),
      );
}
