import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../platform/backup_files.dart';
import '../../progress/progress_controller.dart';
import '../../reports/report.dart';

/// قائمة بلاغات الأخطاء المحفوظة: تصدير ومشاركة وحذف.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(reportsProvider);
    final type = context.type;
    return Scaffold(
      appBar: AppBar(
        title: const Text('البلاغات'),
        actions: [
          if (reports.isNotEmpty)
            IconButton(
              key: const ValueKey('reports-share'),
              tooltip: 'شارك البلاغات',
              icon: const Icon(Icons.ios_share),
              onPressed: () async {
                try {
                  await ref.read(backupFilesProvider).share(
                        'ehsibha-sah-reports.txt',
                        reportsAsText(reports),
                        subject: 'بلاغات احسبها صح',
                      );
                } catch (e) {
                  if (context.mounted) showToast(context, 'تعذّرت المشاركة: $e');
                }
              },
            ),
        ],
      ),
      body: reports.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text('ما فيه بلاغات. لو شفت خطأ في درس أو سؤال اضغط «بلّغ عن خطأ».',
                    style: type.body, textAlign: TextAlign.center),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                for (final r in reports)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: SurfaceCard(
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Directionality(textDirection: TextDirection.ltr, child: Text(r.where, style: type.label)),
                            const SizedBox(height: 2),
                            Text(r.note, style: type.body),
                            Text(r.date.substring(0, 10), style: type.caption),
                          ]),
                        ),
                        IconButton(
                          tooltip: 'احذف البلاغ',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => ref.read(reportsProvider.notifier).remove(r.id),
                        ),
                      ]),
                    ),
                  ),
              ],
            ),
    );
  }
}
