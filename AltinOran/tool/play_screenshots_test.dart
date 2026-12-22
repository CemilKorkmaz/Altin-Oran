import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:birikim_portfoy/src/app.dart';
import 'package:birikim_portfoy/src/features/prices/application/gold_price_providers.dart';
import 'package:birikim_portfoy/src/features/transactions/application/transactions_providers.dart';
import 'package:birikim_portfoy/src/features/transactions/domain/investment_transaction.dart';

Future<void> _loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  // The widget-test engine uses Ahem instead of Android's system font for
  // styles without an explicit family. Use the app font for that fallback.
  for (final family in ['Ahem', 'Roboto']) {
    final loader = FontLoader(family);
    loader.addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('render real app screens with real market data and example transactions', (tester) async {
    print('Loading fonts');
    await tester.runAsync(_loadFonts);
    print('Fonts loaded');
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    const notificationChannel = MethodChannel('dexterous.com/flutter/local_notifications');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(notificationChannel, (call) async => null);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(notificationChannel, null));
    final fixtureDir = Directory(Platform.environment['SCREENSHOT_FIXTURES_DIR']!);
    String fixture(String name) => File('${fixtureDir.path}/$name').readAsStringSync();
    final client = MockClient((request) async {
      String? name;
      if (request.url.host == 'api.gramhane.com') name = 'gramhane.json';
      if (request.url.host == 'dolarkac.com' && request.url.queryParameters['id'] == 'USD') name = 'usd_history.json';
      if (request.url.host.contains('frankfurter')) {
        final base = request.url.queryParameters['from'];
        if (base == 'USD') name = 'usd_try.json';
        if (base == 'EUR') name = 'eur_try.json';
      }
      return name == null
          ? http.Response('{}', 503)
          : http.Response(fixture(name), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });
    addTearDown(client.close);
    final key = GlobalKey();
    await tester.pumpWidget(ProviderScope(overrides: [
      httpClientProvider.overrideWithValue(client),
    ], child: RepaintBoundary(key: key, child: const BirikimPortfoyApp())));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    final container = ProviderScope.containerOf(tester.element(find.byType(BirikimPortfoyApp)));
    container.read(transactionsProvider.notifier).add(InvestmentTransaction(
      id: 'example-gold', assetType: AssetType.gramAltin, amount: 12.5,
      unitPrice: 2500, dateTime: DateTime(2025, 1, 1),
      purchaseChannel: PurchaseChannel.kuyumcuMagaza, goldPurity: GoldPurity.carat24,
      isManualPrice: true,
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    final output = Directory('../play-store-assets/screenshots')..createSync(recursive: true);
    Future<void> capture(String filename) async {
      expect(tester.takeException(), isNull);
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 3);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        File('${output.path}/$filename').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
      print('Captured $filename');
    }
    await capture('01-ana-sayfa.png');
    final bar = find.byType(BottomNavigationBar);
    await tester.tap(find.descendant(of: bar, matching: find.text('Kurlar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Dolar (USD)'), findsOneWidget);
    await capture('02-kurlar.png');
    await tester.tap(find.text('Dolar (USD)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Fiyat geçmişi'), findsOneWidget);
    expect(find.text('DolarKaç'), findsOneWidget);
    await capture('03-fiyat-grafigi.png');
    await tester.tap(find.descendant(of: bar, matching: find.text('Birikim')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await capture('04-birikim.png');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
