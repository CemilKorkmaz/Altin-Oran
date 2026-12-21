import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:birikim_portfoy/src/app.dart';
import 'package:birikim_portfoy/src/features/onboarding/presentation/onboarding_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:birikim_portfoy/src/core/localization/app_localizations.dart';
import 'package:birikim_portfoy/src/features/settings/application/settings_providers.dart';

void main() {
  test('device language, Chinese variants and unsupported fallback', () {
    expect(languageForDevice([const Locale('ja', 'JP')]).tag, 'ja');
    expect(languageForDevice([const Locale('zh', 'TW')]).tag, 'zh-Hant');
    expect(languageForDevice([const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans')]).tag, 'zh-Hans');
    expect(languageForDevice([const Locale('xx')]).tag, 'en');
    expect(languageForDevice([const Locale('xx'), const Locale('ar')]).tag, 'ar');
  });
  test('onboarding settings are persisted', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = AppSettingsNotifier(prefs);
    expect(settings.state.onboardingComplete, false);
    settings.setLanguage('fa');
    settings.setThemeMode(AppThemeMode.darkGold);
    settings.setGoldFeed(GoldFeed.metalPriceApi);
    settings.completeOnboarding();
    final restored = AppSettingsNotifier(prefs);
    expect(restored.state.languageTag, 'fa');
    expect(restored.state.themeMode, AppThemeMode.darkGold);
    expect(restored.state.goldFeed, GoldFeed.metalPriceApi);
    expect(restored.state.onboardingComplete, true);
    settings.dispose();
    restored.dispose();
  });
  testWidgets('first launch offers device language and switches RTL', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)], child: const BirikimPortfoyApp()));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingPage), findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(find.byType(OnboardingPage)));
    container.read(appSettingsProvider.notifier).setLanguage('ar');
    await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(find.byType(OnboardingPage))), TextDirection.rtl);
    expect(container.read(appSettingsProvider).languageTag, 'ar');
    expect(tester.takeException(), isNull);
  });
  testWidgets('notification permission is requested automatically once on page three', (tester) async {
    SharedPreferences.setMockInitialValues({'app.language':'tr'});
    final prefs = await SharedPreferences.getInstance();
    var requests = 0;
    await tester.pumpWidget(ProviderScope(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      notificationPermissionRequestProvider.overrideWithValue(() async { requests++; return false; }),
    ], child: const BirikimPortfoyApp()));
    await tester.pumpAndSettle();
    expect(requests, 0);
    await tester.tap(find.text('Devam et'));
    await tester.pumpAndSettle();
    expect(requests, 0);
    await tester.tap(find.text('Devam et'));
    await tester.pumpAndSettle();
    expect(requests, 1);
    expect(find.text('Bildirim izni verilmedi; cihaz ayarlarından değiştirebilirsiniz.'), findsOneWidget);
    await tester.tap(find.text('Geri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Devam et'));
    await tester.pumpAndSettle();
    expect(requests, 1);
  });
}
