import json, urllib.request, urllib.parse, re
from datetime import datetime, timedelta, timezone
from pathlib import Path
key = re.search(r"defaultValue:\s*'([^']+)'", Path('lib/src/features/prices/application/api_config.dart').read_text()).group(1)
today = datetime.now(timezone.utc).date()
history_from = (today - timedelta(days=30)).isoformat()
history_to = today.isoformat()
tests = {
    'DolarKac gram gecmisi': ('https://dolarkac.com/api/history-csv?' + urllib.parse.urlencode({'id':'GRAM','from':history_from,'to':history_to,'format':'json'}), lambda d: d.get('id') == 'GRAM' and len(d.get('points', [])) >= 2),
    'Gramhane gram altın': ('https://api.gramhane.com/v1/prices.json', lambda d: d.get('meta', {}).get('status') == 'success' and float(d.get('kurlar', {}).get('ALTIN', {}).get('satis', 0)) > 0 and bool(d.get('meta', {}).get('tarih'))),
    'goldprice.dev XAU/JPY': ('https://api.goldprice.dev/v1/prices?symbol=XAU-JPY-SPOT', lambda d: any(x.get('quote_currency') == 'JPY' and float(x.get('price', 0)) > 0 for x in d.get('symbols', []))),
    'DolarKac gram': ('https://dolarkac.com/api/v1/prices/GRAM', lambda d: d.get('id') == 'GRAM' and float(d.get('ask') or 0) > 0),
    'Turkpidya gram': ('https://turkpidya.com/wp-json/turkpidya-data/v1/gold?category=gram&app=altinoran', lambda d: d.get('currency') == 'TRY' and any(x.get('type') == 'gram_24k' and float(x.get('sell') or 0) > 0 for x in d.get('prices', []))),
    'CROZAX spot': ('https://crozax.com/api/v1/rates', lambda d: float(d.get('gold', {}).get('usd_per_oz') or 0) > 0),
    'Daleelak 24K': ('https://getdaleelak.com/api/v1/feed.json?asset=gold-24k', lambda d: any(x.get('id') == 'GOLD24K-EGP' for x in d.get('assets', []))),
    'Nerkhsanj 24K': ('https://nerkh.jahankhahan.shop/data/live.json', lambda d: float(d.get('rates', {}).get('gold24') or 0) > 0),
    'Frankfurter USD/TRY': ('https://api.frankfurter.app/latest?from=USD&to=TRY', lambda d: isinstance(d.get('rates', {}).get('TRY'), (int, float))),
    'Binance BTC/USDT': ('https://api.binance.com/api/v3/ticker/price?symbol=BTCUSDT', lambda d: float(d.get('price', 0)) > 0),
    'Binance US BTC/USDT': ('https://api.binance.us/api/v3/ticker/price?symbol=BTCUSDT', lambda d: float(d.get('price', 0)) > 0),
    'CoinGecko BTC': ('https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd', lambda d: float(d.get('bitcoin', {}).get('usd', 0)) > 0),
    'Kapalıçarşı': ('https://kapali-carsi-altin-api.vercel.app/api/prices', lambda d: isinstance(d, dict) and bool(d)),
    'Canlidoviz': ('https://api.canlidoviz.com/web/items?marketId=1&type=1', lambda d: isinstance(d, (dict, list))),
    'MetalPriceAPI': ('https://api.metalpriceapi.com/v1/latest?' + urllib.parse.urlencode({'api_key':key,'base':'USD','currencies':'XAU,XAG,XPT,XPD'}), lambda d: d.get('success') is True and isinstance(d.get('rates'), dict)),
}
for name,(url, valid) in tests.items():
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent':'AltinOran-API-check/1.0'}),timeout=12) as res:
            data=json.load(res)
            print(f'::notice::{name}: ' + ('OK' if valid(data) else 'geçersiz/başarısız yanıt'))
    except Exception as exc:
        print(f'::notice::{name}: erişilemedi ({type(exc).__name__}{" " + str(exc.code) if hasattr(exc,"code") else ""})')
