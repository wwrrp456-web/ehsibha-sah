import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_icon.dart';
import '../../core/widgets/common.dart';
import '../../platform/backup_files.dart';
import '../../progress/progress_controller.dart';
import '../../progress/progress_store.dart';

/// اسم ملف النسخة الاحتياطية حسب تاريخ اليوم.
String backupFileName(DateTime now) =>
    'ehsibha-sah-backup-${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}.json';

/// النسخة الاحتياطية: تصدير ومشاركة (ومنها Google Drive) واستيراد بعد تأكيد.
/// بدون سيرفر ولا حسابات: الملف بيد المستخدم.
class BackupRows extends ConsumerWidget {
  const BackupRows({super.key});

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final now = ref.read(clockProvider)();
    try {
      await ref.read(backupFilesProvider).share(
            backupFileName(now),
            ref.read(backupServiceProvider).export(),
            subject: 'نسخة احتياطية من احسبها صح',
          );
    } catch (e) {
      if (context.mounted) showToast(context, 'تعذّرت المشاركة: $e');
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final String? text;
    try {
      text = await ref.read(backupFilesProvider).pickText();
    } catch (e) {
      if (context.mounted) showToast(context, 'تعذّر فتح الملف: $e');
      return;
    }
    if (text == null || !context.mounted) return;
    final BackupData data;
    try {
      data = BackupCodec.decodeFull(text);
    } on FormatException catch (e) {
      showToast(context, e.message);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('نستبدل بياناتك؟'),
        content: Text(
          'النسخة فيها ${data.progress.completedLessons.length} درس مكتمل و${data.reports.length} بلاغ'
          '${data.exportedAt == null ? '' : ' (بتاريخ ${data.exportedAt!.substring(0, 10)})'}.\n'
          'الاستيراد يستبدل تقدّمك وإعداداتك وبلاغاتك الحالية، وما يرجع.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          TextButton(
            key: const ValueKey('backup-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('استبدل'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(backupServiceProvider).apply(data);
    if (context.mounted) showToast(context, 'تم استيراد النسخة الاحتياطية.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(children: [
        ListTile(
          key: const ValueKey('backup-export'),
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(AppIcons.backup),
          title: const Text('احفظ نسخة احتياطية'),
          subtitle: const Text('ملف تشاركه أو تحفظه في Google Drive'),
          trailing: const Icon(Icons.ios_share),
          onTap: () => _export(context, ref),
        ),
        ListTile(
          key: const ValueKey('backup-import'),
          contentPadding: EdgeInsets.zero,
          leading: const SizedBox(width: 24),
          title: const Text('استرجع من نسخة احتياطية'),
          subtitle: const Text('يستبدل تقدّمك الحالي'),
          trailing: const Icon(Icons.file_open_outlined),
          onTap: () => _import(context, ref),
        ),
      ]);
}
