import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../assistant/ai_provider.dart';
import '../../assistant/api_key_store.dart';
import '../../assistant/assistant_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/common.dart';

/// الشاشة الإرشادية لمفتاح Gemini (التصميم 08-settings-keyguide): 3 خطوات.
class KeyGuideScreen extends ConsumerStatefulWidget {
  const KeyGuideScreen({super.key});

  static final aiStudioUrl = Uri.parse('https://aistudio.google.com/apikey');
  static final anthropicUrl = Uri.parse('https://console.anthropic.com/settings/keys');
  static final openaiUrl = Uri.parse('https://platform.openai.com/api-keys');

  @override
  ConsumerState<KeyGuideScreen> createState() => _KeyGuideScreenState();
}

class _KeyGuideScreenState extends ConsumerState<KeyGuideScreen> {
  final _field = TextEditingController();
  bool _checking = false;
  String? _error;
  bool _success = false;
  String? _warning;

  /// الجهة لما ما نقدر نعرفها من بداية المفتاح (يختارها المتعلّم).
  AiProvider _picked = AiProvider.gemini;

  /// الجهة اللي آخر مفتاح انحفظ لها (لرسالة النجاح).
  AiProvider? _savedFor;

  AiProvider? get _detected => AiProvider.detect(ApiKeyStore.clean(_field.text));

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _open(Uri url) async {
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok && mounted) showToast(context, 'ما قدرنا نفتح المتصفح. افتح ${url.host}${url.path} بنفسك.');
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      if (mounted) showToast(context, 'الحافظة فاضية. انسخ المفتاح من AI Studio أول.');
      return;
    }
    setState(() {
      _field.text = text;
      _error = null;
    });
  }

  Future<void> _check() async {
    final key = ApiKeyStore.clean(_field.text);
    if (key.isEmpty) {
      setState(() => _error = 'الصق المفتاح أول.');
      return;
    }
    final provider = _detected ?? _picked;
    // الشكل الغريب تنبيه بس: الجهة نفسها هي اللي تقرر في الاختبار.
    setState(() {
      _checking = true;
      _error = null;
      _warning = provider != AiProvider.gemini || ApiKeyStore.looksLikeKey(key)
          ? null
          : 'شكل المفتاح غير معتاد (عادة يبدأ بـ AQ. أو AIza). بنجرّبه مع Google ونشوف.';
    });
    final result = await checkAndSaveKey(ref, key, provider);
    if (!mounted) return;
    final where = provider == AiProvider.gemini ? 'AI Studio' : provider.label;
    setState(() {
      _checking = false;
      _success = result == KeyCheck.ok;
      _savedFor = _success ? provider : null;
      _error = switch (result) {
        KeyCheck.ok => null,
        KeyCheck.invalid => 'المفتاح مو صحيح. تأكد إنك نسخته كامل من $where.',
        KeyCheck.keyType =>
          'Google رفضت هالمفتاح. سوّ مفتاح جديد من AI Studio (Create API key) وجرّب مرة ثانية.',
        KeyCheck.offline => 'ما فيه إنترنت. اتصل وجرّب مرة ثانية.',
        KeyCheck.region => 'Google ما تقدّم Gemini API في منطقتك حالياً.',
        KeyCheck.noCredit => 'المفتاح صحيح بس حسابك في ${provider.label} ما فيه رصيد.',
        KeyCheck.error => 'صار خلل عند ${provider.label}. جرّب بعد شوي.',
      };
    });
    if (_success) {
      _field.clear();
      _warning = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(apiKeysProvider).value ?? const <AiProvider, String>{};
    final detected = _detected;
    final showPicker = _field.text.trim().isNotEmpty && detected == null;
    final scheme = Theme.of(context).colorScheme;
    final colors = context.colors;
    final type = context.type;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Row(children: [
              IconButton(
                tooltip: 'رجوع',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const AppIcon(AppIcons.back),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text('مفتاح Gemini', style: type.headline),
            ]),
            const SizedBox(height: AppSpacing.md),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('3 خطوات وأصير جاهز', style: type.title),
                  const SizedBox(height: 2),
                  Text('المفتاح مجاني من Google. انسخه والصقه هنا.', style: type.body.copyWith(color: colors.textSecondary)),
                ]),
              ),
              const Character(CharacterKind.meyar, CharacterMood.welcome, size: 96),
            ]),
            const SizedBox(height: AppSpacing.md),
            if (saved.isNotEmpty) ...[
              SurfaceCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(
                    _success && _savedFor != null ? 'تمام! انحفظ مفتاح ${_savedFor!.label} ومعيار جاهز يساعدك' : 'المفاتيح المحفوظة',
                    style: type.titleSmall,
                  ),
                  for (final e in saved.entries)
                    Row(children: [
                      AppIcon(AppIcons.correct, color: scheme.primary),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(e.key.isFree ? '${e.key.label} (مجاني)' : e.key.label, style: type.body),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              ApiKeyStore.mask(e.value),
                              key: e.key == AiProvider.gemini ? const ValueKey('masked-key') : ValueKey('masked-key-${e.key.name}'),
                              style: type.termEn,
                            ),
                          ),
                        ]),
                      ),
                      TextButton(
                        onPressed: () async {
                          await ref.read(apiKeysProvider.notifier).remove(e.key);
                          if (mounted) setState(() => _success = false);
                        },
                        child: const Text('احذف'),
                      ),
                    ]),
                ]),
              ),
              const SizedBox(height: AppSpacing.md),
              if (_success)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
                    child: const Text('يلا نسأل معيار'),
                  ),
                ),
            ],
            SurfaceCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _Step(
                  n: 1,
                  title: 'افتح Google AI Studio',
                  body: 'سجّل دخول بحساب Google حقّك.',
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FilledButton.tonalIcon(
                      onPressed: () => _open(KeyGuideScreen.aiStudioUrl),
                      icon: const Icon(Icons.open_in_new, size: 20),
                      label: const Text('افتح AI Studio'),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const _Step(
                  n: 2,
                  title: 'اضغط Create API key',
                  body: 'يُفضّل تسوي مشروع خاص بالتطبيق، وبعدها انسخ المفتاح.',
                ),
                const SizedBox(height: AppSpacing.lg),
                _Step(
                  n: 3,
                  title: saved.isEmpty ? 'الصقه هنا واختبره' : 'تبي تضيف أو تغيّر؟ الصق المفتاح واختبره',
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: TextField(
                        key: const ValueKey('key-field'),
                        controller: _field,
                        autocorrect: false,
                        enableSuggestions: false,
                        onChanged: (_) => setState(() {
                          _error = null;
                          _warning = null;
                        }),
                        decoration: InputDecoration(
                          hintText: 'AQ. أو AIza...',
                          border: const OutlineInputBorder(borderRadius: AppRadius.button),
                          suffixIcon: Padding(
                            padding: const EdgeInsets.all(6),
                            child: FilledButton.tonalIcon(
                              onPressed: _paste,
                              icon: const Icon(Icons.content_paste, size: 18),
                              label: const Text('لصق'),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (detected != null && detected != AiProvider.gemini) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text('هذا مفتاح ${detected.label} (مدفوع).',
                          key: const ValueKey('key-detected'), style: type.caption.copyWith(fontSize: 14)),
                    ],
                    if (showPicker) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text('ما عرفنا نوع المفتاح. من وين جبته؟', style: type.caption.copyWith(fontSize: 14)),
                      Wrap(spacing: AppSpacing.xs, children: [
                        for (final p in AiProvider.values)
                          ChoiceChip(
                            key: ValueKey('pick-${p.name}'),
                            label: Text(p.label),
                            selected: _picked == p,
                            onSelected: (_) => setState(() => _picked = p),
                          ),
                      ]),
                    ],
                    if (_warning != null && _error == null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(_warning!, key: const ValueKey('key-warning'), style: type.caption.copyWith(fontSize: 14)),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(_error!, key: const ValueKey('key-error'), style: type.body.copyWith(color: colors.wrong)),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton(
                      onPressed: _checking ? null : _check,
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
                      child: _checking
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                          : const Text('اختبر المفتاح'),
                    ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),
            SurfaceCard(
              key: const ValueKey('other-providers'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('عندك مفتاح Claude أو ChatGPT؟', style: type.titleSmall),
                const SizedBox(height: 2),
                Text(
                  'الصقه في نفس الخانة فوق ونعرف نوعه. هذي الخدمات مدفوعة من رصيدك عندهم. '
                  'Gemini يبقى الأساسي المجاني، والمفتاح الثاني يشتغل لما يخلص حد Gemini أو ما يكون عندك مفتاحه.',
                  style: type.body.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
                  OutlinedButton.icon(
                    onPressed: () => _open(KeyGuideScreen.anthropicUrl),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('مفاتيح Claude'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _open(KeyGuideScreen.openaiUrl),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('مفاتيح ChatGPT'),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.verified_user_outlined, size: 20, color: colors.textSecondary),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'ينحفظ مشفّر في جوالك بس، وما ينكتب في أي مكان ثاني. معيار يرسل سياق درسك الحالي فقط.',
                  style: type.caption.copyWith(fontSize: 14),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.title, this.body, this.child});

  final int n;
  final String title;
  final String? body;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: context.colors.accent),
        child: Text('$n', style: context.type.titleSmall.copyWith(color: scheme.onPrimary)),
      ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: context.type.titleSmall),
          if (body != null) Text(body!, style: context.type.body.copyWith(color: context.colors.textSecondary)),
          if (child != null) ...[const SizedBox(height: AppSpacing.sm), child!],
        ]),
      ),
    ]);
  }
}
