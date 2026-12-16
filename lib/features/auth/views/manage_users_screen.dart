import '../../../core/constants/app_strings.dart';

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

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Tr('Change role?'),
        content: Text(
          '${target.name} (${target.email})\n'
          '${tr(ctx, _label(target.role))}  →  ${tr(ctx, _label(newRole))}\n\n'
          '${tr(ctx, 'This is recorded in the audit trail. The user must log in again for the new role to take effect.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Tr('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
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
              if (vm.isLoading)
                return const Center(child: CircularProgressIndicator());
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
                              hintText: tr(context, 'Search by name or email'),
                              labelText: embedded ? 'Search users' : null,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        if (embedded) ...[
                          const SizedBox(width: 12),
                          IconButton(
                            tooltip: 'Refresh users',
                            onPressed: vm.isSaving ? null : vm.load,
                            icon: const Icon(Icons.refresh),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: vm.users.isEmpty
                        ? const Center(child: Text('No matching users'))
                        : ListView.separated(
                            itemCount: vm.users.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, i) {
                              final u = vm.users[i];
                              final isMe = u.id == myId;
                              return ListTile(
                                leading: Icon(switch (u.role) {
                                  UserRole.admin => Icons.admin_panel_settings,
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
                                trailing: isMe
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
                                      ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
          if (embedded) return directory;
          return Scaffold(
            appBar: AppBar(title: const Tr('Manage Users')),
            body: directory,
          );
        },
      ),
    );
  }
}
