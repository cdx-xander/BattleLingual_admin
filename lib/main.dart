import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/constants/app_colors.dart';
import 'core/services/admin_portal_service.dart';
import 'features/auth/screens/admin_auth_screen.dart';
import 'features/portal/screens/admin_dashboard_screen.dart';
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
        scaffoldBackgroundColor: AppColors.adminBg,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.accentGold,
          secondary: AppColors.highlightCyan,
          surface: AppColors.adminSurface,
          error: AppColors.error,
          onPrimary: Color(0xFF1B1406),
          onSecondary: AppColors.adminBg,
          onSurface: AppColors.adminTextPrimary,
        ),
        dividerTheme: const DividerThemeData(
          color: AppColors.adminBorder,
          thickness: 1,
          space: 1,
        ),
        scrollbarTheme: ScrollbarThemeData(
          thumbColor: WidgetStatePropertyAll(
            AppColors.adminBorderStrong.withValues(alpha: 0.75),
          ),
          radius: const Radius.circular(6),
          thickness: const WidgetStatePropertyAll(6),
        ),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: AppColors.accentGold,
          selectionColor: Color(0x44F0BE4B),
          selectionHandleColor: AppColors.accentGold,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.adminSurfaceAlt,
          labelStyle: const TextStyle(
            color: AppColors.adminTextSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          floatingLabelStyle: const TextStyle(
            color: AppColors.accentGold,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          hintStyle: const TextStyle(
            color: AppColors.adminTextMuted,
            fontSize: 13,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
              color: AppColors.adminBorder,
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
              color: AppColors.accentGold,
              width: 1.5,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
              color: AppColors.error,
              width: 1.2,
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
