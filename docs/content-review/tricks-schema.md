# «صندوق الحيل»: `assets/tricks/tricks.json`

ملف منفصل عن المحتوى الأصلي. لا تعدّله يدوي: عدّل `tool/tricks/make_tricks.py` وشغّل
`python3 tool/tricks/make_tricks.py assets/tricks/tricks.json` (يرفض أي جواب أو مساواة غلط).

```
version, title, subtitle, intro
groups[]       {id: multiply|divide, title, term}
tricks[]
  id           t1..t12 (الترتيب = ترتيب العرض)
  group        multiply أو divide
  title        عنوان الحيلة (ممكن فيه معادلة)
  term         اختياري: المصطلح بالعربي (English)
  tagline      سطر يلخّص الحيلة
  saffour      جملة صفّور اللي يقدّم فيها
  why          شرح معيار: ليش تشتغل
  steps[]      المثال خطوة خطوة
  tip          «انتبه» أو طريقة ثانية
  covers_tables[]  الجداول اللي تتلوّن في «جدولك»
  covers_facts[]   حقائق بعينها [[a, b], ...]
  questions[3] {q, choices[4], answer_index, hint, explain}
```

قواعد: القسمة تنكتب «÷» (الـ «/» تنعرض كسر)، والطرح «-» (مو «−»)، والخيارات تتلخبط ببذرة ثابتة.
`t1` (التبديل) لها معنى في الكود: بعدها المقلوبة تنحسب وحدة في «باقي لك».
