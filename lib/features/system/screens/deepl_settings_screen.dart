import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/services/deepl_service.dart';
import '../../../core/widgets/admin_widgets.dart';

class DeepLSettingsScreen extends StatefulWidget {
  final AdminPortalService service;
  final VoidCallback? onBack;

  const DeepLSettingsScreen({
    super.key,
    required this.service,
    this.onBack,
  });

  @override
  State<DeepLSettingsScreen> createState() => _DeepLSettingsScreenState();
}

class _DeepLSettingsScreenState extends State<DeepLSettingsScreen> {
  late final TextEditingController _urlCtrl;
  late final TextEditingController _keyCtrl;
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.service.deeplEndpoint);
    _keyCtrl = TextEditingController(text: widget.service.deeplApiKeyOverride);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  void _save() {
    widget.service.configureDeepL(
      endpoint: _urlCtrl.text,
      apiKeyOverride: _keyCtrl.text,
    );
    showPortalNotice(context, message: 'DeepL relay settings updated.');
  }

  void _resetDefault() {
    setState(() {
      _urlCtrl.text = DeepLService.defaultRelayEndpoint;
      _keyCtrl.clear();
    });
    widget.service.configureDeepL(
      endpoint: DeepLService.defaultRelayEndpoint,
      apiKeyOverride: '',
    );
    showPortalNotice(
      context,
      message: 'DeepL relay settings reset to default.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminPageContainer(
      maxWidth: 760,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            title: 'DeepL Relay Settings',
            subtitle:
                'Configure the translation relay endpoint used when verifying vocabulary.',
            actions: [
              if (widget.onBack != null)
                AdminButton(
                  label: 'Back',
                  icon: Icons.arrow_back_rounded,
                  variant: AdminButtonVariant.outline,
                  compact: true,
                  onPressed: widget.onBack,
                ),
            ],
          ),
          const SizedBox(height: 18),
          const AdminNoticeBanner(
            icon: Icons.security_outlined,
            color: AppColors.highlightCyan,
            message:
                'For security, DeepL API keys stay in your relay server (dart run tool/deepl_relay.dart on port 8787) instead of Firebase Hosting JS. Override the relay URL below if deployed to Cloud Functions or Cloud Run.',
          ),
          const SizedBox(height: 16),
          AdminCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'DeepL Relay Endpoint URL',
                    hintText: DeepLService.defaultRelayEndpoint,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _keyCtrl,
                  obscureText: _obscureKey,
                  decoration: InputDecoration(
                    labelText:
                        'Optional DeepL Auth Key Override (leave blank if set in relay)',
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscureKey = !_obscureKey),
                      icon: Icon(
                        _obscureKey
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                        color: AppColors.adminTextSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.end,
                  children: [
                    AdminButton(
                      label: 'Reset to Default',
                      variant: AdminButtonVariant.outline,
                      onPressed: _resetDefault,
                    ),
                    AdminButton(
                      label: 'Save Settings',
                      icon: Icons.save_outlined,
                      variant: AdminButtonVariant.primary,
                      onPressed: _save,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
