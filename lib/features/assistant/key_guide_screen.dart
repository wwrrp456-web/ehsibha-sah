import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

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

  @override
  ConsumerState<KeyGuideScreen> createState() => _KeyGuideScreenState();
}

class _KeyGuideScreenState extends ConsumerState<KeyGuideScreen> {
  final _field = TextEditingController();
  bool _checking = false;
  String? _error;
  bool _success = false;
  String? _warning;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _openStudio() async {
    final ok = await launchUrl(KeyGuideScreen.aiStudioUrl, mode: LaunchMode.externalApplication);
    if (!ok && mounted) showToast(context, 'ما قدرنا نفتح المتصفح. افتح aistudio.google.com/apikey بنفسك.');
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
    // الشكل الغريب تنبيه بس: Google هي اللي تقرر في الاختبار.
    setState(() {
      _checking = true;
      _error = null;
      _warning = ApiKeyStore.looksLikeKey(key)
          ? null
          : 'شكل المفتاح غير معتاد (عادة يبدأ بـ AQ. أو AIza). بنجرّبه مع Google ونشوف.';
    });
    final result = await checkAndSaveKey(ref, key);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _success = result == KeyCheck.ok;
      _error = switch (result) {
        KeyCheck.ok => null,
        KeyCheck.invalid => 'المفتاح مو صحيح. تأكد إنك نسخته كامل من AI Studio.',
        KeyCheck.keyType =>
          'Google رفضت هالمفتاح. سوّ مفتاح جديد من AI Studio (Create API key) وجرّب مرة ثانية.',
        KeyCheck.offline => 'ما فيه إنترنت. اتصل وجرّب مرة ثانية.',
        KeyCheck.region => 'Google ما تقدّم Gemini API في منطقتك حالياً.',
        KeyCheck.error => 'صار خلل عند Google. جرّب بعد شوي.',
      };
    });
    if (_success) {
      _field.clear();
      _warning = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(apiKeyProvider).value;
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
            if (saved != null) ...[
              SurfaceCard(
                child: Row(children: [
                  AppIcon(AppIcons.correct, color: scheme.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_success ? 'تمام! معيار جاهز يساعدك' : 'فيه مفتاح محفوظ', style: type.titleSmall),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(ApiKeyStore.mask(saved), key: const ValueKey('masked-key'), style: type.termEn),
                      ),
                    ]),
                  ),
                  TextButton(
                    onPressed: () async {
                      await ref.read(apiKeyProvider.notifier).remove();
                      if (mounted) setState(() => _success = false);
                    },
                    child: const Text('احذف'),
                  ),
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
                      onPressed: _openStudio,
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
                  title: saved == null ? 'الصقه هنا واختبره' : 'تبي تغيّره؟ الصق الجديد واختبره',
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
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.verified_user_outlined, size: 20, color: colors.textSecondary),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'ينحفظ مشفّر في جوالك بس، وما ينكتب في أي مكان ثاني. معيار يرسل لـ Gemini سياق درسك الحالي فقط.',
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
