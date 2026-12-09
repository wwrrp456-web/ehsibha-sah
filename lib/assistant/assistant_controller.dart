import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../progress/progress_controller.dart';
import 'ai_provider.dart';
import 'api_key_store.dart';
import 'gemini_client.dart';
import 'model_router.dart';
import 'other_clients.dart';
import 'system_prompt.dart';

// ---------------- providers الأساسية ----------------

/// مكان المفتاح: في main.dart ← SecureApiKeyStore، وفي الاختبارات ← InMemory.
final apiKeyStoreProvider = Provider<ApiKeyStore>(
  (ref) => throw UnimplementedError('apiKeyStoreProvider لازم يُعطى قيمة في ProviderScope'),
);

/// حفظ حالة النماذج (اليوم اللي خلصت فيه الحصة، وأسماء النماذج).
final modelRouterStoreProvider = Provider<ModelRouterStore>(
  (ref) => throw UnimplementedError('modelRouterStoreProvider لازم يُعطى قيمة في ProviderScope'),
);

final httpClientProvider = Provider<http.Client>((ref) {
  // مهلة الاتصال لحالها (مو الرد كله): لو الجوال ما قدر يوصل للسيرفر خلال 20 ثانية
  // نعتبرها محاولة فاشلة ونعيد، بدل ما نعلق.
  final c = IOClient(HttpClient()
    ..connectionTimeout = const Duration(seconds: 20)
    ..idleTimeout = const Duration(seconds: 30));
  ref.onDispose(c.close);
  return c;
});

final geminiClientProvider = Provider<GeminiClient>((ref) => GeminiClient(ref.watch(httpClientProvider)));

final claudeClientProvider = Provider<ClaudeClient>((ref) => ClaudeClient(ref.watch(httpClientProvider)));

final openAiClientProvider = Provider<OpenAiClient>((ref) => OpenAiClient(ref.watch(httpClientProvider)));

PaidChatClient _paidClient(Ref ref, AiProvider p) =>
    p == AiProvider.claude ? ref.read(claudeClientProvider) : ref.read(openAiClientProvider);

/// كم نستنى قبل كل إعادة محاولة تلقائية (عدد العناصر = عدد الإعادات).
/// المحاولة الأولى + إعادتين = 3 محاولات قبل ما نطلع رسالة الخطأ.
final retryDelaysProvider = Provider<List<Duration>>((ref) => const [Duration(seconds: 2), Duration(seconds: 5)]);

final systemPromptProvider = FutureProvider<SystemPrompt>((ref) => SystemPrompt.load(rootBundle));

/// المفاتيح المحفوظة لكل جهة (فاضي = ما انضاف ولا مفتاح).
class ApiKeysController extends AsyncNotifier<Map<AiProvider, String>> {
  @override
  Future<Map<AiProvider, String>> build() => ref.read(apiKeyStoreProvider).readAll();

  Future<void> save(String key, [AiProvider provider = AiProvider.gemini]) async {
    await ref.read(apiKeyStoreProvider).write(key, provider);
    state = AsyncData({...?state.value, provider: ApiKeyStore.clean(key)});
  }

  Future<void> remove([AiProvider provider = AiProvider.gemini]) async {
    await ref.read(apiKeyStoreProvider).delete(provider);
    state = AsyncData({...?state.value}..remove(provider));
  }
}

final apiKeysProvider = AsyncNotifierProvider<ApiKeysController, Map<AiProvider, String>>(ApiKeysController.new);

// ---------------- اختبار المفتاح ----------------

/// نتيجة «اختبر المفتاح».
enum KeyCheck { ok, invalid, keyType, offline, region, noCredit, error }

/// يختبر المفتاح بقائمة النماذج (ما تستهلك حصة ولا رصيد)، ولو صح يحفظه
/// ويحدّث اسم النموذج لأحدث واحد مناسب عند هالجهة.
Future<KeyCheck> checkAndSaveKey(WidgetRef ref, String key, [AiProvider provider = AiProvider.gemini]) async {
  try {
    final store = ref.read(modelRouterStoreProvider);
    switch (provider) {
      case AiProvider.gemini:
        final latest = ModelRouterState.pickLatest(await ref.read(geminiClientProvider).listModels(key));
        await store.save(store.load().withModels(flash: latest.flash, lite: latest.lite));
      case AiProvider.claude:
        final m = ClaudeClient.pickModel(await ref.read(claudeClientProvider).listModels(key));
        await store.save(store.load().withModels(claude: m));
      case AiProvider.openai:
        final m = OpenAiClient.pickModel(await ref.read(openAiClientProvider).listModels(key));
        await store.save(store.load().withModels(openai: m));
    }
    await ref.read(apiKeysProvider.notifier).save(key, provider);
    return KeyCheck.ok;
  } on NoCreditFailure {
    return KeyCheck.noCredit;
  } on InvalidKeyFailure {
    return KeyCheck.invalid;
  } on KeyTypeFailure {
    return KeyCheck.keyType;
  } on OfflineFailure {
    return KeyCheck.offline;
  } on RegionFailure {
    return KeyCheck.region;
  } on GeminiFailure {
    return KeyCheck.error;
  }
}

// ---------------- السياق والمحادثة ----------------

/// سياق الدرس الحالي اللي يُرسل لمعيار: الدرس، والتمرين (إن وُجد)، وإجابة المتعلّم.
@immutable
class AssistantContext {
  const AssistantContext({this.lessonId, this.exerciseIndex, this.userAnswer});

  final String? lessonId;
  final int? exerciseIndex;
  final String? userAnswer;

  static const none = AssistantContext();

  bool get hasLesson => lessonId != null;

  @override
  bool operator ==(Object other) =>
      other is AssistantContext &&
      other.lessonId == lessonId &&
      other.exerciseIndex == exerciseIndex &&
      other.userAnswer == userAnswer;

  @override
  int get hashCode => Object.hash(lessonId, exerciseIndex, userAnswer);
}

enum ChatRole { user, meyar, note }

@immutable
class ChatMessage {
  const ChatMessage(this.role, this.text);
  final ChatRole role;
  final String text;
}

/// مشكلة تمنع الرد، وكل وحدة لها بطاقة في الشاشة.
enum AssistantIssue { offline, weak, limit, minute, invalidKey, region, noCredit, server, empty }

@immutable
class AssistantState {
  const AssistantState({
    this.context = AssistantContext.none,
    this.messages = const [],
    this.thinking = false,
    this.issue,
    this.tier = ModelTier.flash,
    this.provider = AiProvider.gemini,
    this.partial = '',
    this.attempt = 1,
  });

  final AssistantContext context;
  final List<ChatMessage> messages;
  final bool thinking;
  final AssistantIssue? issue;

  /// آخر طبقة ردّت (للعنوان: Gemini Flash أو Flash-Lite).
  final ModelTier tier;

  /// آخر جهة ردّت (للعنوان: Gemini أو Claude أو ChatGPT).
  final AiProvider provider;

  /// الرد وهو يوصل (البث). فاضي = لسا ما وصل شي.
  final String partial;

  /// رقم المحاولة الحالية (أكثر من 1 = النت ضعيف ونعيد تلقائياً).
  final int attempt;

  AssistantState copyWith({
    AssistantContext? context,
    List<ChatMessage>? messages,
    bool? thinking,
    AssistantIssue? issue,
    bool clearIssue = false,
    ModelTier? tier,
    AiProvider? provider,
    String? partial,
    int? attempt,
  }) =>
      AssistantState(
        context: context ?? this.context,
        messages: messages ?? this.messages,
        thinking: thinking ?? this.thinking,
        issue: clearIssue ? null : (issue ?? this.issue),
        tier: tier ?? this.tier,
        provider: provider ?? this.provider,
        partial: partial ?? this.partial,
        attempt: attempt ?? this.attempt,
      );
}

/// نصوص سريعة تحت المحادثة.
abstract final class AssistantPrompts {
  static const anotherHint = 'عطني تلميح ثاني';
  static const realLife = 'اشرح بمثال من الحياة';
  static const whereWrong = 'وين غلطي؟';
  static const firstHint = 'عطني تلميح واحد للخطوة الجاية، بدون الحل.';
}

class AssistantController extends Notifier<AssistantState> {
  /// كم رسالة نرسل من المحادثة (توفير للحصة المجانية).
  static const historyLimit = 10;

  /// ردود معيار القديمة نقصّها لهالطول في الطلب (الأخير يروح كامل): طلب أصغر
  /// = يوصل أسرع على النت الضعيف، والنموذج يكفيه أول الكلام عشان يفهم السياق.
  static const oldReplyLimit = 600;

  /// عدد المحاولات الكلي = 1 + عدد فترات الانتظار.
  int get maxAttempts => ref.read(retryDelaysProvider).length + 1;

  @override
  AssistantState build() => AssistantState(messages: [ChatMessage(ChatRole.meyar, _greeting(AssistantContext.none))]);

  /// يغيّر سياق المحادثة. سياق جديد ← محادثة جديدة بترحيب يناسبه.
  void setContext(AssistantContext ctx, {bool autoHint = false}) {
    if (ctx != state.context || state.messages.isEmpty) {
      state = AssistantState(context: ctx, messages: [ChatMessage(ChatRole.meyar, _greeting(ctx))], tier: state.tier, provider: state.provider);
    }
    if (autoHint && !state.thinking) send(AssistantPrompts.firstHint);
  }

  void clearContext() => setContext(AssistantContext.none);

  String _greeting(AssistantContext ctx) {
    final content = ref.read(contentProvider).value;
    final lesson = ctx.lessonId == null ? null : content?.lesson(ctx.lessonId!);
    if (lesson == null) {
      return 'هلا! أنا معيار. افتح أي درس واضغط عليّ عشان أساعدك فيه، أو اسألني هنا عن أي شي في الرياضيات.';
    }
    final i = ctx.exerciseIndex;
    if (i != null && i < lesson.exercises.length) {
      return 'هلا! أنا معيار. أشوفك في تمرين ${lesson.exercises[i].q} وش اللي محيّرك فيه؟';
    }
    return 'هلا! أنا معيار. أشوفك في درس «${lesson.titleAr}». وش اللي محيّرك فيه؟';
  }

  /// يعيد آخر سؤال بعد مشكلة (نت، دقيقة...).
  Future<void> retry() async {
    final lastUser = state.messages.lastWhere((m) => m.role == ChatRole.user, orElse: () => const ChatMessage(ChatRole.user, ''));
    if (lastUser.text.isEmpty) {
      state = state.copyWith(clearIssue: true);
      return;
    }
    await _ask();
  }

  Future<void> send(String text) async {
    final t = text.trim();
    if (t.isEmpty || state.thinking) return;
    state = state.copyWith(messages: [...state.messages, ChatMessage(ChatRole.user, t)], clearIssue: true);
    await _ask();
  }

  Future<void> _ask() async {
    final keys = await ref.read(apiKeysProvider.future);
    if (keys.isEmpty) {
      state = state.copyWith(issue: AssistantIssue.invalidKey);
      return;
    }
    state = state.copyWith(thinking: true, clearIssue: true, partial: '', attempt: 1);
    final ctx = state.context;
    try {
      final content = await ref.read(contentProvider.future);
      final prompt = await ref.read(systemPromptProvider.future);
      final lesson = ctx.lessonId == null ? null : content.lesson(ctx.lessonId!);
      final exercise = (lesson != null && ctx.exerciseIndex != null && ctx.exerciseIndex! < lesson.exercises.length)
          ? lesson.exercises[ctx.exerciseIndex!]
          : null;
      final system = prompt.fill(lesson: lesson, exercise: exercise, userAnswer: ctx.userAnswer);
      final history = _history();
      final delays = ref.read(retryDelaysProvider);
      void onPartial(String t) {
        if (state.context == ctx && state.thinking) state = state.copyWith(partial: cleanReply(t));
      }

      // النت الضعيف: نعيد تلقائياً مع انتظار متزايد قبل ما نطلع رسالة الخطأ.
      // السؤال نفسه محفوظ في المحادثة، فما يضيع شي لو فشلت كل المحاولات.
      ({String reply, AiProvider provider, ModelTier tier, List<String> notes}) r;
      for (var attempt = 1;; attempt++) {
        try {
          r = await _generateAcrossProviders(keys, system, history, onPartial);
          break;
        } on GeminiFailure catch (f) {
          if (state.context != ctx) return;
          if (attempt > delays.length || !_transient(f)) rethrow;
          debugPrint('معيار: محاولة $attempt فشلت ($f)، نعيد بعد ${delays[attempt - 1].inSeconds} ث');
          state = state.copyWith(attempt: attempt + 1, partial: '');
          await Future<void>.delayed(delays[attempt - 1]);
          if (state.context != ctx) return;
        }
      }
      if (state.context != ctx) return; // تغيّر السياق وهو يفكّر
      state = state.copyWith(
        thinking: false,
        partial: '',
        attempt: 1,
        tier: r.tier,
        provider: r.provider,
        messages: [
          ...state.messages,
          for (final n in r.notes) ChatMessage(ChatRole.note, n),
          ChatMessage(ChatRole.meyar, cleanReply(r.reply)),
        ],
      );
    } on GeminiFailure catch (f) {
      if (state.context != ctx) return;
      state = state.copyWith(thinking: false, partial: '', attempt: 1, issue: _issueOf(f));
    } catch (e) {
      debugPrint('معيار: خطأ غير متوقع $e');
      state = state.copyWith(thinking: false, partial: '', attempt: 1, issue: AssistantIssue.server);
    }
  }

  /// مشاكل مؤقتة تستاهل إعادة تلقائية: النت (مقطوع أو ضعيف) أو خلل مؤقت في السيرفر.
  static bool _transient(GeminiFailure f) =>
      f is OfflineFailure || (f is ServerFailure && (f.status == 0 || f.status >= 500 || f.status == 408));

  /// المحادثة بصيغة Gemini: آخر [historyLimit] رسالة، وتبدأ برسالة من المتعلّم.
  List<GeminiMessage> _history() {
    final msgs = [
      for (final m in state.messages)
        if (m.role != ChatRole.note) GeminiMessage(fromUser: m.role == ChatRole.user, text: m.text),
    ];
    var start = msgs.length > historyLimit ? msgs.length - historyLimit : 0;
    while (start < msgs.length && !msgs[start].fromUser) {
      start++;
    }
    final out = msgs.sublist(start);
    final lastModel = out.lastIndexWhere((m) => !m.fromUser);
    return [
      for (var i = 0; i < out.length; i++)
        if (!out[i].fromUser && i != lastModel && out[i].text.length > oldReplyLimit)
          GeminiMessage(fromUser: false, text: '${out[i].text.substring(0, oldReplyLimit)}…')
        else
          out[i],
    ];
  }

  /// Gemini أول (المجاني)، ولو خلصت حصته اليوم أو المفتاح ما اشتغل ننتقل لمفاتيح
  /// المتعلّم الثانية بالترتيب (Claude ثم ChatGPT). نفس السياق ونفس التعليمات.
  Future<({String reply, AiProvider provider, ModelTier tier, List<String> notes})> _generateAcrossProviders(
      Map<AiProvider, String> keys, String system, List<GeminiMessage> history,
      [void Function(String)? onPartial]) async {
    final order = [for (final p in AiProvider.values) if (keys.containsKey(p)) p];
    final notes = <String>[];
    GeminiFailure? last;
    for (var i = 0; i < order.length; i++) {
      final p = order[i];
      final hasNext = i < order.length - 1;
      try {
        if (p == AiProvider.gemini) {
          final (reply, tier, switched) = await _generateWithFallback(keys[p]!, system, history, onPartial);
          if (switched) notes.add('خلص حد Gemini Flash اليوم، فانتقلنا لـ Flash-Lite.');
          return (reply: reply, provider: p, tier: tier, notes: notes);
        }
        final model = _paidModel(p);
        final reply = await _paidClient(ref, p).generate(
          key: keys[p]!,
          model: model,
          systemInstruction: system,
          messages: history,
        );
        return (reply: reply, provider: p, tier: ModelTier.flash, notes: notes);
      } on GeminiFailure catch (f) {
        last = f;
        // ننتقل للجهة الجاية بس لما المشكلة في هالجهة نفسها (حد، مفتاح، رصيد، منطقة).
        final movable = f is DailyQuotaFailure ||
            f is InvalidKeyFailure ||
            f is KeyTypeFailure ||
            f is RegionFailure ||
            f is NoCreditFailure ||
            (f is ModelGoneFailure && p != AiProvider.gemini);
        if (!hasNext || !movable) rethrow;
        final next = order[i + 1].label;
        notes.add(p == AiProvider.gemini && f is DailyQuotaFailure
            ? 'خلص حد Gemini المجاني اليوم، فانتقلنا لمفتاحك في $next.'
            : 'مفتاح ${p.label} ما اشتغل هالمرة، فانتقلنا لـ $next.');
      }
    }
    throw last ?? const InvalidKeyFailure('ما فيه مفتاح');
  }

  String _paidModel(AiProvider p) {
    final routes = ref.read(modelRouterStoreProvider).load();
    return p == AiProvider.claude ? routes.claudeModel : routes.openaiModel;
  }

  /// Flash أول، ولو خلصت حصته اليومية (429) نعلّمه ونعيد نفس الطلب على Flash-Lite.
  /// يوم جديد بتوقيت حصة Google ← Flash يرجع تلقائياً.
  Future<(String, ModelTier, bool)> _generateWithFallback(
      String key, String system, List<GeminiMessage> history, [void Function(String)? onPartial]) async {
    final store = ref.read(modelRouterStoreProvider);
    final client = ref.read(geminiClientProvider);
    final today = ModelRouterState.quotaDay(ref.read(clockProvider)());
    var routes = store.load();
    var switched = false;
    var refreshedModels = false;
    GeminiFailure? last;

    final tiers = routes.available(today);
    if (tiers.isEmpty) throw const DailyQuotaFailure('الاثنين خلصوا اليوم');
    for (var ti = 0; ti < tiers.length; ti++) {
      final tier = tiers[ti];
      try {
        final reply = await client.generate(
          key: key,
          model: routes.modelOf(tier),
          systemInstruction: system,
          messages: history,
          onPartial: onPartial,
        );
        return (reply, tier, switched);
      } on DailyQuotaFailure catch (f) {
        last = f;
        routes = routes.markExhausted(tier, today);
        await store.save(routes);
        if (tier == ModelTier.flash) switched = true;
      } on ModelGoneFailure catch (f) {
        // النموذج انشال: نسأل عن أحدث الأسماء مرة وحدة ونعيد نفس الطبقة.
        last = f;
        if (!refreshedModels) {
          refreshedModels = true;
          final latest = ModelRouterState.pickLatest(await client.listModels(key));
          final updated = routes.withModels(flash: latest.flash, lite: latest.lite);
          if (updated.modelOf(tier) != routes.modelOf(tier)) {
            routes = updated;
            await store.save(routes);
            ti--;
            continue;
          }
        }
      } on ServerFailure catch (f) {
        // Flash مشغول (5xx): نجرّب Lite لهذا الطلب بدون ما نعلّم شي.
        last = f;
      }
    }
    throw last is DailyQuotaFailure || last == null ? const DailyQuotaFailure('الاثنين خلصوا اليوم') : last;
  }

  static AssistantIssue _issueOf(GeminiFailure f) => switch (f) {
        WeakNetworkFailure() => AssistantIssue.weak,
        OfflineFailure() => AssistantIssue.offline,
        DailyQuotaFailure() => AssistantIssue.limit,
        MinuteQuotaFailure() => AssistantIssue.minute,
        InvalidKeyFailure() || KeyTypeFailure() => AssistantIssue.invalidKey,
        RegionFailure() => AssistantIssue.region,
        NoCreditFailure() => AssistantIssue.noCredit,
        EmptyReplyFailure() => AssistantIssue.empty,
        ModelGoneFailure() || ServerFailure() => AssistantIssue.server,
      };

  /// ردود Gemini فيها أحياناً Markdown بسيط: نشيل النجوم ونخلي النقاط.
  static String cleanReply(String text) => text
      .replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => m[1]!)
      .replaceAll(RegExp(r'^\s*[*-]\s+', multiLine: true), '• ')
      .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

final assistantProvider = NotifierProvider<AssistantController, AssistantState>(AssistantController.new);
