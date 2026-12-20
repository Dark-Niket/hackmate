import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_colors.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/domain/models/models.dart';

/// Team overview showing member roles, timezones, GitHub logins, and an
/// invitation dialog (demo-backed).
class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(teamMembersProvider);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionHeader(
            title: 'Team',
            subtitle: '${members.length} members · Demo workspace roster',
            trailing: FilledButton.icon(
              onPressed: () => _showInviteDialog(context),
              icon: const Icon(Icons.person_add_outlined, size: 16),
              label: const Text('Invite member'),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (members.isEmpty)
            const EmptyState(
              icon: Icons.group_outlined,
              title: 'No team members',
              message: 'Invite teammates to coordinate tasks and reviews.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: members.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final member = members[index];
                final roleInfo = _roleBadgeInfo(member.role);
                return HackMateCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: colors.primaryContainer,
                        foregroundColor: colors.onPrimaryContainer,
                        child: Text(
                          member.displayName.isNotEmpty
                              ? member.displayName[0].toUpperCase()
                              : '?',
                          style: textTheme.titleSmall?.copyWith(
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  member.displayName,
                                  style: textTheme.titleSmall,
                                ),
                                StatusBadge(
                                  label: roleInfo.label,
                                  tone: roleInfo.tone,
                                  icon: roleInfo.icon,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(member.email, style: textTheme.bodySmall),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.md,
                              runSpacing: AppSpacing.xs,
                              children: <Widget>[
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.schedule,
                                      size: 14,
                                      color: colors.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text(
                                      member.timezone,
                                      style: AppTypography.monoSm(
                                        colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                                if (member.githubLogin != null)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Icon(
                                        Icons.code,
                                        size: 14,
                                        color: colors.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Text(
                                        '@${member.githubLogin!}',
                                        style: AppTypography.monoSm(
                                          colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  ({String label, StatusTone tone, IconData icon}) _roleBadgeInfo(
    TeamRole role,
  ) {
    return switch (role) {
      TeamRole.owner => (
          label: 'Owner',
          tone: StatusTone.primary,
          icon: Icons.shield_outlined,
        ),
      TeamRole.admin => (
          label: 'Admin',
          tone: StatusTone.info,
          icon: Icons.admin_panel_settings_outlined,
        ),
      TeamRole.member => (
          label: 'Member',
          tone: StatusTone.success,
          icon: Icons.person_outline,
        ),
      TeamRole.viewer => (
          label: 'Viewer',
          tone: StatusTone.neutral,
          icon: Icons.visibility_outlined,
        ),
    };
  }

  Future<void> _showInviteDialog(BuildContext context) async {
    final emailController = TextEditingController();
    TeamRole selectedRole = TeamRole.member;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text('Invite team member'),
                content: SizedBox(
                  width: 400,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Teammate email',
                          hintText: 'teammate@example.org',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<TeamRole>(
                        value: selectedRole,
                        decoration: const InputDecoration(
                          labelText: 'Role',
                        ),
                        items: const <TeamRole>[
                          TeamRole.admin,
                          TeamRole.member,
                          TeamRole.viewer,
                        ]
                            .map(
                              (role) => DropdownMenuItem<TeamRole>(
                                value: role,
                                child: Text(role.name),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => selectedRole = value);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () {
                      final email = emailController.text.trim();
                      if (email.isEmpty) return;
                      Navigator.of(dialogContext).pop();
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Demo mode: invitation prepared for $email '
                            '(${selectedRole.name}).',
                          ),
                        ),
                      );
                    },
                    child: const Text('Send invite'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      emailController.dispose();
    }
  }
}
