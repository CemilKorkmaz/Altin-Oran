"""Fetch real market snapshots for the screenshot renderer; no personal data."""
import datetime
import json
import os
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import Request, urlopen

out = Path(os.environ['SCREENSHOT_FIXTURES_DIR'])
out.mkdir(parents=True, exist_ok=True)
today = datetime.datetime.now(datetime.timezone(datetime.timedelta(hours=3))).date()
if os.environ.get('SCREENSHOT_HISTORY_END'):
    today = min(today, datetime.date.fromisoformat(os.environ['SCREENSHOT_HISTORY_END']))
query = urlencode({'id': 'USD', 'from': (today - datetime.timedelta(days=30)).isoformat(),
                   'to': today.isoformat(), 'format': 'json'})
urls = {
    'gramhane.json': 'https://api.gramhane.com/v1/prices.json',
    'usd_history.json': 'https://dolarkac.com/api/history-csv?' + query,
    'usd_try.json': 'https://api.frankfurter.app/latest?' + urlencode({'from':'USD', 'to':'TRY'}),
    'eur_try.json': 'https://api.frankfurter.app/latest?' + urlencode({'from':'EUR', 'to':'TRY'}),
}
for filename, url in urls.items():
    with urlopen(Request(url, headers={'User-Agent': 'AltinOran-screenshot/1.0', 'Accept':'application/json'}), timeout=25) as response:
        body = response.read()
    data = json.loads(body)
    if filename == 'gramhane.json' and (data.get('meta', {}).get('status') != 'success' or not data.get('kurlar', {}).get('ALTIN')):
        raise ValueError('Gramhane returned an unusable market snapshot')
    if filename == 'usd_history.json' and (data.get('id') != 'USD' or len(data.get('points', [])) < 2):
        raise ValueError('DolarKaç returned no USD history')
    if filename.endswith('_try.json') and not isinstance(data.get('rates', {}).get('TRY'), (int, float)):
        raise ValueError(f'Frankfurter returned no TRY quote for {filename}')
    (out / filename).write_bytes(body)
    print(f'{filename}: market data retrieved')
