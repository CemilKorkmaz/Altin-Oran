import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:birikim_portfoy/src/features/prices/application/home_gold_quotes.dart';
import 'package:birikim_portfoy/src/features/settings/application/settings_providers.dart';

void main() {
  test('language defaults do not assume a physical location', () {
    expect(defaultHomeCurrency('tr'), 'TRY');
    expect(defaultGoldUnit('tr'), GoldUnit.gram);
    expect(defaultHomeCurrency('ja'), 'JPY');
    expect(defaultGoldUnit('ja'), GoldUnit.ounce);
    expect(defaultHomeCurrency('de'), 'EUR');
    expect(defaultHomeCurrency('fa'), 'IRT');
    expect(defaultHomeCurrency('ar'), 'USD');
    expect(defaultHomeCurrency('unknown'), 'USD');
  });
  test('settings persist selected source, unit and currency', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = AppSettingsNotifier(prefs);
    settings.setLanguage('ja');
    expect(settings.state.homeCurrency, 'JPY');
    expect(settings.state.homeUnit, GoldUnit.ounce);
    settings.setHomeSource(HomeGoldSource.dolarKac);
    expect(settings.state.homeCurrency, 'TRY');
    settings.setHomeCurrency('JPY');
    expect(settings.state.homeSource, HomeGoldSource.goldpriceDev);
    settings.completeOnboarding();
    settings.setHomeUnit(GoldUnit.gram);
    settings.setLanguage('de');
    final restored = AppSettingsNotifier(prefs);
    expect(restored.state.homeCurrency, 'JPY');
    expect(restored.state.homeUnit, GoldUnit.gram);
    expect(restored.state.homeSource, HomeGoldSource.goldpriceDev);
    settings.dispose(); restored.dispose();
  });
  test('spot quotes preserve ounce unit, currency, timestamp and delay', () async {
    final now = DateTime.now().toUtc().toIso8601String();
    final mock = MockClient((request) async {
      expect(request.url.host, 'api.goldprice.dev');
      expect(request.url.queryParameters['symbol'], 'XAU-JPY-SPOT');
      return http.Response(jsonEncode({'symbols':[{'symbol':'XAU', 'quote_currency':'JPY',
        'unit':'troy_ounce', 'price':'3110.34768', 'computed_at':now, 'is_stale':false}], 'delayed_minutes':15}), 200);
    });
    addTearDown(mock.close);
    final quote = await HomeGoldClient(mock).fetch(HomeGoldSource.goldpriceDev, 'JPY');
    expect(quote.pricePerGram, closeTo(100, 0.00001));
    expect(quote.pricePerOunce, closeTo(3110.34768, 0.00001));
    expect(quote.currency, 'JPY');
    expect(quote.isDelayed, true);
    expect(() => HomeGoldClient.parse(HomeGoldSource.goldpriceDev, 'USD', {'symbols':[{'symbol':'XAU','quote_currency':'JPY','unit':'troy_ounce','price':'1','computed_at':now}]}), throwsFormatException);
  });
  test('parses TRY, EGP, PKR and Iranian toman without mixing markets', () {
    final now = DateTime.now().toUtc();
    final iso = now.toIso8601String();
    final d = HomeGoldClient.parse(HomeGoldSource.dolarKac, 'TRY', {'id':'GRAM','ask':6000,'ts':now.millisecondsSinceEpoch});
    expect(d.pricePerGram, 6000);
    final egypt = HomeGoldClient.parse(HomeGoldSource.daleelak, 'EGP', {'assets':[{'id':'GOLD24K-EGP','unit':'EGP/g','observedAt':iso,'directions':{'buy':{'best':{'value':6548}}}}]});
    expect(egypt.pricePerGram, 6548);
    final pakistan = HomeGoldClient.parse(HomeGoldSource.crozax, 'PKR', {'gold':{'pkr_per_10g_24k':320000},'updated':iso});
    expect(pakistan.pricePerGram, 32000);
    final iran = HomeGoldClient.parse(HomeGoldSource.nerkhsanj, 'IRT', {'date':'1403/01/01','time':'12:30','rates':{'gold24':1000}});
    expect(iran.updatedAt.toUtc(), DateTime.utc(2024,3,20,9));
    expect(iran.currency, 'IRT');
    expect(() => HomeGoldClient.parse(HomeGoldSource.dolarKac, 'USD', {'id':'GRAM','ask':6000,'ts':now.millisecondsSinceEpoch}), throwsFormatException);
  });
  test('Turkpidya uses the 24k sell quote and marks its keyless cache delayed', () {
    final now = DateTime.now().toUtc().toIso8601String();
    final quote = HomeGoldClient.parse(HomeGoldSource.turkpidya, 'TRY', {
      'currency':'TRY', 'last_updated':now,
      'prices':[{'type':'gram_18k','sell':4500}, {'type':'gram_24k','sell':6000}],
    });
    expect(quote.pricePerGram, 6000);
    expect(quote.isDelayed, true);
    expect(homeSourceLink(HomeGoldSource.turkpidya)!.host, 'turkpidya.com');
  });
  test('completing onboarding saves the suggested language and home preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final notifier = AppSettingsNotifier(prefs);
    final language = notifier.state.languageTag;
    notifier.completeOnboarding();
    expect(prefs.getString('app.language'), language);
    expect(prefs.getString('home.currency'), notifier.state.homeCurrency);
    notifier.dispose();
  });
  test('bad data and HTTP failure are never presented as prices', () async {
    final client = MockClient((_) async => http.Response('{}', 503));
    addTearDown(client.close);
    await expectLater(HomeGoldClient(client).fetch(HomeGoldSource.dolarKac, 'TRY'), throwsStateError);
    expect(() => HomeGoldClient.parse(HomeGoldSource.goldpriceDev, 'USD', {'symbols':[]}), throwsFormatException);
  });
}
