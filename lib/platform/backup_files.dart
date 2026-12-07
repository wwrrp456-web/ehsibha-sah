import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// مشاركة ملفات JSON واختيارها. يُستبدل في الاختبارات بنسخة وهمية.
abstract class BackupFiles {
  /// يفتح قائمة المشاركة بملف [fileName] (والمستخدم يحفظه في Google Drive أو غيره).
  Future<void> share(String fileName, String content, {String? subject});

  /// يخلّي المستخدم يختار ملف JSON ويرجّع نصه، أو null لو ألغى.
  Future<String?> pickText();
}

class PlatformBackupFiles implements BackupFiles {
  @override
  Future<void> share(String fileName, String content, {String? subject}) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(content, flush: true);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'application/json')],
      subject: subject,
      fileNameOverrides: [fileName],
    ));
  }

  @override
  Future<String?> pickText() async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty) return null;
    final bytes = await files.first.readAsBytes();
    return utf8.decode(bytes);
  }
}

class NoopBackupFiles implements BackupFiles {
  @override
  Future<void> share(String fileName, String content, {String? subject}) async {}
  @override
  Future<String?> pickText() async => null;
}

final backupFilesProvider = Provider<BackupFiles>((ref) => NoopBackupFiles());
