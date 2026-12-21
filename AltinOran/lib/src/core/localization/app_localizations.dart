import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppLanguage {
  const AppLanguage(this.tag, this.name, this.locale);
  final String tag;
  final String name;
  final Locale locale;
}

// New languages also require a privacy-policy translation; see
// docs/privacy-policy-maintenance.md and tool/privacy_policy_languages.json.
const appLanguages = <AppLanguage>[
  AppLanguage('tr', 'Türkçe', Locale('tr')),
  AppLanguage('en', 'English', Locale('en')),
  AppLanguage('ar', 'العربية', Locale('ar')),
  AppLanguage('fa', 'فارسی', Locale('fa')),
  AppLanguage('he', 'עברית', Locale('he')),
  AppLanguage('fr', 'Français', Locale('fr')),
  AppLanguage('it', 'Italiano', Locale('it')),
  AppLanguage('de', 'Deutsch', Locale('de')),
  AppLanguage('ru', 'Русский', Locale('ru')),
  AppLanguage('hi', 'हिन्दी', Locale('hi')),
  AppLanguage('zh-Hans', '简体中文', Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans')),
  AppLanguage('zh-Hant', '繁體中文', Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')),
  AppLanguage('ja', '日本語', Locale('ja')),
  AppLanguage('ko', '한국어', Locale('ko')),
  AppLanguage('nl', 'Nederlands', Locale('nl')),
  AppLanguage('da', 'Dansk', Locale('da')),
];

AppLanguage languageForTag(String? tag) => appLanguages.firstWhere(
  (language) => language.tag == tag, orElse: () => appLanguages.firstWhere((l) => l.tag == 'en'));

AppLanguage languageForDevice([List<Locale>? locales]) {
  for (final locale in locales ?? ui.PlatformDispatcher.instance.locales) {
    if (locale.languageCode == 'zh') {
      final traditional = locale.scriptCode == 'Hant' || ['TW', 'HK', 'MO'].contains(locale.countryCode?.toUpperCase());
      return languageForTag(traditional ? 'zh-Hant' : 'zh-Hans');
    }
    for (final language in appLanguages) {
      if (language.locale.languageCode == locale.languageCode) return language;
    }
  }
  return languageForTag('en');
}

class AppLocalizations {
  AppLocalizations(this.locale, this._messages);
  final Locale locale;
  final Map<String, dynamic> _messages;
  String text(String original) => _messages[original] as String? ?? original;
  static AppLocalizations? of(BuildContext context) => Localizations.of<AppLocalizations>(context, AppLocalizations);
  static const delegate = _AppLocalizationsDelegate();
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();
  @override
  bool isSupported(Locale locale) => appLanguages.any((l) => l.locale.languageCode == locale.languageCode);
  @override
  Future<AppLocalizations> load(Locale locale) async {
    final tag = locale.languageCode == 'zh'
      ? (locale.scriptCode == 'Hant' || ['TW', 'HK', 'MO'].contains(locale.countryCode) ? 'zh-Hant' : 'zh-Hans')
      : locale.languageCode;
    if (tag == 'tr') return SynchronousFuture(AppLocalizations(locale, const {}));
    try {
      final text = await rootBundle.loadString('assets/i18n/$tag.json');
      return AppLocalizations(locale, jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      return AppLocalizations(locale, const {});
    }
  }
  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

String tr(BuildContext context, String text) => AppLocalizations.of(context)?.text(text) ?? text;

/// Translates static UI strings while preserving Text styling and semantics.
class LocalizedText extends StatelessWidget {
  const LocalizedText(this.data, {super.key, this.style, this.strutStyle, this.textAlign,
    this.textDirection, this.locale, this.softWrap, this.overflow, this.textScaler,
    this.maxLines, this.semanticsLabel, this.textWidthBasis, this.textHeightBehavior,
    this.selectionColor});
  final String data;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  final Color? selectionColor;
  @override
  Widget build(BuildContext context) => Text(
    tr(context, data), style: style, strutStyle: strutStyle, textAlign: textAlign,
    textDirection: textDirection, locale: locale, softWrap: softWrap, overflow: overflow,
    textScaler: textScaler, maxLines: maxLines, semanticsLabel: semanticsLabel == null ? null : tr(context, semanticsLabel!),
    textWidthBasis: textWidthBasis, textHeightBehavior: textHeightBehavior, selectionColor: selectionColor,
  );
}
