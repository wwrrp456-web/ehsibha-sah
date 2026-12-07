import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_icon.dart';
import '../../progress/progress_controller.dart';
import '../home/home_screen.dart';
import '../map/lesson_map_screen.dart';
import '../assistant/assistant_screen.dart';
import '../placement/placement_screen.dart';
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

/// هل يفتح اختبار تحديد المستوى تلقائياً في أول تشغيل. main.dart يشغّله،
/// والاختبارات تتركه مطفي (البطاقة في الرئيسية تفتحه يدوياً).
final autoOpenPlacementProvider = Provider<bool>((ref) => false);

/// الهيكل: شريط سفلي بخمس تبويبات (قرار التصميم في design/screens/README.md).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _placementOffered = false;

  /// أول تشغيل بدون نتيجة تحديد مستوى: نعرض الاختبار مرة وحدة في الجلسة.
  void _maybeOfferPlacement() {
    if (_placementOffered || !ref.read(autoOpenPlacementProvider)) return;
    if (ref.read(contentProvider).value == null) return;
    if (ref.read(progressProvider).placement != null) return;
    _placementOffered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) openPlacement(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(tabProvider);
    final content = ref.watch(contentProvider);
    ref.listen(contentProvider, (_, _) => _maybeOfferPlacement());
    _maybeOfferPlacement();

    return Scaffold(
      body: content.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('تعذّر تحميل الدروس: $e'))),
        data: (_) => IndexedStack(
          index: tab.index,
          children: const [
            HomeScreen(),
            LessonMapScreen(),
            AssistantScreen(),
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
