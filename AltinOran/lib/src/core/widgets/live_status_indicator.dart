import 'package:flutter/material.dart';
import '../localization/app_localizations.dart';

enum PriceConnectionStatus { live, delayed, loading, unavailable }

/// Never labels stale, loading or absent quotes as live.
class LiveStatusIndicator extends StatelessWidget {
  const LiveStatusIndicator({super.key, required this.status});
  final PriceConnectionStatus status;
  @override
  Widget build(BuildContext context) {
    final live = status == PriceConnectionStatus.live;
    final color = live ? const Color(0xFF218A60) : Theme.of(context).colorScheme.outline;
    final text = switch (status) {
      PriceConnectionStatus.live => 'Canlı',
      PriceConnectionStatus.delayed => 'Gecikmeli',
      PriceConnectionStatus.loading => 'Güncelleniyor...',
      PriceConnectionStatus.unavailable => 'Veri yok',
    };
    return Semantics(label: tr(context, text), child: ExcludeSemantics(child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(30)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (live) _PulsingDot(color: color) else Container(width: 7, height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        LocalizedText(text, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700)),
      ]),
    )));
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot({required this.color});
  final Color color;
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 850));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = !MediaQuery.disableAnimationsOf(context) && TickerMode.of(context);
    if (animate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!animate) {
      _controller.stop();
      _controller.value = 1;
    }
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween<double>(begin: .25, end: 1).animate(_controller),
    child: Container(width: 7, height: 7, decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle)),
  );
}
