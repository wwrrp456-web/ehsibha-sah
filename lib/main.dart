import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'assistant/api_key_store.dart';
import 'assistant/assistant_controller.dart';
import 'assistant/model_router.dart';
import 'features/shell/app_shell.dart';
import 'platform/backup_files.dart';
import 'platform/reminder_service.dart';
import 'platform/sound_service.dart';
import 'progress/progress_controller.dart';
import 'progress/progress_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await SharedPrefsProgressStore.open();
  final models = await SharedPrefsModelRouterStore.open();
  final reminders = LocalNotificationsReminderService();
  // نعيد جدولة التذكير مع كل تشغيل (آمن: يستبدل الموجود).
  final minutes = store.loadSettings().reminderMinutes;
  if (minutes != null) {
    reminders.schedule(minutes).catchError((Object e) => debugPrint('تعذّرت جدولة التذكير: $e'));
  }
  runApp(
    ProviderScope(
      overrides: [
        progressStoreProvider.overrideWithValue(store),
        // مفتاح Gemini مشفّر في Android Keystore (الدستور VI).
        apiKeyStoreProvider.overrideWithValue(SecureApiKeyStore()),
        modelRouterStoreProvider.overrideWithValue(models),
        autoOpenPlacementProvider.overrideWithValue(true),
        rawSoundServiceProvider.overrideWithValue(AudioPlayersSoundService()),
        reminderServiceProvider.overrideWithValue(reminders),
        backupFilesProvider.overrideWithValue(PlatformBackupFiles()),
      ],
      child: const EhsibhaApp(),
    ),
  );
}
