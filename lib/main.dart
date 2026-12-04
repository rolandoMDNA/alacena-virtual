import 'package:material_ui/material_ui.dart';

import 'data/storage_repository.dart';
import 'state/pantry_controller.dart';
import 'theme/app_theme.dart';
import 'ui/home_shell.dart';
import 'ui/screens/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = PantryController(
    storage: SecureEncryptedStorageRepository(),
  );
  await controller.initialize();
  runApp(AlacenaVirtualApp(controller: controller));
}

class AlacenaVirtualApp extends StatelessWidget {
  const AlacenaVirtualApp({
    super.key,
    required this.controller,
  });

  final PantryController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Alacena Virtual',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.deepBlueDarkTheme(),
          themeMode: controller.themeMode,
          home: !controller.isLoaded
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : (!controller.hasCompletedOnboarding
                  ? OnboardingScreen(controller: controller)
                  : HomeShell(controller: controller)),
        );
      },
    );
  }
}
