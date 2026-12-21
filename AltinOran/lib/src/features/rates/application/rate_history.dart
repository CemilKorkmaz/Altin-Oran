import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../prices/application/gold_price_providers.dart';

class HistoryPoint {
  const HistoryPoint(this.time, this.value);
  final DateTime time;
  final double value;
}

class RateHistory {
  const RateHistory({required this.points, required this.currency, required this.source, required this.link});
  final List<HistoryPoint> points;
  final String currency;
  final String source;
  final Uri link;
}

/// Exact instrument mappings only: no synthetic dealer, karat or metal prices.
const _marketIds = <String, (String, String)>{
  'fx_usd_try': ('USD', 'TRY'), 'fx_eur_try': ('EUR', 'TRY'),
  'gold_gram': ('GRAM', 'TRY'), 'gold_ceyrek': ('CEYREK', 'TRY'),
  'gold_yarim': ('YARIM', 'TRY'), 'gold_tam': ('TAM', 'TRY'),
  'gold_cumhuriyet': ('CUMHURIYET', 'TRY'), 'gold_bilezik22': ('AYAR22', 'TRY'),
  'gold_gram_14': ('AYAR14', 'TRY'), 'gold_ons': ('ONS', 'USD'),
  'silver_gram': ('GUMUS', 'TRY'), 'silver_ons': ('XAGUSD', 'USD'),
  'platinum_gram': ('PLATIN', 'TRY'), 'metal_palladium_gram': ('PALADYUM', 'TRY'),
  'crypto_btc': ('BTC', 'TRY'), 'crypto_eth': ('ETH', 'TRY'),
  'crypto_bnb': ('BNB', 'TRY'), 'crypto_xrp': ('XRP', 'TRY'),
  'crypto_ada': ('ADA', 'TRY'), 'crypto_sol': ('SOL', 'TRY'),
  'crypto_doge': ('DOGE', 'TRY'), 'crypto_dot': ('DOT', 'TRY'),
  'crypto_avax': ('AVAX', 'TRY'), 'crypto_ltc': ('LTC', 'TRY'),
  'crypto_link': ('LINK', 'TRY'), 'crypto_uni': ('UNI', 'TRY'),
  'crypto_atom': ('ATOM', 'TRY'), 'crypto_xlm': ('XLM', 'TRY'),
  'crypto_bch': ('BCH', 'TRY'), 'crypto_etc': ('ETC', 'TRY'),
  'crypto_trx': ('TRX', 'TRY'), 'crypto_fil': ('FIL', 'TRY'),
};
const _coinGeckoIds = <String, String>{
  'crypto_btc': 'bitcoin', 'crypto_eth': 'ethereum', 'crypto_bnb': 'binancecoin',
  'crypto_xrp': 'ripple', 'crypto_ada': 'cardano', 'crypto_sol': 'solana',
  'crypto_doge': 'dogecoin', 'crypto_dot': 'polkadot', 'crypto_avax': 'avalanche-2',
  'crypto_matic': 'matic-network', 'crypto_ltc': 'litecoin', 'crypto_link': 'chainlink',
  'crypto_uni': 'uniswap', 'crypto_atom': 'cosmos', 'crypto_xlm': 'stellar',
  'crypto_bch': 'bitcoin-cash', 'crypto_etc': 'ethereum-classic',
  'crypto_xmr': 'monero', 'crypto_trx': 'tron', 'crypto_fil': 'filecoin',
};

class HistoryUnavailable implements Exception { const HistoryUnavailable(); }
class HistoryRequestFailed implements Exception { const HistoryRequestFailed(); }

class RateHistoryClient {
  RateHistoryClient(this.client, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;
  final http.Client client;
  final DateTime Function() _clock;

  Future<RateHistory> fetch(String itemId, int days) async {
    if (![30, 90, 365].contains(days)) throw const HistoryUnavailable();
    final mapped = _marketIds[itemId];
    var failed = false;
    if (mapped != null) {
      final end = _clock().toUtc().add(const Duration(hours: 3));
      final start = end.subtract(Duration(days: days));
      String day(DateTime dt) => '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
      final uri = Uri.https('dolarkac.com', '/api/history-csv', {'id': mapped.$1, 'from': day(start), 'to': day(end), 'format': 'json'});
      try {
        final res = await client.get(uri, headers: {'Accept': 'application/json'}).timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          final points = parseDolarKac(data, mapped.$1);
          if (points.length >= 2) return RateHistory(points: points, currency: mapped.$2, source: 'DolarKaç', link: Uri.https('dolarkac.com', '/'));
        } else {
          failed = res.statusCode != 404 && res.statusCode != 400;
        }
      } catch (_) { failed = true; }
    }
    final gecko = _coinGeckoIds[itemId];
    if (gecko != null) {
      final uri = Uri.https('api.coingecko.com', '/api/v3/coins/$gecko/market_chart', {'vs_currency': 'try', 'days': '$days', 'interval': 'daily'});
      try {
        final res = await client.get(uri, headers: {'Accept': 'application/json'}).timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          final points = parseCoinGecko(jsonDecode(utf8.decode(res.bodyBytes)));
          if (points.length >= 2) return RateHistory(points: points, currency: 'TRY', source: 'CoinGecko', link: Uri.https('www.coingecko.com', '/'));
        } else { failed = true; }
      } catch (_) { failed = true; }
    }
    if (failed) throw const HistoryRequestFailed();
    throw const HistoryUnavailable();
  }

  static List<HistoryPoint> parseDolarKac(dynamic data, String expectedId) {
    if (data is! Map || data['id'] != expectedId || data['points'] is! List) return [];
    return _points(data['points'] as List, timeIndex: 0, priceIndex: 4, milliseconds: false);
  }
  static List<HistoryPoint> parseCoinGecko(dynamic data) {
    if (data is! Map || data['prices'] is! List) return [];
    return _points(data['prices'] as List, timeIndex: 0, priceIndex: 1, milliseconds: true);
  }
  static List<HistoryPoint> _points(List<dynamic> rows, {required int timeIndex, required int priceIndex, required bool milliseconds}) {
    final byTime = <int, HistoryPoint>{};
    for (final row in rows) {
      if (row is! List || row.length <= priceIndex) continue;
      final stamp = row[timeIndex];
      final value = row[priceIndex];
      if (stamp is! num || value is! num || !stamp.isFinite || !value.isFinite || value <= 0) continue;
      final ms = milliseconds ? stamp.toInt() : stamp.toInt() * 1000;
      if (ms < 0 || ms > DateTime.now().toUtc().add(const Duration(days: 2)).millisecondsSinceEpoch) continue;
      byTime[ms] = HistoryPoint(DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true), value.toDouble());
    }
    final result = byTime.values.toList()..sort((a, b) => a.time.compareTo(b.time));
    return List.unmodifiable(result);
  }
}

final rateHistoryProvider = FutureProvider.autoDispose.family<RateHistory, (String, int)>((ref, request) {
  return RateHistoryClient(ref.read(httpClientProvider)).fetch(request.$1, request.$2);
});
