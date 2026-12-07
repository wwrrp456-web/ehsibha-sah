import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'assistant/api_key_store.dart';
import 'assistant/assistant_controller.dart';
import 'assistant/model_router.dart';
import 'progress/progress_controller.dart';
import 'progress/progress_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await SharedPrefsProgressStore.open();
  final models = await SharedPrefsModelRouterStore.open();
  runApp(
    ProviderScope(
      overrides: [
        progressStoreProvider.overrideWithValue(store),
        // مفتاح Gemini مشفّر في Android Keystore (الدستور VI).
        apiKeyStoreProvider.overrideWithValue(SecureApiKeyStore()),
        modelRouterStoreProvider.overrideWithValue(models),
      ],
      child: const EhsibhaApp(),
    ),
  );
}
