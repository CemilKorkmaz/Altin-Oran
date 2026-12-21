import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/formatting.dart';
import '../application/rate_history.dart';

class RateHistoryChart extends ConsumerStatefulWidget {
  const RateHistoryChart({super.key, required this.itemId});
  final String itemId;
  @override
  ConsumerState<RateHistoryChart> createState() => _RateHistoryChartState();
}

class _RateHistoryChartState extends ConsumerState<RateHistoryChart> {
  int _days = 30;
  String _date(DateTime time) {
    // DolarKaç daily bars use Istanbul dates. This is also a reasonable
    // explicit display timezone for CoinGecko's UTC samples.
    final d = time.toUtc().add(const Duration(hours: 3));
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  }
  @override
  Widget build(BuildContext context) {
    final request = (widget.itemId, _days);
    final state = ref.watch(rateHistoryProvider(request));
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: LocalizedText('Fiyat geçmişi', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
        for (final entry in const [(30, '30d'), (90, '90d'), (365, '1y')])
          Padding(padding: const EdgeInsetsDirectional.only(start: 4), child: ChoiceChip(
            label: Text(entry.$2), selected: _days == entry.$1, visualDensity: VisualDensity.compact,
            onSelected: (_) => setState(() => _days = entry.$1),
          )),
      ]),
      const SizedBox(height: 8),
      state.when(
        loading: () => const SizedBox(height: 160, child: Center(child: CircularProgressIndicator())),
        error: (error, _) => SizedBox(height: 120, child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          LocalizedText(error is HistoryUnavailable ? 'Bu varlık için geçmiş veri bulunamadı.' : 'Geçmiş veri alınamadı.', textAlign: TextAlign.center),
          if (error is! HistoryUnavailable) TextButton(onPressed: () => ref.invalidate(rateHistoryProvider(request)), child: LocalizedText('Tekrar dene')),
        ]))),
        data: (history) {
          final points = history.points;
          if (points.length < 2) return const LocalizedText('Bu varlık için geçmiş veri bulunamadı.');
          final low = points.map((p) => p.value).reduce(math.min);
          final high = points.map((p) => p.value).reduce(math.max);
          final padding = high == low ? math.max(high.abs() * .01, 0.01) : (high - low) * .12;
          final firstMs = points.first.time.millisecondsSinceEpoch;
          final spots = [for (final p in points) FlSpot((p.time.millisecondsSinceEpoch - firstMs) / 86400000, p.value)];
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${tr(context, history.source == 'CoinGecko' ? 'Günlük fiyat örnekleri' : 'Günlük kapanış')} · ${history.currency}', style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            SizedBox(height: 150, child: LineChart(LineChartData(
              minY: math.max(0.0, low - padding), maxY: high + padding,
              gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: (high + padding - math.max(0.0, low - padding)) / 3,
                getDrawingHorizontalLine: (_) => FlLine(color: theme.dividerColor.withValues(alpha: .5), strokeWidth: 1)),
              borderData: FlBorderData(show: false),
              titlesData: const FlTitlesData(show: false),
              lineBarsData: [LineChartBarData(spots: spots, isCurved: false, color: theme.colorScheme.primary,
                barWidth: 2.5, dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(show: true, color: theme.colorScheme.primary.withValues(alpha: .08)))],
              lineTouchData: LineTouchData(touchTooltipData: LineTouchTooltipData(
                getTooltipItems: (touched) => touched.map((spot) {
                  final index = spot.spotIndex.clamp(0, points.length - 1);
                  return LineTooltipItem('${_date(points[index].time)}\n${formatMoney(points[index].value)} ${history.currency}',
                    TextStyle(color: theme.colorScheme.onInverseSurface, fontWeight: FontWeight.w600));
                }).toList(),
              )),
            ), duration: const Duration(milliseconds: 200))),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(_date(points.first.time), style: theme.textTheme.labelSmall),
              Text(_date(points.last.time), style: theme.textTheme.labelSmall),
            ]),
            const SizedBox(height: 4),
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 4, children: [
              LocalizedText('Kaynak:', style: theme.textTheme.bodySmall),
              InkWell(onTap: () => launchUrl(history.link, mode: LaunchMode.externalApplication),
                child: Text(history.source, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary, decoration: TextDecoration.underline))),
              Text('· ${tr(context, 'Grafik ve anlık fiyat kaynakları farklı olabilir.')}', style: theme.textTheme.bodySmall),
            ]),
          ]);
        },
      ),
    ]);
  }
}
