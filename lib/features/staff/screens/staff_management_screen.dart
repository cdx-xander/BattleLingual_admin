import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/admin_models.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_widgets.dart';

class StaffManagementScreen extends StatefulWidget {
  final AdminPortalService service;

  const StaffManagementScreen({super.key, required this.service});

  @override
  State<StaffManagementScreen> createState() => _StaffManagementScreenState();
}

class _StaffManagementScreenState extends State<StaffManagementScreen> {
  String _statusFilter = 'all';
  String _query = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showNotice(AdminActionResult res) {
    if (!mounted) return;
    showPortalNotice(context, message: res.message, isError: !res.success);
  }

  Future<void> _acceptStaff(StaffAccount staff, {required String role}) async {
    final res = await widget.service.acceptStaffMember(staff.uid, role: role);
    _showNotice(res);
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
    _showNotice(res);
  }

  Future<void> _removeStaff(StaffAccount staff) async {
    final confirmed = await showAdminConfirmDialog(
      context,
      title: 'Remove Staff Account?',
      message:
          'Remove ${staff.displayName} (${staff.email}) from portal access?',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed) return;
    final res = await widget.service.removeStaffMember(staff.uid);
    _showNotice(res);
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final allStaff = service.staffAccounts;
    final pending = allStaff.where((s) => s.isPending).toList();
    final activeCount = allStaff.where((s) => s.isActive).length;
    final suspendedCount = allStaff.where((s) => s.isSuspended).length;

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

    return AdminPageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AdminPageHeader(
            title: 'Staff & Roles',
            subtitle:
                'Approve pending access requests and manage Administrator or Staff permissions.',
          ),
          const SizedBox(height: 18),
          if (pending.isNotEmpty) ...[
            AdminCard(
              padding: EdgeInsets.zero,
              borderColor: AppColors.accentAmber.withValues(alpha: 0.45),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.person_add_alt_1_outlined,
                          color: AppColors.accentAmber,
                          size: 19,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Pending Access Requests (${pending.length})',
                            style: const TextStyle(
                              color: AppColors.adminTextPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  for (int i = 0; i < pending.length; i++) ...[
                    if (i > 0) const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pending[i].displayName,
                                style: const TextStyle(
                                  color: AppColors.adminTextPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${pending[i].email} • Requested ${formatAdminDateTime(pending[i].requestedAt)}',
                                style: const TextStyle(
                                  color: AppColors.adminTextSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              AdminButton(
                                label: 'Accept as Staff',
                                compact: true,
                                variant: AdminButtonVariant.success,
                                onPressed: () =>
                                    _acceptStaff(pending[i], role: 'staff'),
                              ),
                              AdminButton(
                                label: 'Accept as Admin',
                                compact: true,
                                variant: AdminButtonVariant.primary,
                                onPressed: () =>
                                    _acceptStaff(pending[i], role: 'admin'),
                              ),
                              AdminIconButton(
                                icon: Icons.close_rounded,
                                tooltip: 'Decline / Remove',
                                danger: true,
                                onPressed: () => _removeStaff(pending[i]),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],
          AdminCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AdminFilterChips<String>(
                        selected: _statusFilter,
                        onSelected: (v) => setState(() => _statusFilter = v),
                        options: [
                          AdminFilterOption(
                            value: 'all',
                            label: 'All',
                            count: allStaff.length,
                          ),
                          AdminFilterOption(
                            value: 'pending',
                            label: 'Pending',
                            count: pending.length,
                          ),
                          AdminFilterOption(
                            value: 'active',
                            label: 'Active',
                            count: activeCount,
                          ),
                          AdminFilterOption(
                            value: 'suspended',
                            label: 'Suspended',
                            count: suspendedCount,
                          ),
                        ],
                      ),
                      SizedBox(
                        width: 280,
                        child: AdminSearchField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _query = v),
                          hasText: _query.isNotEmpty,
                          onClear: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                          hintText: 'Search staff by name or email...',
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                if (filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'No matching staff accounts found.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.adminTextSecondary,
                        fontSize: 13.5,
                      ),
                    ),
                  )
                else
                  for (int i = 0; i < filtered.length; i++) ...[
                    if (i > 0) const Divider(),
                    _StaffRow(
                      staff: filtered[i],
                      isSelf: filtered[i].uid == service.currentStaff?.uid,
                      onRoleChanged: (nextRole) => _updateStaff(
                        filtered[i],
                        role: nextRole,
                        status: filtered[i].status,
                      ),
                      onStatusChanged: (nextStatus) => _updateStaff(
                        filtered[i],
                        role: filtered[i].role,
                        status: nextStatus,
                      ),
                      onRemove: () => _removeStaff(filtered[i]),
                    ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StaffRow extends StatelessWidget {
  final StaffAccount staff;
  final bool isSelf;
  final ValueChanged<String> onRoleChanged;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onRemove;

  const _StaffRow({
    required this.staff,
    required this.isSelf,
    required this.onRoleChanged,
    required this.onStatusChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = staff.isActive
        ? AppColors.success
        : staff.isPending
            ? AppColors.accentAmber
            : AppColors.error;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 240, maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      staff.displayName,
                      style: const TextStyle(
                        color: AppColors.adminTextPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (isSelf)
                      const AdminStatusPill(
                        label: 'YOU',
                        color: AppColors.highlightCyan,
                      ),
                    AdminStatusPill(
                      label: staff.status.toUpperCase(),
                      color: statusColor,
                      showDot: true,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  staff.email,
                  style: const TextStyle(
                    color: AppColors.adminTextSecondary,
                    fontSize: 12.5,
                  ),
                ),
                if (staff.approvedBy != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Updated by ${staff.approvedBy}',
                      style: const TextStyle(
                        color: AppColors.adminTextMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _CompactSelect<String>(
                value: staff.role,
                enabled: !isSelf,
                items: const [
                  DropdownMenuItem(value: 'staff', child: Text('Role: Staff')),
                  DropdownMenuItem(value: 'admin', child: Text('Role: Admin')),
                ],
                onChanged: (v) {
                  if (v != null) onRoleChanged(v);
                },
              ),
              _CompactSelect<String>(
                value: staff.status,
                enabled: !isSelf,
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
                onChanged: (v) {
                  if (v != null) onStatusChanged(v);
                },
              ),
              if (!isSelf)
                AdminIconButton(
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Remove account',
                  danger: true,
                  onPressed: onRemove,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactSelect<T> extends StatelessWidget {
  final T value;
  final bool enabled;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _CompactSelect({
    required this.value,
    required this.enabled,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.adminSurfaceAlt,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: AppColors.adminBorder, width: 1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          dropdownColor: AppColors.adminSurface,
          iconEnabledColor: AppColors.adminTextSecondary,
          style: TextStyle(
            color: enabled
                ? AppColors.adminTextPrimary
                : AppColors.adminTextMuted,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
          items: items,
          onChanged: enabled ? onChanged : null,
        ),
      ),
    );
  }
}
