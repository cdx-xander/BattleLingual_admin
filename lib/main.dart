import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/constants/app_colors.dart';
import 'core/services/admin_portal_service.dart';
import 'features/admin/screens/admin_auth_screen.dart';
import 'features/admin/screens/admin_dashboard_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await AdminPortalService.instance.initialize();
  runApp(BattleLingualAdminApp(service: AdminPortalService.instance));
}

class BattleLingualAdminApp extends StatelessWidget {
  final AdminPortalService service;

  const BattleLingualAdminApp({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BattleLingual Admin & Staff Portal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: AppColors.backgroundDark,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.accentGold,
          secondary: AppColors.highlightCyan,
          surface: AppColors.backgroundDark,
          error: AppColors.error,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.backgroundDark.withValues(alpha: 0.72),
          labelStyle: const TextStyle(color: AppColors.textSecondary),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: AppColors.accentGold.withValues(alpha: 0.35),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(
              color: AppColors.accentGold,
              width: 1.6,
            ),
          ),
        ),
      ),
      home: ListenableBuilder(
        listenable: service,
        builder: (context, _) {
          if (!service.isApprovedStaffOrAdmin) {
            return AdminAuthScreen(service: service);
          }
          return AdminDashboardScreen(service: service);
        },
      ),
    );
  }
}
