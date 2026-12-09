import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../assistant/ai_provider.dart';
import '../../assistant/assistant_controller.dart';
import '../../assistant/model_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/math_text.dart';
import '../../progress/progress_controller.dart';
import 'key_guide_screen.dart';

/// معيار، المساعد الذكي (التصميم 07-assistant بحالاته: بدون مفتاح، يفكّر،
/// بدون نت، خلص الحد). [standalone] = مفتوح من درس (بزر رجوع، بدون شريط التبويبات).
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key, this.standalone = false, this.autoHint = false});

  final bool standalone;
  final bool autoHint;

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _autoHintSent = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(String text) {
    // وهو يفكّر ما نمسح المكتوب، عشان السؤال الجديد ما يضيع.
    if (text.trim().isEmpty || ref.read(assistantProvider).thinking) return;
    _input.clear();
    ref.read(assistantProvider.notifier).send(text);
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: AppMotion.of(context, AppMotion.standard), curve: AppMotion.easeStandard);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final key = ref.watch(apiKeysProvider);
    // نحمّل تعليمات النظام من أول ما تنفتح الشاشة، عشان أول سؤال ما يتأخر.
    ref.watch(systemPromptProvider);
    ref.listen(assistantProvider.select((s) => (s.messages.length, s.thinking, s.issue, s.partial.length ~/ 80)),
        (_, _) => _scrollToEnd());

    final Widget body = key.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => _NoKey(standalone: widget.standalone),
      data: (k) {
        if (k.isEmpty) return _NoKey(standalone: widget.standalone);
        if (widget.autoHint && !_autoHintSent) {
          _autoHintSent = true;
          WidgetsBinding.instance.addPostFrameCallback((_) => _send(AssistantPrompts.firstHint));
        }
        return _Chat(
          standalone: widget.standalone,
          input: _input,
          scroll: _scroll,
          onSend: _send,
        );
      },
    );

    if (!widget.standalone) return SafeArea(bottom: false, child: body);
    return Scaffold(body: SafeArea(child: body));
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.standalone});

  final bool standalone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(assistantProvider);
    final scheme = Theme.of(context).colorScheme;
    final colors = context.colors;
    final (status, live) = switch (s.issue) {
      AssistantIssue.offline => ('غير متصل', false),
      AssistantIssue.weak => ('النت ضعيف', false),
      AssistantIssue.limit => ('متوقف لين بكرة', false),
      _ => (
          switch (s.provider) {
            AiProvider.gemini => s.tier == ModelTier.flash ? 'متصل · Gemini Flash' : 'متصل · Gemini Flash-Lite',
            final p => 'متصل · ${p.label}',
          },
          true
        ),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.xs, AppSpacing.sm),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: colors.palette.outline))),
      child: Row(children: [
        if (standalone)
          IconButton(
            tooltip: 'رجوع',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const AppIcon(AppIcons.back),
          ),
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: AppRadius.button),
          child: const Center(child: Character(CharacterKind.meyar, CharacterMood.welcome, size: 46)),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('معيار', style: context.type.title),
            Row(children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(shape: BoxShape.circle, color: live ? scheme.primary : colors.textDisabled),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(status, style: context.type.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ]),
          ]),
        ),
        IconButton(
          tooltip: 'محادثة جديدة',
          onPressed: () => ref.read(assistantProvider.notifier).setContext(s.context.hasLesson
              ? s.context
              : AssistantContext.none),
          icon: const Icon(Icons.refresh),
        ),
      ]),
    );
  }
}

class _ContextBar extends ConsumerWidget {
  const _ContextBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctx = ref.watch(assistantProvider.select((s) => s.context));
    final lesson = ctx.lessonId == null ? null : ref.watch(contentProvider).value?.lesson(ctx.lessonId!);
    if (lesson == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, 0),
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: AppRadius.input),
      child: Row(children: [
        AppIcon(AppIcons.lesson, size: AppSizes.iconSm, color: context.colors.textSecondary),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'أسأل عن: '),
              TextSpan(text: lesson.titleAr, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (ctx.exerciseIndex != null) TextSpan(text: ' · التمرين ${ctx.exerciseIndex! + 1}'),
            ]),
            style: context.type.label.copyWith(color: context.colors.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        IconButton(
          tooltip: 'سؤال عام بدون الدرس',
          onPressed: () => ref.read(assistantProvider.notifier).clearContext(),
          icon: const Icon(Icons.close, size: 20),
        ),
      ]),
    );
  }
}

class _Chat extends ConsumerWidget {
  const _Chat({required this.standalone, required this.input, required this.scroll, required this.onSend});

  final bool standalone;
  final TextEditingController input;
  final ScrollController scroll;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(assistantProvider);
    final hasLesson = s.context.hasLesson;
    final chips = [
      AssistantPrompts.anotherHint,
      AssistantPrompts.realLife,
      if (s.context.userAnswer != null) AssistantPrompts.whereWrong,
    ];
    final blocked = s.issue == AssistantIssue.limit || s.issue == AssistantIssue.invalidKey || s.issue == AssistantIssue.region;

    return Column(children: [
      _Header(standalone: standalone),
      const _ContextBar(),
      Expanded(
        child: ListView(
          controller: scroll,
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            for (final m in s.messages) _Bubble(message: m),
            if (s.thinking && s.partial.isNotEmpty) _Bubble(message: ChatMessage(ChatRole.meyar, s.partial)),
            if (s.thinking) _Thinking(attempt: s.attempt, writing: s.partial.isNotEmpty),
            if (s.issue != null) _IssueCard(issue: s.issue!, standalone: standalone),
          ],
        ),
      ),
      if (!blocked) ...[
        if (hasLesson && !s.thinking)
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xxs),
              itemCount: chips.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
              itemBuilder: (context, i) => ActionChip(label: Text(chips[i]), onPressed: () => onSend(chips[i])),
            ),
          ),
        Container(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.sm),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: context.colors.palette.outline))),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: input,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: onSend,
                decoration: InputDecoration(
                  hintText: 'اكتب سؤالك لمعيار...',
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                  border: const OutlineInputBorder(borderRadius: AppRadius.chip, borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton.filled(
              tooltip: 'أرسل',
              onPressed: s.thinking ? null : () => onSend(input.text),
              style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
              // السهم يأشّر لليسار (اتجاه الكتابة في العربي).
              icon: const Icon(Icons.send, textDirection: TextDirection.rtl),
            ),
          ]),
        ),
      ],
    ]);
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = context.type.lessonBody.copyWith(fontSize: 17);
    switch (message.role) {
      case ChatRole.note:
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
              decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: AppRadius.chip),
              child: Text(message.text, style: context.type.caption, textAlign: TextAlign.center),
            ),
          ),
        );
      case ChatRole.user:
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm, right: 48),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              decoration: BoxDecoration(color: scheme.primary, borderRadius: AppRadius.card),
              child: MathText(message.text, style: style.copyWith(color: scheme.onPrimary)),
            ),
          ),
        );
      case ChatRole.meyar:
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: 32),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: AppRadius.input),
                child: const Center(child: Character(CharacterKind.meyar, CharacterMood.welcome, size: 32)),
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: AppRadius.card,
                    border: Theme.of(context).brightness == Brightness.dark
                        ? Border.all(color: context.colors.palette.outline)
                        : null,
                    boxShadow: AppShadows.card(context.colors.shadow),
                  ),
                  child: SelectionArea(child: MathText(message.text, style: style)),
                ),
              ),
            ],
          ),
        );
    }
  }
}

class _Thinking extends ConsumerWidget {
  const _Thinking({required this.attempt, required this.writing});

  final int attempt;
  final bool writing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final max = ref.read(assistantProvider.notifier).maxAttempts;
    final label = attempt > 1
        ? 'النت ضعيف، أحاول مرة ثانية ($attempt من $max)...'
        : writing
            ? 'معيار يكتب...'
            : 'معيار يفكّر...';
    return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Row(children: [
          const Character(CharacterKind.meyar, CharacterMood.thinking, size: 44),
          const SizedBox(width: AppSpacing.xs),
          Flexible(child: Text(label, style: context.type.body.copyWith(color: context.colors.textSecondary))),
          const SizedBox(width: AppSpacing.xs),
          const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
        ]),
      );
  }
}

class _IssueCard extends ConsumerWidget {
  const _IssueCard({required this.issue, required this.standalone});

  final AssistantIssue issue;
  final bool standalone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(assistantProvider.notifier);
    final s = ref.watch(assistantProvider);
    void openKey() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const KeyGuideScreen()));
    final (IconData icon, String title, String body, String action, VoidCallback onAction) = switch (issue) {
      AssistantIssue.offline => (
          Icons.wifi_off,
          'ما فيه إنترنت',
          'معيار يحتاج اتصال عشان يرد. سؤالك محفوظ، اضغط «جرّب مرة ثانية» لما يرجع النت. الدروس والتمارين شغالة عادي.',
          'جرّب مرة ثانية',
          ctrl.retry,
        ),
      AssistantIssue.weak => (
          Icons.signal_wifi_bad,
          'النت ضعيف',
          'حاولت ${ctrl.maxAttempts} مرات والرد ما وصل كامل. سؤالك محفوظ، جرّب مرة ثانية أو قرّب من الواي فاي. الدروس والتمارين شغالة عادي.',
          'جرّب مرة ثانية',
          ctrl.retry,
        ),
      AssistantIssue.limit => (
          Icons.key_outlined,
          'خلص حد اليوم',
          'وصلت للحد المجاني اليومي للمساعد، يتجدد بكرة. الدروس والتمارين شغالة عادي.',
          standalone ? 'ارجع للدرس' : 'تمام',
          () => standalone ? Navigator.of(context).maybePop() : ctrl.setContext(ref.read(assistantProvider).context),
        ),
      AssistantIssue.minute => (
          Icons.hourglass_bottom,
          'شوي شوي علي',
          'وصلت لحد الأسئلة في الدقيقة. استنى دقيقة وجرّب مرة ثانية.',
          'جرّب مرة ثانية',
          ctrl.retry,
        ),
      AssistantIssue.invalidKey => (
          Icons.key_off_outlined,
          'المفتاح ما اشتغل',
          'يمكن انحذف من حسابك أو انتسخ ناقص. جهّز مفتاح جديد وجرّب.',
          'غيّر المفتاح',
          openKey,
        ),
      AssistantIssue.region => (
          Icons.public_off,
          'Gemini مو متاح هنا',
          'Google ما تقدّم Gemini API في منطقتك حالياً. الدروس والتمارين شغالة عادي.',
          'تمام',
          () => standalone ? Navigator.of(context).maybePop() : null,
        ),
      AssistantIssue.noCredit => (
          Icons.account_balance_wallet_outlined,
          'الرصيد خلص',
          'حسابك في ${s.provider == AiProvider.gemini ? 'الجهة' : s.provider.label} ما فيه رصيد. اشحن الرصيد أو استخدم مفتاح Gemini المجاني.',
          'المفاتيح',
          openKey,
        ),
      AssistantIssue.server || AssistantIssue.empty => (
          Icons.cloud_off,
          'معيار ما قدر يرد',
          issue == AssistantIssue.empty
              ? 'ما طلع رد هالمرة. جرّب تسأل بطريقة ثانية.'
              : 'صار خلل عند ${s.provider.label}. جرّب بعد شوي.',
          'جرّب مرة ثانية',
          ctrl.retry,
        ),
    };
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: ValueKey('issue-${issue.name}'),
      margin: const EdgeInsets.only(top: AppSpacing.xs),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: AppRadius.card),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: scheme.surface, borderRadius: AppRadius.button),
            child: Icon(icon, color: context.colors.textSecondary),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: context.type.titleSmall),
              const SizedBox(height: 2),
              Text(body, style: context.type.body.copyWith(color: context.colors.textSecondary)),
            ]),
          ),
        ]),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: OutlinedButton(onPressed: onAction, child: Text(action)),
        ),
      ]),
    );
  }
}

/// بدون مفتاح (التصميم 07-assistant-nokey).
class _NoKey extends StatelessWidget {
  const _NoKey({required this.standalone});

  final bool standalone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Stack(children: [
      Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(children: [
            const Character(CharacterKind.meyar, CharacterMood.welcome, size: 170),
            const SizedBox(height: AppSpacing.lg),
            Text('خلّني أساعدك!', style: context.type.headline),
            const SizedBox(height: AppSpacing.xs),
            Text('أنا أشتغل بـ Gemini من Google. أحتاج منك مفتاح مجاني مرة وحدة بس، وتجهيزه ياخذ دقيقتين.',
                style: context.type.body.copyWith(color: colors.textSecondary, fontSize: 17),
                textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const KeyGuideScreen())),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
              icon: const AppIcon(AppIcons.key, size: AppSizes.iconSm),
              label: const Text('جهّز المفتاح خطوة بخطوة'),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.verified_user_outlined, size: 18, color: colors.textSecondary),
              const SizedBox(width: 6),
              Flexible(child: Text('المفتاح ينحفظ في جوالك بأمان، وما يوصل لأحد.', style: context.type.caption)),
            ]),
            const SizedBox(height: AppSpacing.md),
            Text('الدروس والتمارين شغالة بدون المساعد.', style: context.type.caption),
          ]),
        ),
      ),
      if (standalone)
        PositionedDirectional(
          top: AppSpacing.xs,
          start: AppSpacing.xs,
          child: IconButton(
            tooltip: 'رجوع',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const AppIcon(AppIcons.back),
          ),
        ),
    ]);
  }
}
