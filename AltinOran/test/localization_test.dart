import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
