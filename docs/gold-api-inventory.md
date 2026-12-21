# Gold source inventory

The public-apis/public-apis README is a catalogue, not an API, and entries can change. Reviewed for the home quote card:

| Source | Integration | Scope and constraints |
|---|---|---|
| goldprice.dev | Yes | Keyless spot; 15-minute delay, 10/min and 100/hour per IP; visible clickable credit required. Prices in the supported quote currencies. |
| DolarKaç | Yes | TRY gram gold, indicative bid/ask; linked credit required. |
| Turkpidya | Yes | BigPara TRY gram 24K snapshot; keyless cache up to 20 minutes; linked credit with attribution parameters required. |
| CROZAX | Yes | USD per troy oz or PKR per 10 grams; reference rate, not a sarafa dealer quote; visible linked credit and at least one-minute cache. |
| Daleelak | Yes | Egyptian EGP/g 24K best consumer buy quote; linked credit required, not a global spot quote. |
| Nerkhsanj | Yes | Iranian toman (IRT, not rial) per gram 24K; Jalali date and Tehran time; credit and one-minute minimum cache. |
| Gramhane | Existing | Turkish market TRY/g; shared snapshot. |
| MetalPriceAPI | Existing | Account key and plan limits apply. |
| Zahab Today | Not integrated | The published API terms permit non-commercial use only. Commercial use requires separate permission; its spread figures are calculated estimates. |
| Metal Sentinel / TodayTally / RealMarket / VeriApi | Not integrated | Require registration and credentials or a paid/limited plan; no credentials were supplied. |
| KmalServico | Not integrated | Documentation could not be fetched/verified. |

No automatic fallback pretends to be the chosen source: invalid, unsupported, rate-limited, or offline sources produce no quote. Provider timestamps and stale/delay flags are retained. Per-gram values derived from an ounce use 31.1034768 g/troy oz. Non-24K figures are marked as estimates. Selecting a regional source switches the home currency to that source's native currency. The home price and portfolio valuation are separate and can legitimately differ.
