import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'features/rendering/data/render_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RenderService.cleanTemporaryFiles();
  runApp(const ProviderScope(child: StoryClipApp()));
}
