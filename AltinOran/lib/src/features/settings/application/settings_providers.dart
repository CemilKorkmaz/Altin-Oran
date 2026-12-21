import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/localization/app_localizations.dart';
import '../../transactions/domain/investment_transaction.dart';

enum AppThemeMode { light, darkGold }
enum DisplayCurrency { tl, usd, eur }
enum GoldFeed { gramhane, metalPriceApi }
enum HomeGoldSource { gramhane, metalPriceApi, goldpriceDev, dolarKac, turkpidya, crozax, daleelak, nerkhsanj }
enum GoldUnit { gram, ounce }

String defaultHomeCurrency(String language) => switch (language) {
  'tr' => 'TRY', 'fr' || 'de' || 'it' || 'nl' => 'EUR',
  'ja' => 'JPY', 'ko' => 'KRW', 'zh-Hans' => 'CNY', 'he' => 'ILS',
  'hi' => 'INR', 'da' => 'DKK', 'fa' => 'IRT', _ => 'USD',
};
GoldUnit defaultGoldUnit(String language) => ['tr', 'fa'].contains(language) ? GoldUnit.gram : GoldUnit.ounce;
HomeGoldSource defaultHomeSource(String language) => language == 'tr' ? HomeGoldSource.gramhane : language == 'fa' ? HomeGoldSource.nerkhsanj : HomeGoldSource.goldpriceDev;

T _enumValue<T extends Enum>(List<T> values, String? name, T fallback) =>
    values.where((v) => v.name == name).firstOrNull ?? fallback;

/// Main injects preferences before the first frame; null keeps existing widget tests lightweight.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

class AppSettings {
  const AppSettings({required this.themeMode, required this.displayCurrency,
    required this.defaultGramPurity, required this.biometricEnabled,
    required this.alarmBannerEnabled, required this.languageTag,
    required this.onboardingComplete, required this.goldFeed, required this.homeCurrency,
    required this.homeUnit, required this.homeSource});
  final AppThemeMode themeMode;
  final DisplayCurrency displayCurrency;
  final GoldPurity defaultGramPurity;
  final bool biometricEnabled;
  final bool alarmBannerEnabled;
  final String languageTag;
  final bool onboardingComplete;
  final GoldFeed goldFeed;
  final String homeCurrency;
  final GoldUnit homeUnit;
  final HomeGoldSource homeSource;
  Locale get locale => languageForTag(languageTag).locale;

  AppSettings copyWith({AppThemeMode? themeMode, DisplayCurrency? displayCurrency,
      GoldPurity? defaultGramPurity, bool? biometricEnabled, bool? alarmBannerEnabled,
      String? languageTag, bool? onboardingComplete, GoldFeed? goldFeed,
      String? homeCurrency, GoldUnit? homeUnit, HomeGoldSource? homeSource}) => AppSettings(
    themeMode: themeMode ?? this.themeMode, displayCurrency: displayCurrency ?? this.displayCurrency,
    defaultGramPurity: defaultGramPurity ?? this.defaultGramPurity,
    biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    alarmBannerEnabled: alarmBannerEnabled ?? this.alarmBannerEnabled,
    languageTag: languageTag ?? this.languageTag,
    onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    goldFeed: goldFeed ?? this.goldFeed, homeCurrency: homeCurrency ?? this.homeCurrency,
    homeUnit: homeUnit ?? this.homeUnit, homeSource: homeSource ?? this.homeSource,
  );
  static const initial = AppSettings(themeMode: AppThemeMode.light, displayCurrency: DisplayCurrency.tl,
    defaultGramPurity: GoldPurity.carat24, biometricEnabled: false, alarmBannerEnabled: true,
    languageTag: 'tr', onboardingComplete: true, goldFeed: GoldFeed.gramhane,
    homeCurrency: 'TRY', homeUnit: GoldUnit.gram, homeSource: HomeGoldSource.gramhane);
}

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier(this._prefs) : super(_initial(_prefs));
  static AppSettings _initial(SharedPreferences? prefs) {
    final language = prefs?.getString('app.language') ?? (prefs == null ? 'tr' : languageForDevice().tag);
    return AppSettings.initial.copyWith(
    languageTag: language,
    displayCurrency: _enumValue(DisplayCurrency.values, prefs?.getString('app.displayCurrency'), language == 'tr' ? DisplayCurrency.tl : ['fr','de','it','nl'].contains(language) ? DisplayCurrency.eur : DisplayCurrency.usd),
    themeMode: prefs?.getString('app.theme') == 'darkGold' ? AppThemeMode.darkGold : AppThemeMode.light,
    onboardingComplete: prefs == null ? true : (prefs.getBool('app.onboardingComplete') ?? false),
    alarmBannerEnabled: prefs?.getBool('app.alarmBannerEnabled') ?? true,
    goldFeed: prefs?.getString('app.goldFeed') == 'metalPriceApi' ? GoldFeed.metalPriceApi : GoldFeed.gramhane,
    homeCurrency: prefs?.getString('home.currency') ?? defaultHomeCurrency(language),
    homeUnit: _enumValue(GoldUnit.values, prefs?.getString('home.unit'), defaultGoldUnit(language)),
    homeSource: _enumValue(HomeGoldSource.values, prefs?.getString('home.source'),
      prefs?.getString('app.goldFeed') == 'metalPriceApi' ? HomeGoldSource.metalPriceApi : defaultHomeSource(language)),
    );
  }
  final SharedPreferences? _prefs;
  void setThemeMode(AppThemeMode mode) { state = state.copyWith(themeMode: mode); _prefs?.setString('app.theme', mode.name); }
  void setLanguage(String tag) {
    final language = languageForTag(tag).tag;
    state = state.copyWith(languageTag: language,
      homeCurrency: !state.onboardingComplete ? defaultHomeCurrency(language) : null,
      homeUnit: !state.onboardingComplete ? defaultGoldUnit(language) : null,
      homeSource: !state.onboardingComplete ? defaultHomeSource(language) : null);
    _prefs?.setString('app.language', language);
    if (!state.onboardingComplete) {
      setDisplayCurrency(language == 'tr' ? DisplayCurrency.tl : ['fr','de','it','nl'].contains(language) ? DisplayCurrency.eur : DisplayCurrency.usd);
      _saveHome();
    }
  }
  void _saveHome() { _prefs?.setString('home.currency', state.homeCurrency); _prefs?.setString('home.unit', state.homeUnit.name); _prefs?.setString('home.source', state.homeSource.name); }
  void setHomeCurrency(String currency) {
    final source = state.homeSource;
    final fixed = switch (source) { HomeGoldSource.gramhane || HomeGoldSource.dolarKac || HomeGoldSource.turkpidya => 'TRY', HomeGoldSource.crozax => state.homeCurrency == 'PKR' ? 'PKR' : 'USD', HomeGoldSource.daleelak => 'EGP', HomeGoldSource.nerkhsanj => 'IRT', _ => null };
    state = state.copyWith(homeCurrency: currency,
      homeSource: currency == 'EGP' ? HomeGoldSource.daleelak : currency == 'IRT' ? HomeGoldSource.nerkhsanj : currency == 'PKR' ? HomeGoldSource.crozax : source == HomeGoldSource.crozax && currency == 'USD' ? source : fixed != null && fixed != currency ? HomeGoldSource.goldpriceDev : source);
    _saveHome();
  }
  void setHomeUnit(GoldUnit unit) { state = state.copyWith(homeUnit: unit); _saveHome(); }
  void setHomeSource(HomeGoldSource source) {
    final native = switch (source) { HomeGoldSource.gramhane || HomeGoldSource.dolarKac || HomeGoldSource.turkpidya => 'TRY', HomeGoldSource.crozax => state.homeCurrency == 'PKR' ? 'PKR' : 'USD', HomeGoldSource.daleelak => 'EGP', HomeGoldSource.nerkhsanj => 'IRT', _ => null };
    state = state.copyWith(homeSource: source, homeCurrency: native ?? (source == HomeGoldSource.goldpriceDev && ['EGP', 'IRT', 'PKR'].contains(state.homeCurrency) ? 'USD' : state.homeCurrency));
    _saveHome();
  }
  void completeOnboarding() {
    state = state.copyWith(onboardingComplete: true);
    _prefs?.setString('app.language', state.languageTag);
    _prefs?.setString('app.displayCurrency', state.displayCurrency.name);
    _saveHome();
    _prefs?.setBool('app.onboardingComplete', true);
  }
  void setGoldFeed(GoldFeed feed) { state = state.copyWith(goldFeed: feed); _prefs?.setString('app.goldFeed', feed.name); }
  void setDisplayCurrency(DisplayCurrency currency) { state = state.copyWith(displayCurrency: currency); _prefs?.setString('app.displayCurrency', currency.name); }
  void setDefaultGramPurity(GoldPurity purity) { state = state.copyWith(defaultGramPurity: purity); }
  void setBiometricEnabled(bool enabled) { state = state.copyWith(biometricEnabled: enabled); }
  void setAlarmBannerEnabled(bool enabled) { state = state.copyWith(alarmBannerEnabled: enabled); _prefs?.setBool('app.alarmBannerEnabled', enabled); }
}
final appSettingsProvider = StateNotifierProvider<AppSettingsNotifier, AppSettings>((ref) => AppSettingsNotifier(ref.watch(sharedPreferencesProvider)));
