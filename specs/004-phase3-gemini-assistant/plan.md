# Implementation Plan: المرحلة 3 — المساعد الذكي معيار

**Spec**: [spec.md](./spec.md) | **Date**: 2026-12-06

## Structure
```
lib/assistant/
├── api_key_store.dart       # flutter_secure_storage (+ نسخة في الذاكرة للاختبارات)
├── gemini_client.dart       # REST: generateContent + models.list، وتصنيف الأخطاء
├── model_router.dart        # Flash ← Flash-Lite، يوم المحيط الهادي، اختيار أحدث نموذج
├── system_prompt.dart       # يقرأ تعليمات النظام من README المحتوى ويعبّيها
├── assistant_context.dart   # سياق الدرس الحالي (درس + تمرين + إجابة)
└── assistant_controller.dart# حالة المحادثة (Riverpod)
lib/features/assistant/
├── assistant_screen.dart    # المحادثة + حالات: بدون مفتاح، يفكّر، بدون نت، خلص الحد
└── key_guide_screen.dart    # الشاشة الإرشادية للمفتاح
```

## Constitution Check
| المبدأ | الحالة | كيف |
|---|---|---|
| V أوفلاين | ✅ | المساعد بس يحتاج نت، وأخطاء الشبكة رسالة واضحة |
| VI المفتاح والنماذج | ✅ | secure storage، Flash ← Flash-Lite، الأسماء مراجعة + اكتشاف تلقائي، سياق الدرس فقط، التعليمات من دليل المحتوى |
| VII معيار وجه المساعد | ✅ | صورة معيار في الرأس والفقاعات، «يفكّر» وقت الانتظار |
| IX الأسلوب | ✅ | نصوص التصميم المعتمد |

## قرارات
1. **REST بدل SDK**: حزمة `google_generative_ai` متوقفة، وREST طلب واحد بسيط، وأسهل نختبره بـ `MockClient`.
2. **التعليمات من README**: نقرأ أول كتلة كود بعد «تعليمات النظام للمساعد:» من `assets/content/README.md` (مسجّل كـ asset). مصدر واحد، واختبار يتأكد إن الحقول الخمسة موجودة.
3. **التبديل**: `ModelRouter` يحفظ «Flash خلص اليوم» بيوم المحيط الهادي (UTC-8) في shared_preferences. 429 فيه `PerDay` أو بدون تفصيل ← يومي؛ فيه `PerMinute` ← استنى دقيقة.
4. **المحادثة** في الذاكرة بس (ما تنحفظ)، وتبدأ من جديد لما يتغيّر الدرس. نرسل آخر 12 رسالة بحد أقصى عشان نوفّر الحصة.
5. **اختبار المفتاح** بـ `models.list` (ما يستهلك حصة التوليد) ومنه نختار النماذج.
6. **أندرويد**: إذن `INTERNET` في الـ manifest الرئيسي، و`<queries>` لفتح روابط https.
