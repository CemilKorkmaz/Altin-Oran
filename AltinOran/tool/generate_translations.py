"""Generate offline UI dictionaries from the app's Turkish source strings.

Run on GitHub Actions, where the public translation endpoint is reachable.
Translations are machine-generated and should be reviewed by native speakers.
"""
import concurrent.futures
import json
import re
import time
import urllib.parse
import urllib.request
from pathlib import Path

root = Path(__file__).resolve().parents[1]
strings = set()
for path in (root / 'lib/src').rglob('*.dart'):
    if not any(part in str(path) for part in ('/presentation/', '/core/widgets/', 'supported_asset.dart')):
        continue
    for line in path.read_text().splitlines():
        if line.strip().startswith(('import ', '//', '///')):
            continue
        for match in re.finditer(r'''(?<![\w$])('(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*")''', line):
            text = match.group()[1:-1]
            if not 2 <= len(text) <= 250 or '$' in text or '\\' in text:
                continue
            if not re.search(r'[A-Za-zçğıöşüÇĞİÖŞÜ]', text):
                continue
            if not (' ' in text or re.search(r'[A-ZÇĞİÖŞÜ]', text)):
                continue
            if re.search(r'[^\w\s.,:/()!?%&+\-–…çğıöşüÇĞİÖŞÜ’]', text):
                continue
            strings.add(text)

languages = {'en':'en', 'ar':'ar', 'fa':'fa', 'he':'iw', 'fr':'fr', 'it':'it',
             'de':'de', 'ru':'ru', 'hi':'hi', 'zh-Hans':'zh-CN', 'zh-Hant':'zh-TW',
             'ja':'ja', 'ko':'ko', 'nl':'nl', 'da':'da'}

def translate_one_language(item):
    tag, target = item
    result = {}
    rows = sorted(strings)
    def request(text):
        query = urllib.parse.urlencode({'client':'gtx', 'sl':'tr', 'tl':target, 'dt':'t', 'q':text})
        url = 'https://translate.googleapis.com/translate_a/single?' + query
        for attempt in range(4):
            try:
                with urllib.request.urlopen(url, timeout=40) as response:
                    data = json.load(response)
                return ''.join(part[0] for part in data[0] if part[0] is not None)
            except Exception:
                if attempt == 3:
                    raise
                time.sleep(2 ** attempt)
    for start in range(0, len(rows), 12):
        chunk = rows[start:start+12]
        translated = request('\n'.join(chunk)).split('\n')
        if len(translated) != len(chunk):
            translated = [request(row) for row in chunk]
        result.update(zip(chunk, translated))
    path = root / 'assets/i18n' / f'{tag}.json'
    path.write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n')
    print(f'{tag}: {len(result)} translations', flush=True)

with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
    list(pool.map(translate_one_language, languages.items()))
