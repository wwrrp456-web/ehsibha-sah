// قراءة آمنة لحقول JSON: لو حقل ناقص أو نوعه غلط نرمي FormatException
// فيها مسار الحقل، عشان أي خطأ في المحتوى ينكشف في الاختبارات وقت التطوير.

typedef Json = Map<String, dynamic>;

class ContentFormatException extends FormatException {
  ContentFormatException(String path, String problem) : super('$path: $problem');
}

T req<T>(Json json, String key, String path) {
  if (!json.containsKey(key)) throw ContentFormatException('$path.$key', 'الحقل ناقص');
  final v = json[key];
  if (v is! T) {
    throw ContentFormatException('$path.$key', 'المتوقع $T ولقينا ${v.runtimeType}');
  }
  return v;
}

String reqString(Json json, String key, String path) {
  final v = req<String>(json, key, path);
  if (v.trim().isEmpty) throw ContentFormatException('$path.$key', 'نص فاضي');
  return v;
}

List<String> reqStringList(Json json, String key, String path) {
  final list = req<List<dynamic>>(json, key, path);
  return [
    for (var i = 0; i < list.length; i++)
      if (list[i] is String) list[i] as String else throw ContentFormatException('$path.$key[$i]', 'المتوقع نص'),
  ];
}

List<T> reqObjectList<T>(Json json, String key, String path, T Function(Json, String) parse) {
  final list = req<List<dynamic>>(json, key, path);
  return [
    for (var i = 0; i < list.length; i++)
      if (list[i] is Map<String, dynamic>)
        parse(list[i] as Json, '$path.$key[$i]')
      else
        throw ContentFormatException('$path.$key[$i]', 'المتوقع object'),
  ];
}
