import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'progress/progress_controller.dart';
import 'progress/progress_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await SharedPrefsProgressStore.open();
  runApp(
    ProviderScope(
      overrides: [progressStoreProvider.overrideWithValue(store)],
      child: const EhsibhaApp(),
    ),
  );
}
