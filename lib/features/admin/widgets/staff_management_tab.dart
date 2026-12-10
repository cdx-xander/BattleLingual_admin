import 'package:flutter/material.dart';

import '../../../core/components/app_painted_button.dart';
import '../../../core/components/app_painted_panel.dart';
import '../../../core/components/app_text.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/admin_models.dart';
import '../../../core/services/admin_portal_service.dart';

class StaffManagementTab extends StatefulWidget {
  final AdminPortalService service;

  const StaffManagementTab({super.key, required this.service});

  @override
  State<StaffManagementTab> createState() => _StaffManagementTabState();
}

class _StaffManagementTabState extends State<StaffManagementTab> {
  String _statusFilter = 'all';
  String _query = '';

  void _showSnack(AdminActionResult res) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? AppColors.primaryBlue : AppColors.error,
      ),
    );
  }

  Future<void> _acceptStaff(StaffAccount staff, {required String role}) async {
    final res = await widget.service.acceptStaffMember(staff.uid, role: role);
    _showSnack(res);
  }

  Future<void> _updateStaff(
    StaffAccount staff, {
    required String role,
    required String status,
  }) async {
    final res = await widget.service.updateStaffRoleAndStatus(
      uid: staff.uid,
      role: role,
      status: status,
    );
    _showSnack(res);
  }

  Future<void> _removeStaff(StaffAccount staff) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.backgroundDark,
        title: const AppText(
          text: 'Remove Staff Account?',
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
        content: AppText(
          text:
              'Remove ${staff.displayName} (${staff.email}) from portal access?',
          fontSize: 13.5,
          color: AppColors.textSecondary,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final res = await widget.service.removeStaffMember(staff.uid);
    _showSnack(res);
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final allStaff = service.staffAccounts;
    final pending = allStaff.where((s) => s.isPending).toList();
    final filtered = allStaff.where((s) {
      if (_statusFilter != 'all' && s.status != _statusFilter) return false;
      if (_query.trim().isNotEmpty) {
        final q = _query.trim().toLowerCase();
        return s.email.toLowerCase().contains(q) ||
            s.displayName.toLowerCase().contains(q) ||
            s.role.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pending.isNotEmpty) ...[
            AppPaintedPanel(
              padding: const EdgeInsets.all(18),
              backgroundColors: AppColors.paintedGoldBackgroundColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.person_add_alt_1_rounded,
                        color: AppColors.accentGold,
                      ),
                      const SizedBox(width: 8),
                      AppText(
                        text:
                            '${pending.length} Pending Staff Account Request(s)',
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accentGold,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...pending.map(
                    (s) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundDark.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                text: s.displayName,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                              AppText(
                                text: s.email,
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppPaintedButton(
                                height: 38,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                onPressed: () =>
                                    _acceptStaff(s, role: 'staff'),
                                child: const AppText(
                                  text: 'Accept as Staff',
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.success,
                                ),
                              ),
                              const SizedBox(width: 8),
                              AppPaintedButton(
                                height: 38,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                onPressed: () =>
                                    _acceptStaff(s, role: 'admin'),
                                child: const AppText(
                                  text: 'Accept as Admin',
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.accentGold,
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: 'Decline / Remove',
                                onPressed: () => _removeStaff(s),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          AppPaintedPanel(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const AppText(
                      text: 'Staff & Administrator Accounts',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accentGold,
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 260,
                      child: TextField(
                        onChanged: (v) => setState(() => _query = v),
                        decoration: const InputDecoration(
                          isDense: true,
                          prefixIcon: Icon(Icons.search_rounded, size: 18),
                          hintText: 'Search staff by name or email...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    for (final entry in const [
                      ('all', 'All'),
                      ('pending', 'Pending'),
                      ('active', 'Active'),
                      ('suspended', 'Suspended'),
                    ])
                      ChoiceChip(
                        label: Text(entry.$2),
                        selected: _statusFilter == entry.$1,
                        onSelected: (_) =>
                            setState(() => _statusFilter = entry.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: AppText(
                      text: 'No matching staff accounts found.',
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  )
                else
                  ...filtered.map((s) {
                    final isSelf = s.uid == service.currentStaff?.uid;
                    final statusColor = s.isActive
                        ? AppColors.success
                        : s.isPending
                            ? AppColors.accentAmber
                            : AppColors.error;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundDark.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Wrap(
                        spacing: 16,
                        runSpacing: 10,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 300,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    AppText(
                                      text: s.displayName,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    if (isSelf) ...[
                                      const SizedBox(width: 8),
                                      const Chip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text('YOU'),
                                      ),
                                    ],
                                  ],
                                ),
                                AppText(
                                  text: s.email,
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                                if (s.approvedBy != null)
                                  AppText(
                                    text: 'Approved / Updated by ${s.approvedBy}',
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                              ],
                            ),
                          ),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              DropdownButton<String>(
                                value: s.role,
                                dropdownColor: AppColors.backgroundDark,
                                onChanged: isSelf
                                    ? null
                                    : (nextRole) {
                                        if (nextRole == null) return;
                                        _updateStaff(
                                          s,
                                          role: nextRole,
                                          status: s.status,
                                        );
                                      },
                                items: const [
                                  DropdownMenuItem(
                                    value: 'staff',
                                    child: Text('Role: Staff'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'admin',
                                    child: Text('Role: Admin'),
                                  ),
                                ],
                              ),
                              DropdownButton<String>(
                                value: s.status,
                                dropdownColor: AppColors.backgroundDark,
                                onChanged: isSelf
                                    ? null
                                    : (nextStatus) {
                                        if (nextStatus == null) return;
                                        _updateStaff(
                                          s,
                                          role: s.role,
                                          status: nextStatus,
                                        );
                                      },
                                items: const [
                                  DropdownMenuItem(
                                    value: 'active',
                                    child: Text('Status: Active'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'pending',
                                    child: Text('Status: Pending'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'suspended',
                                    child: Text('Status: Suspended'),
                                  ),
                                ],
                              ),
                              if (!isSelf)
                                IconButton(
                                  tooltip: 'Remove Account',
                                  onPressed: () => _removeStaff(s),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.error,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
