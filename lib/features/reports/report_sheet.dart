import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../progress/progress_controller.dart';
import '../../reports/report.dart';

/// ورقة «بلّغ عن خطأ»: ملاحظة قصيرة تتحفظ على الجوال بدون إنترنت.
/// [questionIndex] من 0 (null = بلاغ على الدرس كله).
Future<void> openReportSheet(
  BuildContext context, {
  required String lessonId,
  int? questionIndex,
  ReportKind? kind,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReportSheet(
      lessonId: lessonId,
      questionIndex: questionIndex,
      kind: kind ?? (questionIndex == null ? ReportKind.lesson : ReportKind.exercise),
    ),
  );
}

class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({required this.lessonId, required this.questionIndex, required this.kind});

  final String lessonId;
  final int? questionIndex;
  final ReportKind kind;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    await ref.read(reportsProvider.notifier).add(
          kind: widget.kind,
          lessonId: widget.lessonId,
          questionIndex: widget.questionIndex,
          note: _note.text,
        );
    nav.pop();
    messenger.showSnackBar(const SnackBar(content: Text('انحفظ البلاغ. شكراً لك!')));
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final where = Report(
      id: '',
      kind: widget.kind,
      lessonId: widget.lessonId,
      questionIndex: widget.questionIndex,
      note: '',
      date: '',
    ).where;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        0,
        AppSpacing.screenPadding,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('بلّغ عن خطأ', style: type.headline),
          const SizedBox(height: AppSpacing.xxs),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(where, style: type.caption, textAlign: TextAlign.right),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            key: const ValueKey('report-note'),
            controller: _note,
            minLines: 3,
            maxLines: 5,
            maxLength: 500,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'وش الخطأ اللي شفته؟ (جواب غلط، كلمة مو واضحة، ...)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          FilledButton(
            key: const ValueKey('report-send'),
            onPressed: _note.text.trim().isEmpty ? null : _send,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
            child: const Text('احفظ البلاغ'),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text('البلاغ ينحفظ على جوالك، وتقدر تشاركه من الإعدادات.',
              style: type.caption, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
