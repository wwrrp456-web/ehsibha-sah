/// الجهات اللي يقدر معيار يشتغل معها. Gemini هو الأساسي والمجاني،
/// والباقي اختياري بمفتاح المتعلّم نفسه (مدفوع). الدستور VI (1.1.0).
enum AiProvider {
  gemini('Gemini', 'gemini_api_key'),
  claude('Claude', 'claude_api_key'),
  openai('ChatGPT', 'openai_api_key');

  const AiProvider(this.label, this.storageKey);

  /// الاسم اللي يشوفه المتعلّم.
  final String label;

  /// اسم الخانة في التخزين المشفّر (Gemini بقى على اسمه القديم عشان المفاتيح المحفوظة).
  final String storageKey;

  bool get isFree => this == AiProvider.gemini;

  /// يعرف الجهة من بداية المفتاح. null = ما عرفنا، والمتعلّم يختار بنفسه.
  /// الترتيب مهم: `sk-ant-` قبل `sk-`.
  static AiProvider? detect(String key) {
    final k = key.trim();
    if (k.startsWith('AIza') || k.startsWith('AQ.')) return AiProvider.gemini;
    if (k.startsWith('sk-ant-')) return AiProvider.claude;
    if (k.startsWith('sk-')) return AiProvider.openai;
    return null;
  }
}
