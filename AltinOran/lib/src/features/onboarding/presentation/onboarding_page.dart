import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../alerts/application/notification_service.dart';
import '../../settings/application/settings_providers.dart';

class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    return Scaffold(body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: ListView(padding: const EdgeInsets.all(24), children: [
        Center(child: ClipRRect(borderRadius: BorderRadius.circular(24),
          child: Image.asset('assets/icons/app_icon.png', width: 84, height: 84))),
        const SizedBox(height: 24),
        Text(tr(context, 'Altın Oran’a hoş geldiniz'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        Text(tr(context, 'Başlamadan önce tercihlerinizi seçin. Bunları daha sonra ayarlardan değiştirebilirsiniz.'), textAlign: TextAlign.center),
        const SizedBox(height: 28),
        Text(tr(context, 'Dil'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(value: settings.languageTag, isExpanded: true,
          items: [for (final language in appLanguages) DropdownMenuItem(value: language.tag, child: Text(language.name))],
          onChanged: (tag) { if (tag != null) notifier.setLanguage(tag); }),
        const SizedBox(height: 24),
        Text(tr(context, 'Tema'), style: Theme.of(context).textTheme.titleMedium),
        RadioListTile<AppThemeMode>(title: Text(tr(context, 'Açık')), value: AppThemeMode.light, groupValue: settings.themeMode,
          onChanged: (mode) { if (mode != null) notifier.setThemeMode(mode); }),
        RadioListTile<AppThemeMode>(title: Text(tr(context, 'Koyu görünüm')), value: AppThemeMode.darkGold, groupValue: settings.themeMode,
          onChanged: (mode) { if (mode != null) notifier.setThemeMode(mode); }),
        const SizedBox(height: 12),
        Text(tr(context, 'Bildirimler'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(tr(context, 'Fiyat alarmları için bildirim izni verebilirsiniz. İzin istemek tamamen isteğe bağlıdır.')),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () async {
          final granted = await NotificationService.requestPermission();
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(context, granted ? 'Bildirim izni verildi' : 'Bildirim izni verilmedi; cihaz ayarlarından değiştirebilirsiniz.'))));
        }, child: Text(tr(context, 'Bildirim izni iste'))),
        const SizedBox(height: 24),
        FilledButton(onPressed: notifier.completeOnboarding, child: Text(tr(context, 'Devam et'))),
      ]),
    ))));
  }
}
