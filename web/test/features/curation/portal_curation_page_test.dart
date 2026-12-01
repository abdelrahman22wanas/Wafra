import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra_admin/core/theme/portal_theme.dart';
import 'package:wafra_admin/features/curation/portal_curation_client.dart';
import 'package:wafra_admin/features/curation/portal_curation_page.dart';
import 'package:wafra_admin/l10n/generated/app_localizations.dart';

class _FakeCurationClient implements PortalCurationClient {
  String proposalStatus = 'draft';
  final items = <Map<String, dynamic>>[];
  String? createdBaseReleaseId;
  (String, String, Map<String, dynamic>, String, String?)? savedItem;
  (String, String, String)? reviewCall;

  @override
  Future<Map<String, dynamic>?> currentRelease() async => {
    'id': 'release-1',
    'bundle_version': 1,
    'payload': <String, dynamic>{'schema_version': 1},
  };

  @override
  Future<String> createProposal({
    required String kind,
    required String title,
    required String rationale,
    String? baseReleaseId,
  }) async {
    createdBaseReleaseId = baseReleaseId;
    return 'proposal-1';
  }

  @override
  Future<void> deleteItem(String itemId) async {
    items.removeWhere((item) => item['id'] == itemId);
  }

  @override
  Future<PortalCurationProposalDetail> proposalDiff(String proposalId) async =>
      PortalCurationProposalDetail(
        proposal: {
          'id': proposalId,
          'title': 'Rx proposal',
          'status': proposalStatus,
          'kind': 'rx_status',
        },
        items: items,
        proposedPayload: {
          'rx_overrides': {'otc': []},
        },
        staleBase: false,
        validation: {'ok': true},
      );

  @override
  Future<List<PortalCurationProposal>> listProposals({
    required String kind,
    int limit = 50,
    int offset = 0,
  }) async => [
    PortalCurationProposal(
      id: 'proposal-1',
      title: 'Rx proposal',
      status: proposalStatus,
      createdAt: DateTime.utc(2026, 1, 1),
    ),
  ];

  @override
  Future<void> publish(String proposalId, String notes) async {
    proposalStatus = 'published';
  }

  @override
  Future<void> review(String proposalId, String decision, String note) async {
    reviewCall = (proposalId, decision, note);
    proposalStatus = decision == 'approve' ? 'approved' : 'rejected';
  }

  @override
  Future<void> submit(String proposalId) async {
    proposalStatus = 'submitted';
  }

  @override
  Future<void> upsertItem({
    required String proposalId,
    required String itemType,
    required String matchKey,
    required Map<String, dynamic> value,
    required String rationale,
    String? sourceUrl,
  }) async {
    savedItem = (itemType, matchKey, value, rationale, sourceUrl);
    items.add({
      'id': 'item-1',
      'item_type': itemType,
      'match_key': matchKey,
      'value': value,
      'rationale': rationale,
      'source_url': sourceUrl,
    });
  }

  @override
  Future<void> withdraw(String proposalId, String note) async {
    proposalStatus = 'withdrawn';
  }
}

Widget _app(PortalCurationClient client) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: PortalTheme.light(),
  home: PortalCurationPage(client: client),
);

void main() {
  testWidgets('creates a proposal against the current release', (tester) async {
    final client = _FakeCurationClient();
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('curationNewProposalButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('curationProposalTitle')),
      'Update OTC status',
    );
    await tester.enterText(
      find.byKey(const Key('curationProposalRationale')),
      'Official source confirms this change',
    );
    await tester.tap(find.byKey(const Key('curationCreateProposal')));
    await tester.pumpAndSettle();

    expect(client.createdBaseReleaseId, 'release-1');
    expect(find.text('Rx proposal'), findsAtLeastNWidgets(2));
  });

  testWidgets('writes a typed RX curation item from a draft', (tester) async {
    final client = _FakeCurationClient();
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('curationAddItemButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('curationMatchKey')),
      'TESTMED',
    );
    await tester.enterText(
      find.byKey(const Key('curationItemRationale')),
      'Official regulator listing',
    );
    await tester.enterText(
      find.byKey(const Key('curationSourceUrl')),
      'https://example.test/medicine',
    );
    await tester.tap(find.byKey(const Key('curationSaveItem')));
    await tester.pumpAndSettle();

    expect(client.savedItem?.$1, 'rx_set');
    expect(client.savedItem?.$2, 'TESTMED');
    expect(client.savedItem?.$3, {'status': 'prescription_only'});
  });

  testWidgets('requires a reason when a reviewer rejects a proposal', (
    tester,
  ) async {
    final client = _FakeCurationClient()..proposalStatus = 'submitted';
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reject'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('curationConfirmNote')));
    await tester.pumpAndSettle();
    expect(find.text('Reject this proposal?'), findsOneWidget);
    expect(client.reviewCall, isNull);

    await tester.enterText(
      find.byKey(const Key('curationReviewNote')),
      'Source does not support the change',
    );
    await tester.tap(find.byKey(const Key('curationConfirmNote')));
    await tester.pumpAndSettle();
    expect(client.reviewCall, (
      'proposal-1',
      'reject',
      'Source does not support the change',
    ));
  });
}
