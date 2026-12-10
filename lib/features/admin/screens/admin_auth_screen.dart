import 'package:flutter/material.dart';

import '../../../core/components/app_painted_button.dart';
import '../../../core/components/app_painted_panel.dart';
import '../../../core/components/app_text.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/admin_portal_service.dart';

class AdminAuthScreen extends StatefulWidget {
  final AdminPortalService service;

  const AdminAuthScreen({super.key, required this.service});

  @override
  State<AdminAuthScreen> createState() => _AdminAuthScreenState();
}

class _AdminAuthScreenState extends State<AdminAuthScreen> {
  String? _feedback;
  bool _feedbackError = false;
  bool _submitting = false;

  Future<void> _handleSignIn() async {
    setState(() {
      _submitting = true;
      _feedback = null;
    });
    final res = await widget.service.signInWithGoogle();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (!res.success) {
        _feedback = res.message;
        _feedbackError = true;
      }
    });
  }

  Future<void> _handleBootstrapAdmin() async {
    setState(() {
      _submitting = true;
      _feedback = null;
    });
    final res = await widget.service.claimFirstAdmin();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _feedback = res.message;
      _feedbackError = !res.success;
    });
  }

  Future<void> _handleRequestStaff() async {
    setState(() {
      _submitting = true;
      _feedback = null;
    });
    final res = await widget.service.requestStaffAccess();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _feedback = res.message;
      _feedbackError = !res.success;
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final user = service.authUser;
    final staff = service.currentStaff;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.35),
            radius: 1.2,
            colors: [
              AppColors.backgroundMid,
              AppColors.backgroundDark,
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: AppPaintedPanel(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.accentGold,
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.shield_rounded,
                            color: AppColors.accentGold,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                text: 'BattleLingual Admin & Staff',
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.accentGold,
                              ),
                              SizedBox(height: 2),
                              AppText(
                                text:
                                    'Role-based Vocabulary Curation, DeepL Verification & Player Monitoring',
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (service.timedOutNotice) ...[
                      _BannerBox(
                        icon: Icons.timer_off_rounded,
                        color: AppColors.accentAmber,
                        text:
                            'You were signed out automatically after 15 minutes of inactivity.',
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_feedback != null) ...[
                      _BannerBox(
                        icon: _feedbackError
                            ? Icons.error_outline_rounded
                            : Icons.check_circle_outline_rounded,
                        color: _feedbackError
                            ? AppColors.error
                            : AppColors.success,
                        text: _feedback!,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (user == null) ...[
                      const AppText(
                        text:
                            'Sign in with your Google account to access the portal. Administrators approve Staff accounts, inspect player backup/restore/device transfer logs, and manage roles. Approved Staff curate and publish Spanish vocabulary verified with DeepL.',
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        height: 1.45,
                      ),
                      const SizedBox(height: 22),
                      AppPaintedButton(
                        height: 54,
                        backgroundColors: AppColors.paintedGoldBackgroundColor,
                        onPressed:
                            (_submitting || service.isBusy) ? null : _handleSignIn,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_submitting || service.isBusy)
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppColors.accentGold,
                                ),
                              )
                            else
                              const Icon(
                                Icons.login_rounded,
                                color: AppColors.accentGold,
                                size: 22,
                              ),
                            const SizedBox(width: 10),
                            const AppText(
                              text: 'Sign in with Google',
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ],
                        ),
                      ),
                    ] else if (staff == null) ...[
                      _AccountChip(email: user.email, name: user.displayName),
                      const SizedBox(height: 16),
                      if (!service.adminInitialized) ...[
                        _BannerBox(
                          icon: Icons.admin_panel_settings_rounded,
                          color: AppColors.highlightCyan,
                          text:
                              'No Administrator has been configured yet. If you are the portal owner, activate the first Administrator account now, or submit a Staff request instead.',
                        ),
                        const SizedBox(height: 16),
                        AppPaintedButton(
                          height: 52,
                          backgroundColors: AppColors.paintedGoldBackgroundColor,
                          onPressed: _submitting ? null : _handleBootstrapAdmin,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.verified_user_rounded,
                                color: AppColors.accentGold,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              AppText(
                                text: 'Activate First Administrator Account',
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      const AppText(
                        text:
                            'Staff members must request access and wait until the Administrator approves their account.',
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                      const SizedBox(height: 14),
                      AppPaintedButton(
                        height: 50,
                        onPressed: _submitting ? null : _handleRequestStaff,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.person_add_alt_1_rounded,
                              color: AppColors.highlightCyan,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            AppText(
                              text: 'Request Staff Account Access',
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () => service.signOut(),
                        icon: const Icon(
                          Icons.logout_rounded,
                          color: AppColors.textSecondary,
                          size: 18,
                        ),
                        label: const Text(
                          'Switch Google Account',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    ] else if (staff.isPending) ...[
                      _AccountChip(email: user.email, name: user.displayName),
                      const SizedBox(height: 16),
                      _BannerBox(
                        icon: Icons.hourglass_top_rounded,
                        color: AppColors.accentGold,
                        text:
                            'Your Staff request is pending Administrator approval. Keep this page open — once accepted by the Admin, the portal will unlock automatically.',
                      ),
                      const SizedBox(height: 18),
                      AppPaintedButton(
                        height: 46,
                        onPressed: () => service.signOut(),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.logout_rounded,
                              color: AppColors.textPrimary,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            AppText(
                              text: 'Sign Out',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ],
                        ),
                      ),
                    ] else if (staff.isSuspended) ...[
                      _AccountChip(email: user.email, name: user.displayName),
                      const SizedBox(height: 16),
                      const _BannerBox(
                        icon: Icons.block_rounded,
                        color: AppColors.error,
                        text:
                            'This account has been suspended by an Administrator. Contact your project Administrator to restore access.',
                      ),
                      const SizedBox(height: 18),
                      AppPaintedButton(
                        height: 46,
                        onPressed: () => service.signOut(),
                        child: const AppText(
                          text: 'Sign Out',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountChip extends StatelessWidget {
  final String email;
  final String name;

  const _AccountChip({required this.email, required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.backgroundDark.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.accentGold.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.account_circle_rounded,
            color: AppColors.highlightCyan,
            size: 28,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: name,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
                AppText(
                  text: email,
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _BannerBox({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: AppText(
              text: text,
              fontSize: 13,
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
