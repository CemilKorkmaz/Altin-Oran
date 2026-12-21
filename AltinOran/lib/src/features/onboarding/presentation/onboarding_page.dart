import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../alerts/application/notification_service.dart';
import '../../settings/application/settings_providers.dart';

final notificationPermissionRequestProvider = Provider<Future<bool> Function()>((ref) => NotificationService.requestPermission);

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});
  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _page = 0;
  bool _requested = false;
  bool? _granted;

  void _next() {
    if (_page == 2) {
      ref.read(appSettingsProvider.notifier).completeOnboarding();
      return;
    }
    setState(() => _page++);
    if (_page == 2 && !_requested) {
      _requested = true;
      // The OS permission sheet is displayed only after the notification page
      // has been laid out; returning to this page never asks a second time.
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final prefs = ref.read(sharedPreferencesProvider);
        if (prefs?.getBool('app.notificationPromptAttempted') == true) return;
        await prefs?.setBool('app.notificationPromptAttempted', true);
        final granted = await ref.read(notificationPermissionRequestProvider)();
        if (mounted) setState(() => _granted = granted);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    return Scaffold(body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: ListView(padding: const EdgeInsets.all(24), children: [
        Center(child: ClipRRect(borderRadius: BorderRadius.circular(24),
          child: Image.asset('assets/icons/app_icon.png', width: 84, height: 84))),
        const SizedBox(height: 24),
        Text(tr(context, 'Altın Oran’a hoş geldiniz'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 20),
        Text('${_page + 1} / 3', textAlign: TextAlign.center),
        const SizedBox(height: 24),
        if (_page == 0) ...[
          Text(tr(context, 'Dil'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(value: settings.languageTag, isExpanded: true,
            items: [for (final language in appLanguages) DropdownMenuItem(value: language.tag, child: Text(language.name))],
            onChanged: (tag) { if (tag != null) notifier.setLanguage(tag); }),
          const SizedBox(height: 16),
          Text(tr(context, 'Başlamadan önce tercihlerinizi seçin. Bunları daha sonra ayarlardan değiştirebilirsiniz.')),
        ] else if (_page == 1) ...[
          Text(tr(context, 'Tema'), style: Theme.of(context).textTheme.titleMedium),
          RadioListTile<AppThemeMode>(title: Text(tr(context, 'Açık')), value: AppThemeMode.light, groupValue: settings.themeMode,
            onChanged: (mode) { if (mode != null) notifier.setThemeMode(mode); }),
          RadioListTile<AppThemeMode>(title: Text(tr(context, 'Koyu görünüm')), value: AppThemeMode.darkGold, groupValue: settings.themeMode,
            onChanged: (mode) { if (mode != null) notifier.setThemeMode(mode); }),
        ] else ...[
          Text(tr(context, 'Bildirimler'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(tr(context, 'Fiyat alarmları için bildirim izni verebilirsiniz. İzin istemek tamamen isteğe bağlıdır.')),
          if (_granted != null) ...[const SizedBox(height: 12),
            Text(tr(context, _granted! ? 'Bildirim izni verildi' : 'Bildirim izni verilmedi; cihaz ayarlarından değiştirebilirsiniz.'))],
        ],
        const SizedBox(height: 32),
        FilledButton(onPressed: _next, child: Text(tr(context, 'Devam et'))),
        if (_page > 0) TextButton(onPressed: () => setState(() => _page--), child: Text(MaterialLocalizations.of(context).backButtonTooltip)),
      ]),
    ))));
  }
}
