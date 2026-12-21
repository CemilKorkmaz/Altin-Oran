import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:birikim_portfoy/src/core/widgets/live_status_indicator.dart';

void main() {
  testWidgets('live dot pulses, delayed/loading/error remain correctly labelled', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: LiveStatusIndicator(status: PriceConnectionStatus.live))));
    expect(find.text('Canlı'), findsOneWidget);
    final fade = find.descendant(of: find.byType(LiveStatusIndicator), matching: find.byType(FadeTransition));
    expect(fade, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    final before = tester.widget<FadeTransition>(fade).opacity.value;
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widget<FadeTransition>(fade).opacity.value, greaterThan(before));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: LiveStatusIndicator(status: PriceConnectionStatus.delayed))));
    expect(find.text('Gecikmeli'), findsOneWidget);
    expect(find.descendant(of: find.byType(LiveStatusIndicator), matching: find.byType(FadeTransition)), findsNothing);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: LiveStatusIndicator(status: PriceConnectionStatus.unavailable))));
    expect(find.text('Veri yok'), findsOneWidget);
    expect(find.text('Canlı'), findsNothing);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: LiveStatusIndicator(status: PriceConnectionStatus.loading))));
    expect(find.text('Güncelleniyor...'), findsOneWidget);
  });
  testWidgets('respects reduced motion', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MediaQuery(data: MediaQueryData(disableAnimations: true),
      child: Scaffold(body: LiveStatusIndicator(status: PriceConnectionStatus.live)))));
    await tester.pump(const Duration(milliseconds: 100));
    final fade = tester.widget<FadeTransition>(find.descendant(of: find.byType(LiveStatusIndicator), matching: find.byType(FadeTransition)));
    final before = fade.opacity.value;
    await tester.pump(const Duration(milliseconds: 500));
    expect(fade.opacity.value, before);
  });
}
