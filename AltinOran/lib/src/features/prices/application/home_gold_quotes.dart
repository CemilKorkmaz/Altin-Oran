import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shamsi_date/shamsi_date.dart';
import '../../settings/application/settings_providers.dart';
import 'api_config.dart';
import 'gold_price_providers.dart';
import 'metal_price_parser.dart';

const troyOunceGrams = 31.1034768;
const homeCurrencies = ['TRY', 'USD', 'EUR', 'JPY', 'KRW', 'CNY', 'ILS', 'INR', 'DKK', 'EGP', 'PKR', 'IRT'];

String homeSourceName(HomeGoldSource source) => switch (source) {
  HomeGoldSource.gramhane => 'Gramhane',
  HomeGoldSource.metalPriceApi => 'MetalPriceAPI',
  HomeGoldSource.goldpriceDev => 'goldprice.dev',
  HomeGoldSource.dolarKac => 'DolarKaç',
  HomeGoldSource.turkpidya => 'Turkpidya / BigPara',
  HomeGoldSource.crozax => 'CROZAX Reference Rate',
  HomeGoldSource.daleelak => 'Daleelak · Egypt 24K',
  HomeGoldSource.nerkhsanj => 'Nerkhsanj · toman',
};

Uri? homeSourceLink(HomeGoldSource source) => switch (source) {
  HomeGoldSource.gramhane => Uri.https('api.gramhane.com', '/'),
  HomeGoldSource.metalPriceApi => Uri.https('metalpriceapi.com', '/'),
  HomeGoldSource.goldpriceDev => Uri.https('goldprice.dev', '/'),
  HomeGoldSource.dolarKac => Uri.https('dolarkac.com', '/'),
  HomeGoldSource.turkpidya => Uri.parse('https://turkpidya.com/gold-prices/?utm_source=api&utm_medium=credit&utm_campaign=gold&utm_content=altinoran'),
  HomeGoldSource.crozax => Uri.https('crozax.com', '/gold-rate-pakistan'),
  HomeGoldSource.daleelak => Uri.https('getdaleelak.com', '/en/metals/gold-24k/buy'),
  HomeGoldSource.nerkhsanj => Uri.https('nerkh.jahankhahan.shop', '/developers/en'),
};

class HomeGoldQuote {
  const HomeGoldQuote({required this.pricePerGram, required this.currency,
    required this.updatedAt, required this.source, this.delayed = false});
  final double pricePerGram;
  final String currency;
  final DateTime updatedAt;
  final HomeGoldSource source;
  final bool delayed;
  double get pricePerOunce => pricePerGram * troyOunceGrams;
  bool get isDelayed => delayed || DateTime.now().toUtc().difference(updatedAt.toUtc()) > const Duration(minutes: 20);
}

/// Parses native-currency gold quotes only. A failed/mismatched source never
/// silently falls back to another provider or relabels another currency.
class HomeGoldClient {
  HomeGoldClient(this.client);
  final http.Client client;
  // One-minute in-memory caching honours the providers' minimum cache interval.
  // Cache keys include currency, so switching markets never reuses a wrong quote.
  static final Map<String, (DateTime, HomeGoldQuote)> _cache = {};
  static final Map<String, Future<HomeGoldQuote>> _pending = {};
  static (DateTime, Map<String, dynamic>)? _crozaxPayload;
  static Future<Map<String, dynamic>>? _crozaxPending;

  Future<Map<String, dynamic>> _load(Uri uri) async {
    final response = await client.get(uri, headers: {'Accept':'application/json'}).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) throw StateError('Source unavailable');
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map<String, dynamic>) throw const FormatException('Invalid quote');
    return data;
  }

  Future<Map<String, dynamic>> _loadCrozax(Uri uri) async {
    final cached = _crozaxPayload;
    if (cached != null && DateTime.now().difference(cached.$1) < const Duration(minutes: 1)) return cached.$2;
    final pending = _crozaxPending;
    if (pending != null) return pending;
    final future = _load(uri);
    _crozaxPending = future;
    try {
      final data = await future;
      _crozaxPayload = (DateTime.now(), data);
      return data;
    } finally {
      _crozaxPending = null;
    }
  }
  Future<HomeGoldQuote> fetch(HomeGoldSource source, String currency) async {
    final key = '${source.name}:$currency';
    final cached = _cache[key];
    if (cached != null && DateTime.now().difference(cached.$1) < const Duration(minutes: 1)) return cached.$2;
    final inFlight = _pending[key];
    if (inFlight != null) return inFlight;
    final future = _fetch(source, currency);
    _pending[key] = future;
    try {
      final quote = await future;
      _cache[key] = (DateTime.now(), quote);
      return quote;
    } finally {
      _pending.remove(key);
    }
  }

  Future<HomeGoldQuote> _fetch(HomeGoldSource source, String currency) async {
    final native = switch (source) {
      HomeGoldSource.dolarKac || HomeGoldSource.turkpidya || HomeGoldSource.gramhane => 'TRY',
      HomeGoldSource.crozax => currency == 'PKR' ? 'PKR' : 'USD', HomeGoldSource.daleelak => 'EGP', HomeGoldSource.nerkhsanj => 'IRT', _ => null,
    };
    if (native != null && native != currency) throw StateError('Currency not supported by source');
    final uri = switch (source) {
      HomeGoldSource.goldpriceDev => Uri.https('api.goldprice.dev', '/v1/prices', {'symbol': 'XAU-$currency-SPOT'}),
      HomeGoldSource.dolarKac => Uri.https('dolarkac.com', '/api/v1/prices/GRAM'),
      HomeGoldSource.turkpidya => Uri.https('turkpidya.com', '/wp-json/turkpidya-data/v1/gold', {'category': 'gram', 'app': 'altinoran'}),
      HomeGoldSource.crozax => Uri.https('crozax.com', '/api/v1/rates'),
      HomeGoldSource.daleelak => Uri.https('getdaleelak.com', '/api/v1/feed.json', {'asset': 'gold-24k'}),
      HomeGoldSource.nerkhsanj => Uri.https('nerkh.jahankhahan.shop', '/data/live.json'),
      HomeGoldSource.metalPriceApi => Uri.https('api.metalpriceapi.com', '/v1/latest', {'api_key': metalPriceApiKey, 'base': currency, 'currencies': 'XAU'}),
      HomeGoldSource.gramhane => Uri.https('api.gramhane.com', '/v1/prices.json'),
    };
    final data = source == HomeGoldSource.crozax ? await _loadCrozax(uri) : await _load(uri);
    return parse(source, currency, data);
  }

  static HomeGoldQuote parse(HomeGoldSource source, String currency, Map<String, dynamic> data) {
    double? number(dynamic x) => x is num ? x.toDouble() : double.tryParse(x?.toString() ?? '');
    DateTime? date(dynamic x) => x is String ? DateTime.tryParse(x) : null;
    double? perGram;
    DateTime? updated;
    var delayed = false;
    switch (source) {
      case HomeGoldSource.goldpriceDev:
        final symbols = data['symbols'];
        if (symbols is List && symbols.isNotEmpty && symbols.first is Map) {
          final row = symbols.first as Map;
          if (row['symbol'] == 'XAU' && row['quote_currency'] == currency && row['unit'] == 'troy_ounce') {
            final price = number(row['price']);
            perGram = price == null ? null : price / troyOunceGrams;
            updated = date(row['computed_at']);
            delayed = row['is_stale'] == true || (number(data['delayed_minutes']) ?? 0) > 0;
          }
        }
        break;
      case HomeGoldSource.dolarKac:
        if (currency == 'TRY' && data['id'] == 'GRAM') {
          perGram = number(data['ask']) ?? number(data['last']);
          final ms = number(data['ts']);
          updated = ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms.toInt(), isUtc: true);
          delayed = data['stale'] == true;
        }
        break;
      case HomeGoldSource.turkpidya:
        final rows = data['prices'];
        if (currency == 'TRY' && data['currency'] == 'TRY' && rows is List) {
          for (final row in rows) {
            if (row is Map && row['type'] == 'gram_24k') perGram = number(row['sell']);
          }
          updated = date(data['last_updated']);
          delayed = true; // keyless snapshot may be 20 minutes old
        }
        break;
      case HomeGoldSource.crozax:
        if ((currency == 'USD' || currency == 'PKR') && data['gold'] is Map) {
          final p = number((data['gold'] as Map)[currency == 'USD' ? 'usd_per_oz' : 'pkr_per_10g_24k']);
          perGram = p == null ? null : p / (currency == 'USD' ? troyOunceGrams : 10);
          updated = date(data['updated']);
        }
        break;
      case HomeGoldSource.daleelak:
        final rows = data['assets'];
        if (currency == 'EGP' && rows is List) {
          for (final row in rows) {
            if (row is Map && row['id'] == 'GOLD24K-EGP' && row['unit'] == 'EGP/g') {
              final directions = row['directions'];
              if (directions is Map && directions['buy'] is Map && directions['buy']['best'] is Map) {
                perGram = number(directions['buy']['best']['value']);
              }
              updated = date(row['observedAt']);
              delayed = row['freshness'] is Map && row['freshness']['stale'] == true;
            }
          }
        }
        break;
      case HomeGoldSource.nerkhsanj:
        if (currency == 'IRT' && data['rates'] is Map && data['date'] is String) {
          perGram = number((data['rates'] as Map)['gold24']);
          final parts = (data['date'] as String).split('/').map(int.parse).toList();
          final clock = (data['time'] as String? ?? '').split(':');
          if (parts.length == 3) {
            final gregorian = Jalali(parts[0], parts[1], parts[2]).toGregorian();
            final hour = clock.length == 2 ? int.tryParse(clock[0]) ?? 0 : 0;
            final minute = clock.length == 2 ? int.tryParse(clock[1]) ?? 0 : 0;
            updated = DateTime.utc(gregorian.year, gregorian.month, gregorian.day, hour, minute).subtract(const Duration(hours: 3, minutes: 30));
            delayed = clock.length != 2;
          }
        }
        break;
      case HomeGoldSource.metalPriceApi:
        if (data['success'] == true && data['base'] == currency && data['rates'] is Map) {
          final rates = Map<String, dynamic>.from(data['rates'] as Map);
          final p = metalPricePerOunce(rates, 'XAU', currency);
          perGram = p == null ? null : p / troyOunceGrams;
          final ts = number(data['timestamp']);
          updated = ts == null ? null : DateTime.fromMillisecondsSinceEpoch(ts.toInt() * 1000, isUtc: true);
        }
        break;
      case HomeGoldSource.gramhane:
        throw UnsupportedError('Shared Gramhane snapshot is handled by the provider');
    }
    if (perGram == null || !perGram.isFinite || perGram <= 0 || updated == null ||
        updated.toUtc().isAfter(DateTime.now().toUtc().add(const Duration(minutes: 5)))) {
      throw const FormatException('Unavailable or invalid quote');
    }
    return HomeGoldQuote(pricePerGram: perGram, currency: currency, updatedAt: updated, source: source, delayed: delayed);
  }
}

final homeGoldQuoteProvider = FutureProvider<HomeGoldQuote>((ref) async {
  final selection = ref.watch(appSettingsProvider.select((s) => (s.homeSource, s.homeCurrency)));
  if (selection.$1 == HomeGoldSource.gramhane) {
    if (selection.$2 != 'TRY') throw StateError('Currency not supported by source');
    final market = await ref.read(turkishMarketProvider.notifier).refresh();
    final price = market?.quotes['gold_gram']?.price;
    if (market == null || price == null) throw StateError('Source unavailable');
    return HomeGoldQuote(pricePerGram: price, currency: 'TRY', updatedAt: market.updatedAt, source: selection.$1);
  }
  return HomeGoldClient(ref.read(httpClientProvider)).fetch(selection.$1, selection.$2);
});
