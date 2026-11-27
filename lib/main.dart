import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/demo_threads_opportunity_provider.dart';
import 'data/local_storage_repository.dart';
import 'l10n/app_localizations.dart';
import 'state/app_controller.dart';
import 'theme/app_theme.dart';
import 'ui/screens/home_shell.dart';
import 'ui/screens/onboarding_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController(
    provider: DemoThreadsOpportunityProvider(),
    storage: SharedPreferencesStorageRepository(),
  );
  controller.initialize();
  runApp(ThreadRadarApp(controller: controller));
}

class ThreadRadarApp extends StatelessWidget {
  const ThreadRadarApp({
    super.key,
    required this.controller,
  });

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'ThreadRadar',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          locale: controller.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: !controller.isInitialized
              ? const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                )
              : controller.onboardingCompleted
                  ? HomeShell(controller: controller)
                  : OnboardingScreen(
                      initialProfile: controller.profiles.isNotEmpty
                          ? controller.profiles.first
                          : null,
                      onComplete: controller.completeOnboarding,
                    ),
        );
      },
    );
  }
}
