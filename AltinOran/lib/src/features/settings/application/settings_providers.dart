import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/localization/app_localizations.dart';
import '../../transactions/domain/investment_transaction.dart';

enum AppThemeMode { light, darkGold }
enum DisplayCurrency { tl, usd, eur }
enum GoldFeed { gramhane, metalPriceApi }

/// Main injects preferences before the first frame; null keeps existing widget tests lightweight.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

class AppSettings {
  const AppSettings({required this.themeMode, required this.displayCurrency,
    required this.defaultGramPurity, required this.biometricEnabled,
    required this.alarmBannerEnabled, required this.languageTag,
    required this.onboardingComplete, required this.goldFeed});
  final AppThemeMode themeMode;
  final DisplayCurrency displayCurrency;
  final GoldPurity defaultGramPurity;
  final bool biometricEnabled;
  final bool alarmBannerEnabled;
  final String languageTag;
  final bool onboardingComplete;
  final GoldFeed goldFeed;
  Locale get locale => languageForTag(languageTag).locale;

  AppSettings copyWith({AppThemeMode? themeMode, DisplayCurrency? displayCurrency,
      GoldPurity? defaultGramPurity, bool? biometricEnabled, bool? alarmBannerEnabled,
      String? languageTag, bool? onboardingComplete, GoldFeed? goldFeed}) => AppSettings(
    themeMode: themeMode ?? this.themeMode, displayCurrency: displayCurrency ?? this.displayCurrency,
    defaultGramPurity: defaultGramPurity ?? this.defaultGramPurity,
    biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    alarmBannerEnabled: alarmBannerEnabled ?? this.alarmBannerEnabled,
    languageTag: languageTag ?? this.languageTag,
    onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    goldFeed: goldFeed ?? this.goldFeed,
  );
  static const initial = AppSettings(themeMode: AppThemeMode.light, displayCurrency: DisplayCurrency.tl,
    defaultGramPurity: GoldPurity.carat24, biometricEnabled: false, alarmBannerEnabled: true,
    languageTag: 'tr', onboardingComplete: true, goldFeed: GoldFeed.gramhane);
}

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier(this._prefs) : super(AppSettings.initial.copyWith(
    languageTag: _prefs?.getString('app.language') ?? (_prefs == null ? 'tr' : languageForDevice().tag),
    themeMode: _prefs?.getString('app.theme') == 'darkGold' ? AppThemeMode.darkGold : AppThemeMode.light,
    onboardingComplete: _prefs == null ? true : (_prefs.getBool('app.onboardingComplete') ?? false),
    alarmBannerEnabled: _prefs?.getBool('app.alarmBannerEnabled') ?? true,
    goldFeed: _prefs?.getString('app.goldFeed') == 'metalPriceApi' ? GoldFeed.metalPriceApi : GoldFeed.gramhane,
  ));
  final SharedPreferences? _prefs;
  void setThemeMode(AppThemeMode mode) { state = state.copyWith(themeMode: mode); _prefs?.setString('app.theme', mode.name); }
  void setLanguage(String tag) { state = state.copyWith(languageTag: languageForTag(tag).tag); _prefs?.setString('app.language', state.languageTag); }
  void completeOnboarding() { state = state.copyWith(onboardingComplete: true); _prefs?.setBool('app.onboardingComplete', true); }
  void setGoldFeed(GoldFeed feed) { state = state.copyWith(goldFeed: feed); _prefs?.setString('app.goldFeed', feed.name); }
  void setDisplayCurrency(DisplayCurrency currency) { state = state.copyWith(displayCurrency: currency); }
  void setDefaultGramPurity(GoldPurity purity) { state = state.copyWith(defaultGramPurity: purity); }
  void setBiometricEnabled(bool enabled) { state = state.copyWith(biometricEnabled: enabled); }
  void setAlarmBannerEnabled(bool enabled) { state = state.copyWith(alarmBannerEnabled: enabled); _prefs?.setBool('app.alarmBannerEnabled', enabled); }
}
final appSettingsProvider = StateNotifierProvider<AppSettingsNotifier, AppSettings>((ref) => AppSettingsNotifier(ref.watch(sharedPreferencesProvider)));
