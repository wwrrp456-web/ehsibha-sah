# Tasks: المرحلة 3 — المساعد الذكي معيار

**Input**: [spec.md](./spec.md)، [plan.md](./plan.md). النموذج بين قوسين.

## الأساس (Opus: ربط Gemini)
- [x] T001 الحزم: `flutter_secure_storage`، `http`، `url_launcher`؛ إذن INTERNET و queries
- [x] T002 `ApiKeyStore` + `GeminiClient` (generateContent، models.list، تصنيف: مفتاح غلط، حد يومي/دقيقة، بدون نت، نموذج انشال)
- [x] T003 `ModelRouter` (Flash ← Flash-Lite، رجوع يومي، اختيار أحدث نموذج)
- [x] T004 `SystemPrompt` من README + `AssistantContext`
- [x] T005 `AssistantController` (إرسال، إعادة، اقتراحات، الحالات)

## الشاشات (Sonnet)
- [x] T006 `KeyGuideScreen` (3 خطوات، لصق، اختبار، حفظ، حذف)
- [x] T007 `AssistantScreen` في تبويب معيار + من الدرس والتمارين، بالحالات الأربع
- [x] T008 الإعدادات: صف «مفتاح Gemini» حقيقي بدل «قريباً»
- [x] T009 التمارين: زر «اسأل معيار خطوة بخطوة» بعد أول خطأ

## الاختبارات (Opus)
- [x] T010 العميل والتبديل بـ MockClient (429 يومي ← Lite، الاثنين ← رسالة الحد، بدون نت، مفتاح غلط)
- [x] T011 تعليمات النظام تتعبّى بسياق الدرس فقط
- [x] T012 ودجت: بدون مفتاح ← الشاشة الإرشادية؛ مع مفتاح ← رد معيار يظهر
