import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:birikim_portfoy/src/features/rates/application/rate_history.dart';
import 'package:birikim_portfoy/src/features/rates/presentation/rate_history_chart.dart';

void main() {
  test('DolarKaç history uses close prices, verifies asset and orders points', () async {
    var calls = 0;
    final mock = MockClient((request) async {
      calls++;
      expect(request.url.host, 'dolarkac.com');
      expect(request.url.queryParameters['id'], 'GRAM');
      expect(request.url.queryParameters['from'], '2024-01-01');
      expect(request.url.queryParameters['to'], '2024-01-31');
      return http.Response(jsonEncode({'id':'GRAM', 'points':[
        [1706742000, 10, 15, 8, 12], [1706655600, 20, 25, 18, 22],
        [1706742000, 10, 15, 8, 13], [1706743000, 1, 1, 1, -1],
      ]}), 200);
    });
    addTearDown(mock.close);
    final history = await RateHistoryClient(mock, clock: () => DateTime.utc(2024, 1, 31)).fetch('gold_gram', 30);
    expect(calls, 1);
    expect(history.currency, 'TRY');
    expect(history.source, 'DolarKaç');
    expect(history.points.map((p) => p.value).toList(), [22, 13]);
    expect(RateHistoryClient.parseDolarKac({'id':'USD','points':[[1706655600,1,1,1,1]]}, 'GRAM'), isEmpty);
  });
  test('CoinGecko fallback uses selected coin and TRY without fabricating prices', () async {
    final hosts = <String>[];
    final mock = MockClient((request) async {
      hosts.add(request.url.host);
      if (request.url.host == 'dolarkac.com') return http.Response('{}', 404);
      expect(request.url.path, '/api/v3/coins/bitcoin/market_chart');
      expect(request.url.queryParameters['vs_currency'], 'try');
      return http.Response(jsonEncode({'prices':[[1706655600000, 500], [1706742000000, 510]]}), 200);
    });
    addTearDown(mock.close);
    final history = await RateHistoryClient(mock).fetch('crypto_btc', 30);
    expect(hosts, ['dolarkac.com', 'api.coingecko.com']);
    expect(history.source, 'CoinGecko');
    expect(history.points.last.value, 510);
    expect(history.currency, 'TRY');
  });
  test('unsupported instruments and network errors do not create charts', () async {
    final mock = MockClient((_) async => http.Response('{}', 503));
    addTearDown(mock.close);
    final client = RateHistoryClient(mock);
    await expectLater(client.fetch('gold_gram_18', 30), throwsA(isA<HistoryUnavailable>()));
    await expectLater(client.fetch('fx_usd_try', 30), throwsA(isA<HistoryRequestFailed>()));
    await expectLater(client.fetch('fx_usd_try', 14), throwsA(isA<HistoryUnavailable>()));
  });
  testWidgets('history panel draws genuine data and switches period on a small screen', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final requests = <(String, int)>[];
    await tester.pumpWidget(ProviderScope(overrides: [
      rateHistoryProvider.overrideWith((ref, request) async {
        requests.add(request);
        return RateHistory(points: [HistoryPoint(DateTime.utc(2024, 1, 1), 100), HistoryPoint(DateTime.utc(2024, 1, 2), 120)],
          currency: 'TRY', source: 'DolarKaç', link: Uri.https('dolarkac.com', '/'));
      }),
    ], child: const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: Padding(
      padding: EdgeInsets.all(24), child: RateHistoryChart(itemId: 'gold_gram')))))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text('Günlük kapanış · TRY'), findsOneWidget);
    expect(find.text('DolarKaç'), findsOneWidget);
    await tester.tap(find.text('90d'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(requests, contains(('gold_gram', 90)));
    expect(tester.takeException(), isNull);
  });
}
