
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'welcome_page.dart';
import 'notification_service.dart';
import 'app_language.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize Notifications
  try {
    await NotificationService.init();
  } catch (e) {
    debugPrint('Notification initialization error: $e');
  }

  // Load Saved Language
  try {
    await AppLang.loadSavedLanguage();
  } catch (e) {
    debugPrint('Language loading error: $e');
  }

  // Run Application
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLang.current,
      builder: (context, lang, _) {
        return MaterialApp(
          title: 'Smart Bite',
          debugShowCheckedModeBanner: false,

          // App Theme
          theme: ThemeData(
            primaryColor: const Color(0xFF7A232E),
            scaffoldBackgroundColor: const Color(0xFFFAF9F9),
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF7A232E),
            ),
            useMaterial3: true,
          ),

          // Starting Page
          home: const WelcomePage(),
        );
      },
    );
  }
}
