import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/desktop_row.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../models/user_model.dart';
import '../repository/user_admin_repository.dart';
import '../viewmodel/admin_viewmodel.dart';
import '../viewmodel/auth_viewmodel.dart';

class ManageUsersScreen extends StatelessWidget {
  const ManageUsersScreen({super.key, this.embedded = false});

  final bool embedded;

  static String _label(UserRole r) => switch (r) {
    UserRole.public => 'Public',
    UserRole.healthOfficer => 'Health officer',
    UserRole.admin => 'Admin',
  };

  Future<void> _change(
    BuildContext context,
    AdminViewModel vm,
    UserModel target,
    UserRole newRole,
  ) async {
    final adminId = context.read<AuthViewModel>().currentUser?.id;
    if (adminId == null) return;

    final form = GlobalKey<FormState>();
    String reason = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        constraints: const BoxConstraints(maxWidth: 560),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: const Tr('Change role?'),
        scrollable: true,
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${target.name} (${target.email})\n'
                '${tr(ctx, _label(target.role))}  →  ${tr(ctx, _label(newRole))}\n\n'
                '${tr(ctx, 'This is recorded in the audit trail. The user must log in again for the new role to take effect.')}',
              ),
              const SizedBox(height: 12),
              TextFormField(
                minLines: 4,
                maxLines: 8,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                  labelText: tr(ctx, 'Reason (required)'),
                ),
                maxLength: 500,
                onChanged: (v) => reason = v.trim(),
                validator: (v) =>
                    reason.isEmpty ? tr(ctx, 'Reason (required)') : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Tr('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Tr('Confirm'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final success = await vm.setRole(
      adminId: adminId,
      target: target,
      newRole: newRole,
      reason: reason,
    );
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          success
              ? tr(context, '{name} is now {role}', {
                  'name': target.name,
                  'role': tr(context, _label(newRole)),
                })
              : tr(context, vm.errorMessage ?? 'Could not change the role'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myId = context.read<AuthViewModel>().currentUser?.id;

    return ChangeNotifierProvider(
      create: (ctx) => AdminViewModel(ctx.read<UserAdminRepository>())..load(),
      child: Builder(
        builder: (context) {
          final directory = Consumer<AdminViewModel>(
            builder: (context, vm, _) {
              if (vm.isLoading && vm.users.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (vm.errorMessage != null && vm.users.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Tr(vm.errorMessage!),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: vm.load,
                        child: const Tr('Try again'),
                      ),
                    ],
                  ),
                );
              }
              final users = vm.users;
              return LayoutBuilder(
                builder: (context, box) {
                  final wide = box.maxWidth >= 720;
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                onChanged: vm.setQuery,
                                decoration: InputDecoration(
                                  prefixIcon: Icon(Icons.search),
                                  hintText: tr(
                                    context,
                                    'Search by name or email',
                                  ),
                                  labelText: embedded
                                      ? tr(context, 'Search users')
                                      : null,
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            PopupMenuButton<int>(
                              tooltip: tr(context, 'Role'),
                              onSelected: (i) => vm.setFilter(
                                i == 0 ? null : UserRole.values[i - 1],
                              ),
                              itemBuilder: (_) => [
                                for (final (i, label) in [
                                  'All roles',
                                  ...UserRole.values.map(_label),
                                ].indexed)
                                  CheckedPopupMenuItem(
                                    value: i,
                                    checked:
                                        i ==
                                        (vm.filter == null
                                            ? 0
                                            : vm.filter!.index + 1),
                                    child: Tr(label),
                                  ),
                              ],
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 8,
                                ),
                                child: Row(
                                  children: [
                                    if (wide || vm.filter != null)
                                      Tr(
                                        vm.filter == null
                                            ? 'All roles'
                                            : _label(vm.filter!),
                                      ),
                                    const Icon(Icons.filter_list),
                                  ],
                                ),
                              ),
                            ),
                            if (embedded) ...[
                              const SizedBox(width: 12),
                              IconButton(
                                tooltip: tr(context, 'Refresh users'),
                                onPressed: vm.isSaving ? null : vm.load,
                                icon: const Icon(Icons.refresh),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (wide)
                        const DesktopRow(
                          header: true,
                          cells: [
                            (3, Tr('Username')),
                            (4, Tr('Email')),
                            (2, Tr('Role')),
                            (1, SizedBox.shrink()),
                          ],
                        ),
                      Expanded(
                        child: users.isEmpty
                            ? const Center(child: Tr('No matching users'))
                            : ListView.separated(
                                itemCount: users.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, i) {
                                  final u = users[i];
                                  final isMe = u.id == myId;
                                  final menu = isMe
                                      ? null
                                      : PopupMenuButton<UserRole>(
                                          enabled: !vm.isSaving,
                                          tooltip: tr(context, 'Change role'),
                                          onSelected: (r) =>
                                              _change(context, vm, u, r),
                                          itemBuilder: (_) => [
                                            for (final r in UserRole.values)
                                              if (r != u.role)
                                                PopupMenuItem(
                                                  value: r,
                                                  child: Text(
                                                    tr(context, 'Make {role}', {
                                                      'role': tr(
                                                        context,
                                                        _label(r),
                                                      ),
                                                    }),
                                                  ),
                                                ),
                                          ],
                                        );
                                  if (wide)
                                    return DesktopRow(
                                      cells: [
                                        (
                                          3,
                                          Text(
                                            isMe
                                                ? tr(context, '{name} (you)', {
                                                    'name': u.name,
                                                  })
                                                : u.name,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall,
                                          ),
                                        ),
                                        (4, SelectableText(u.email)),
                                        (2, Tr(_label(u.role))),
                                        (1, menu ?? const SizedBox(height: 48)),
                                      ],
                                    );
                                  return ListTile(
                                    leading: Icon(switch (u.role) {
                                      UserRole.admin =>
                                        Icons.admin_panel_settings,
                                      UserRole.healthOfficer =>
                                        Icons.medical_services,
                                      UserRole.public => Icons.person,
                                    }, color: AppColors.primary),
                                    title: Text(
                                      isMe
                                          ? tr(context, '{name} (you)', {
                                              'name': u.name,
                                            })
                                          : u.name,
                                    ),
                                    subtitle: Text(
                                      '${u.email}\n${tr(context, _label(u.role))}',
                                    ),
                                    isThreeLine: true,
                                    trailing: menu,
                                  );
                                },
                              ),
                      ),
                    ],
                  );
                },
              );
            },
          );
          if (embedded) return directory;
          return Scaffold(
            appBar: AppBar(title: const Tr('Manage Users')),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1140),
                child: directory,
              ),
            ),
          );
        },
      ),
    );
  }
}
