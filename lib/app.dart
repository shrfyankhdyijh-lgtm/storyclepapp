import 'package:material_ui/material_ui.dart';

import 'core/localization/strings_fa.dart';
import 'core/theme/app_theme.dart';
import 'features/templates/domain/template.dart';
import 'navigation/app_routes.dart';
import 'screens/home/home_screen.dart';
import 'screens/templates/template_detail_screen.dart';

class StoryClipApp extends StatelessWidget {
  const StoryClipApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: FaStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      initialRoute: AppRoutes.home,
      routes: {AppRoutes.home: (_) => const HomeScreen()},
      onGenerateRoute: (settings) {
        if (settings.name == AppRoutes.templateDetail &&
            settings.arguments is Template) {
          return MaterialPageRoute<void>(
            builder: (_) =>
                TemplateDetailScreen(template: settings.arguments! as Template),
          );
        }
        return null;
      },
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
