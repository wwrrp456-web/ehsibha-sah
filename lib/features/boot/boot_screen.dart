import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../progress/progress_controller.dart';

/// شاشة مؤقتة للخطوة 1 فقط: تثبت إن الثيم والخط والمحتوى والتخزين شغّالين.
/// تُستبدل بالرئيسية وخريطة الدروس في الخطوة 2.
class BootScreen extends ConsumerWidget {
  const BootScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    final progress = ref.watch(progressProvider);
    final type = context.type;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSizes.characterMd * 0.226),
                  child: Image.asset('assets/brand/icon-512.png', width: AppSizes.characterMd),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('احسبها صح', style: type.display),
                const SizedBox(height: AppSpacing.xs),
                Text('الأساس جاهز، والشاشات جاية في الخطوة الجاية', style: type.body, textAlign: TextAlign.center),
                const SizedBox(height: AppSpacing.xl),
                content.when(
                  loading: () => const CircularProgressIndicator(),
                  error: (e, _) => Text('تعذّر تحميل المحتوى: $e', style: type.body.copyWith(color: context.colors.wrong)),
                  data: (lib) => Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    alignment: WrapAlignment.center,
                    children: [
                      _Stat(label: 'وحدات', value: lib.units.length),
                      _Stat(label: 'دروس', value: lib.lessonCount),
                      _Stat(label: 'تمارين', value: lib.exerciseCount),
                      _Stat(label: 'أسئلة اختبار', value: lib.unitTestQuestionCount),
                      _Stat(label: 'دروس مكتملة', value: progress.completedLessons.length),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Chip(label: Text('$value $label'));
}
