import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/widgets/admin_widgets.dart';
import '../../../core/widgets/brand_backdrop.dart';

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
      body: Stack(
        fit: StackFit.expand,
        children: [
          const BrandBackdrop(
            imagePath: 'assets/splash.png',
            topAlpha: 0.90,
            midAlpha: 0.86,
            bottomAlpha: 0.95,
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: AdminCard(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              'assets/game_logo.png',
                              height: 54,
                              fit: BoxFit.contain,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'BattleLingual Admin Portal',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.adminTextPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Sign in to manage Spanish curriculum, DeepL translations, staff roles, and player logs.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.adminTextSecondary,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Divider(),
                        const SizedBox(height: 20),
                        if (service.timedOutNotice) ...[
                          const AdminNoticeBanner(
                            icon: Icons.timer_off_outlined,
                            color: AppColors.accentAmber,
                            message:
                                'You were signed out automatically after 15 minutes of inactivity.',
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (_feedback != null) ...[
                          AdminNoticeBanner(
                            icon: _feedbackError
                                ? Icons.error_outline_rounded
                                : Icons.check_circle_outline_rounded,
                            color: _feedbackError
                                ? AppColors.error
                                : AppColors.success,
                            message: _feedback!,
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (user == null) ...[
                          const _RoleInfoRow(
                            icon: Icons.admin_panel_settings_outlined,
                            color: AppColors.accentGold,
                            title: 'Administrator',
                            detail:
                                'Approve staff accounts, manage roles, and inspect player sync logs.',
                          ),
                          const SizedBox(height: 10),
                          const _RoleInfoRow(
                            icon: Icons.translate_rounded,
                            color: AppColors.highlightCyan,
                            title: 'Approved Staff',
                            detail:
                                'Create topics, verify Spanish words with DeepL, and publish updates.',
                          ),
                          const SizedBox(height: 22),
                          _GoogleSignInButton(
                            loading: _submitting || service.isBusy,
                            onPressed: (_submitting || service.isBusy)
                                ? null
                                : _handleSignIn,
                          ),
                        ] else if (staff == null) ...[
                          _SignedInAccountTile(
                            name: user.displayName,
                            email: user.email,
                          ),
                          const SizedBox(height: 16),
                          if (!service.adminInitialized) ...[
                            const AdminNoticeBanner(
                              icon: Icons.admin_panel_settings_outlined,
                              color: AppColors.highlightCyan,
                              message:
                                  'No Administrator is registered yet. Activate the first Administrator account or request Staff access.',
                            ),
                            const SizedBox(height: 14),
                            AdminButton(
                              label: 'Activate First Administrator Account',
                              icon: Icons.verified_user_outlined,
                              variant: AdminButtonVariant.primary,
                              expanded: true,
                              loading: _submitting,
                              onPressed:
                                  _submitting ? null : _handleBootstrapAdmin,
                            ),
                            const SizedBox(height: 10),
                          ],
                          const Text(
                            'Staff members must request access below and wait for an Administrator to approve their account.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.adminTextSecondary,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                          AdminButton(
                            label: 'Request Staff Account Access',
                            icon: Icons.person_add_alt_1_outlined,
                            variant: AdminButtonVariant.secondary,
                            expanded: true,
                            loading: _submitting,
                            onPressed: _submitting ? null : _handleRequestStaff,
                          ),
                          const SizedBox(height: 10),
                          AdminButton(
                            label: 'Switch Google Account',
                            icon: Icons.logout_rounded,
                            variant: AdminButtonVariant.outline,
                            expanded: true,
                            onPressed: () => service.signOut(),
                          ),
                        ] else if (staff.isPending) ...[
                          _SignedInAccountTile(
                            name: user.displayName,
                            email: user.email,
                          ),
                          const SizedBox(height: 16),
                          const AdminNoticeBanner(
                            icon: Icons.hourglass_top_rounded,
                            color: AppColors.accentGold,
                            message:
                                'Your Staff request is awaiting Administrator approval. Keep this tab open — the portal unlocks automatically once approved.',
                          ),
                          const SizedBox(height: 16),
                          AdminButton(
                            label: 'Sign Out',
                            icon: Icons.logout_rounded,
                            variant: AdminButtonVariant.outline,
                            expanded: true,
                            onPressed: () => service.signOut(),
                          ),
                        ] else if (staff.isSuspended) ...[
                          _SignedInAccountTile(
                            name: user.displayName,
                            email: user.email,
                          ),
                          const SizedBox(height: 16),
                          const AdminNoticeBanner(
                            icon: Icons.block_rounded,
                            color: AppColors.error,
                            message:
                                'This account has been suspended by an Administrator. Contact your project Administrator to restore access.',
                          ),
                          const SizedBox(height: 16),
                          AdminButton(
                            label: 'Sign Out',
                            icon: Icons.logout_rounded,
                            variant: AdminButtonVariant.outline,
                            expanded: true,
                            onPressed: () => service.signOut(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleInfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String detail;

  const _RoleInfoRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.adminSurfaceAlt,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.adminBorder, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.adminTextPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: const TextStyle(
                    color: AppColors.adminTextSecondary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SignedInAccountTile extends StatelessWidget {
  final String name;
  final String email;

  const _SignedInAccountTile({required this.name, required this.email});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.adminSurfaceAlt,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.adminBorder, width: 1),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.account_circle_outlined,
            color: AppColors.highlightCyan,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: AppColors.adminTextPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  email,
                  style: const TextStyle(
                    color: AppColors.adminTextSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoogleSignInButton extends StatelessWidget {
  final bool loading;
  final VoidCallback? onPressed;

  const _GoogleSignInButton({required this.loading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.55 : 1.0,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.accentGold,
            borderRadius: BorderRadius.circular(8),
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Color(0xFF1B1406),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const GoogleBrandMark(size: 16),
                  ),
                const SizedBox(width: 10),
                const Text(
                  'Continue with Google',
                  style: TextStyle(
                    color: Color(0xFF1B1406),
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
