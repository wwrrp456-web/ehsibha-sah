import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/boot/boot_screen.dart';
import 'progress/models/app_settings.dart';
import 'progress/progress_controller.dart';

/// جذر التطبيق: عربي RTL، فاتح/داكن من الهوية، ووضع الألوان من الإعدادات.
class EhsibhaApp extends ConsumerWidget {
  const EhsibhaApp({super.key, this.home});

  /// للاختبارات. في التطبيق الشاشة الأولى BootScreen (مؤقتة لين الخطوة 2).
  final Widget? home;

  static const locale = Locale('ar');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(settingsProvider.select((s) => s.themeMode));
    return MaterialApp(
      title: 'احسبها صح',
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: const [locale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (mode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
      // اللغة العربية تخلي الاتجاه RTL تلقائياً، وهذا تأكيد صريح لكل الشاشات.
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: home ?? const BootScreen(),
    );
  }
}
