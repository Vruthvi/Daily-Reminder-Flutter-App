import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'utils/app_colors.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/onboarding_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final notificationService = NotificationService();
  await notificationService.initialize();

  // Start optional keep-alive foreground service (Android only)
  final prefs = await SharedPreferences.getInstance();
  final keepAlive = prefs.getBool('keepAliveService') ?? false;
  if (keepAlive) {
    await notificationService.startKeepAliveService();
  }

  // Ensure notifications are scheduled at least once on app launch.
  final storage = StorageService();
  final reminders = await storage.getReminders();
  final habits = await storage.getHabits();
  await notificationService.scheduleAllReminderNotifications(
    reminders,
    forceReschedule: true,
  );
  await notificationService.scheduleAllHabitNotifications(
    habits,
    forceReschedule: true,
  );

  runApp(const DailyReminderApp());

  // Request permissions after UI is ready
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await notificationService.requestPermission();
  });
}

class DailyReminderApp extends StatelessWidget {
  const DailyReminderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daily Life Reminder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.accent,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
      ),
      home: FutureBuilder<bool>(
        future: _checkOnboardingStatus(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.data == true) {
            return const MainNavigationScreen();
          } else {
            return const OnboardingScreen();
          }
        },
      ),
      routes: {'/main': (context) => const MainNavigationScreen()},
    );
  }

  Future<bool> _checkOnboardingStatus() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('onboarding_completed') ?? false;
  }
}
