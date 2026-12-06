import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_icon.dart';
import '../../progress/progress_controller.dart';
import '../home/home_screen.dart';
import '../map/lesson_map_screen.dart';
import '../placeholder/coming_soon_screen.dart';
import '../settings/settings_screen.dart';
import '../stats/stats_screen.dart';

enum AppTab { home, map, assistant, stats, settings }

class AppTabController extends Notifier<AppTab> {
  @override
  AppTab build() => AppTab.home;
  void go(AppTab tab) => state = tab;
}

final tabProvider = NotifierProvider<AppTabController, AppTab>(AppTabController.new);

/// الوحدة المعروضة في خريطة الدروس (null = وحدة الخطوة الجاية).
class SelectedUnit extends Notifier<int?> {
  @override
  int? build() => null;
  void select(int? unitId) => state = unitId;
}

final selectedUnitProvider = NotifierProvider<SelectedUnit, int?>(SelectedUnit.new);

/// الهيكل: شريط سفلي بخمس تبويبات (قرار التصميم في design/screens/README.md).
class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(tabProvider);
    final content = ref.watch(contentProvider);

    return Scaffold(
      body: content.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('تعذّر تحميل الدروس: $e'))),
        data: (_) => IndexedStack(
          index: tab.index,
          children: const [
            HomeScreen(),
            LessonMapScreen(),
            ComingSoonScreen.assistant(),
            StatsScreen(),
            SettingsScreen(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab.index,
        onDestinationSelected: (i) => ref.read(tabProvider.notifier).go(AppTab.values[i]),
        destinations: const [
          NavigationDestination(icon: AppIcon(AppIcons.home), label: 'الرئيسية'),
          NavigationDestination(icon: AppIcon(AppIcons.map), label: 'الدروس'),
          NavigationDestination(icon: AppIcon(AppIcons.assistant), label: 'معيار'),
          NavigationDestination(icon: AppIcon(AppIcons.stats), label: 'إحصائياتي'),
          NavigationDestination(icon: AppIcon(AppIcons.settings), label: 'الإعدادات'),
        ],
      ),
    );
  }
}
