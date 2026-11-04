import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafra/features/barcode/application/barcode_providers.dart';
import 'package:wafra/features/barcode/application/scanner_device.dart';
import 'package:wafra/features/barcode/domain/barcode_link.dart';
import 'package:wafra/features/barcode/presentation/barcode_scanner_page.dart';
import 'package:wafra/l10n/generated/app_localizations.dart';

class _FakeScannerDevice implements ScannerDevice {
  _FakeScannerDevice({this.status = ScannerStatus.ready});

  ScannerStatus status;
  ValueChanged<String>? onDetect;
  int starts = 0;
  int stops = 0;
  int disposes = 0;
  bool torch = false;

  @override
  Widget buildPreview({required ValueChanged<String> onDetect}) {
    this.onDetect = onDetect;
    return const SizedBox.expand(key: ValueKey('scanner-preview'));
  }

  void emit(String raw) => onDetect?.call(raw);

  @override
  Future<ScannerStatus> start() async {
    starts++;
    return status;
  }

  @override
  Future<void> stop() async => stops++;

  @override
  Future<void> dispose() async => disposes++;

  @override
  Future<void> toggleTorch() async => torch = !torch;

  @override
  bool get torchOn => torch;
}

void main() {
  late AppLocalizations l10n;
  late _FakeScannerDevice device;
  late bool settingsOpened;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('ar'));
  });

  setUp(() {
    settingsOpened = false;
    SharedPreferences.setMockInitialValues({});
  });

  GoRouter router() {
    return GoRouter(
      initialLocation: '/scan',
      routes: [
        GoRoute(path: '/scan', builder: (_, _) => const BarcodeScannerPage()),
        GoRoute(
          path: '/search',
          builder: (_, _) => const Scaffold(body: Text('SEARCH-RESULT')),
        ),
        GoRoute(
          path: '/medicine/:id',
          builder: (_, state) => Scaffold(
            body: Text(
              'MED-${state.pathParameters['id']}'
              '-${state.uri.queryParameters['linked']}',
            ),
          ),
        ),
        GoRoute(
          path: '/barcode-link',
          builder: (_, state) => Scaffold(
            body: Text('LINK-${state.uri.queryParameters['code']}'),
          ),
        ),
      ],
    );
  }

  Widget wrap({GoRouter? appRouter, ScannerStatus status = ScannerStatus.ready}) {
    return ProviderScope(
      overrides: [
        scannerDeviceFactoryProvider.overrideWithValue(() {
          device = _FakeScannerDevice(status: status);
          return device;
        }),
        openAppSettingsProvider.overrideWithValue(() async {
          settingsOpened = true;
        }),
      ],
      child: MaterialApp.router(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: appRouter ?? router(),
      ),
    );
  }

  Future<void> enterBarcode(WidgetTester tester, String code) async {
    await tester.enterText(find.byType(TextField), code);
    await tester.tap(find.text(l10n.barcodeManualSubmit));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the explanation and manual entry before allowing', (
    tester,
  ) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text(l10n.barcodePermissionTitle), findsOneWidget);
    expect(find.text(l10n.barcodePermissionBody), findsOneWidget);
    expect(find.text(l10n.barcodePermissionAllow), findsOneWidget);
    expect(find.byKey(const ValueKey('scanner-preview')), findsNothing);
    expect(device.starts, 0, reason: 'camera is not started before Allow');
  });

  testWidgets('allowing starts the camera and shows the preview', (
    tester,
  ) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.barcodePermissionAllow));
    await tester.pumpAndSettle();

    expect(device.starts, 1);
    expect(find.byKey(const ValueKey('scanner-preview')), findsOneWidget);
    expect(find.text(l10n.barcodePermissionTitle), findsNothing);
  });

  testWidgets('a denied camera shows the settings hint', (tester) async {
    await tester.pumpWidget(wrap(status: ScannerStatus.permissionDenied));
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.barcodePermissionAllow));
    await tester.pumpAndSettle();

    expect(find.text(l10n.barcodePermissionDeniedHint), findsOneWidget);
    expect(find.text(l10n.barcodePermissionEnable), findsOneWidget);

    await tester.tap(find.text(l10n.barcodePermissionEnable));
    await tester.pumpAndSettle();
    expect(settingsOpened, isTrue);
  });

  testWidgets('manual entry rejects a code that is too short', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await enterBarcode(tester, '123');

    expect(find.text(l10n.barcodeManualInvalid), findsOneWidget);
  });

  testWidgets('an unrecognised barcode opens the unknown sheet', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await enterBarcode(tester, '99999999');

    expect(find.text(l10n.barcodeUnknownTitle), findsOneWidget);
    expect(find.text(l10n.barcodeSearchByName), findsOneWidget);
    expect(find.text(l10n.barcodeLinkAction), findsOneWidget);
  });

  testWidgets('the unknown sheet can send the user to search', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await enterBarcode(tester, '99999999');
    await tester.tap(find.text(l10n.barcodeSearchByName));
    await tester.pumpAndSettle();

    expect(find.text('SEARCH-RESULT'), findsOneWidget);
  });

  testWidgets('a linked barcode opens the medicine with linked=1', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'barcode_links_v1': [
        BarcodeLink(
          barcode: '4006381333931',
          productId: 'med-1',
          source: BarcodeLinkSource.user,
          createdAt: DateTime(2024),
        ).toJsonString(),
      ],
    });

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await enterBarcode(tester, '4006381333931');

    expect(find.text('MED-med-1-1'), findsOneWidget);
    expect(device.stops, greaterThanOrEqualTo(1));
  });

  testWidgets('a scanned barcode triggers the same resolution', (tester) async {
    SharedPreferences.setMockInitialValues({
      'barcode_links_v1': [
        BarcodeLink(
          barcode: '4006381333931',
          productId: 'med-1',
          source: BarcodeLinkSource.user,
          createdAt: DateTime(2024),
        ).toJsonString(),
      ],
    });

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.barcodePermissionAllow));
    await tester.pumpAndSettle();

    device.emit('4006381333931');
    await tester.pumpAndSettle();

    expect(find.text('MED-med-1-1'), findsOneWidget);
  });

  testWidgets('leaving the screen disposes the camera', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(device.disposes, 1);
  });
}
