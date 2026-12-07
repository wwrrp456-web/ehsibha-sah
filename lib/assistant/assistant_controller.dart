import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../progress/progress_controller.dart';
import 'api_key_store.dart';
import 'gemini_client.dart';
import 'model_router.dart';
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
  final c = http.Client();
  ref.onDispose(c.close);
  return c;
});

final geminiClientProvider = Provider<GeminiClient>((ref) => GeminiClient(ref.watch(httpClientProvider)));

final systemPromptProvider = FutureProvider<SystemPrompt>((ref) => SystemPrompt.load(rootBundle));

/// مفتاح Gemini الحالي (null = ما انضاف).
class ApiKeyController extends AsyncNotifier<String?> {
  @override
  Future<String?> build() => ref.read(apiKeyStoreProvider).read();

  Future<void> save(String key) async {
    await ref.read(apiKeyStoreProvider).write(key);
    state = AsyncData(key.trim());
  }

  Future<void> remove() async {
    await ref.read(apiKeyStoreProvider).delete();
    state = const AsyncData(null);
  }
}

final apiKeyProvider = AsyncNotifierProvider<ApiKeyController, String?>(ApiKeyController.new);

// ---------------- اختبار المفتاح ----------------

/// نتيجة «اختبر المفتاح».
enum KeyCheck { ok, invalid, keyType, offline, region, error }

/// يختبر المفتاح بـ models.list (ما يستهلك حصة التوليد)، ولو صح يحفظه
/// ويحدّث أسماء النماذج لأحدث Flash وFlash-Lite.
Future<KeyCheck> checkAndSaveKey(WidgetRef ref, String key) async {
  try {
    final models = await ref.read(geminiClientProvider).listModels(key);
    final latest = ModelRouterState.pickLatest(models);
    final store = ref.read(modelRouterStoreProvider);
    await store.save(store.load().withModels(flash: latest.flash, lite: latest.lite));
    await ref.read(apiKeyProvider.notifier).save(key);
    return KeyCheck.ok;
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
enum AssistantIssue { offline, limit, minute, invalidKey, region, server, empty }

@immutable
class AssistantState {
  const AssistantState({
    this.context = AssistantContext.none,
    this.messages = const [],
    this.thinking = false,
    this.issue,
    this.tier = ModelTier.flash,
  });

  final AssistantContext context;
  final List<ChatMessage> messages;
  final bool thinking;
  final AssistantIssue? issue;

  /// آخر طبقة ردّت (للعنوان: Gemini Flash أو Flash-Lite).
  final ModelTier tier;

  AssistantState copyWith({
    AssistantContext? context,
    List<ChatMessage>? messages,
    bool? thinking,
    AssistantIssue? issue,
    bool clearIssue = false,
    ModelTier? tier,
  }) =>
      AssistantState(
        context: context ?? this.context,
        messages: messages ?? this.messages,
        thinking: thinking ?? this.thinking,
        issue: clearIssue ? null : (issue ?? this.issue),
        tier: tier ?? this.tier,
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
  static const historyLimit = 12;

  @override
  AssistantState build() => AssistantState(messages: [ChatMessage(ChatRole.meyar, _greeting(AssistantContext.none))]);

  /// يغيّر سياق المحادثة. سياق جديد ← محادثة جديدة بترحيب يناسبه.
  void setContext(AssistantContext ctx, {bool autoHint = false}) {
    if (ctx != state.context || state.messages.isEmpty) {
      state = AssistantState(context: ctx, messages: [ChatMessage(ChatRole.meyar, _greeting(ctx))], tier: state.tier);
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
    final key = await ref.read(apiKeyProvider.future);
    if (key == null) {
      state = state.copyWith(issue: AssistantIssue.invalidKey);
      return;
    }
    state = state.copyWith(thinking: true, clearIssue: true);
    final ctx = state.context;
    try {
      final content = await ref.read(contentProvider.future);
      final prompt = await ref.read(systemPromptProvider.future);
      final lesson = ctx.lessonId == null ? null : content.lesson(ctx.lessonId!);
      final exercise = (lesson != null && ctx.exerciseIndex != null && ctx.exerciseIndex! < lesson.exercises.length)
          ? lesson.exercises[ctx.exerciseIndex!]
          : null;
      final system = prompt.fill(lesson: lesson, exercise: exercise, userAnswer: ctx.userAnswer);
      final (reply, tier, switched) = await _generateWithFallback(key, system, _history());
      if (state.context != ctx) return; // تغيّر السياق وهو يفكّر
      state = state.copyWith(
        thinking: false,
        tier: tier,
        messages: [
          ...state.messages,
          if (switched) const ChatMessage(ChatRole.note, 'خلص حد Gemini Flash اليوم، فانتقلنا لـ Flash-Lite.'),
          ChatMessage(ChatRole.meyar, cleanReply(reply)),
        ],
      );
    } on GeminiFailure catch (f) {
      if (state.context != ctx) return;
      state = state.copyWith(thinking: false, issue: _issueOf(f));
    } catch (e) {
      debugPrint('معيار: خطأ غير متوقع $e');
      state = state.copyWith(thinking: false, issue: AssistantIssue.server);
    }
  }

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
    return msgs.sublist(start);
  }

  /// Flash أول، ولو خلصت حصته اليومية (429) نعلّمه ونعيد نفس الطلب على Flash-Lite.
  /// يوم جديد بتوقيت حصة Google ← Flash يرجع تلقائياً.
  Future<(String, ModelTier, bool)> _generateWithFallback(
      String key, String system, List<GeminiMessage> history) async {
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
        OfflineFailure() => AssistantIssue.offline,
        DailyQuotaFailure() => AssistantIssue.limit,
        MinuteQuotaFailure() => AssistantIssue.minute,
        InvalidKeyFailure() || KeyTypeFailure() => AssistantIssue.invalidKey,
        RegionFailure() => AssistantIssue.region,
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
