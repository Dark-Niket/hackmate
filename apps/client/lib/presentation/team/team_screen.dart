import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_colors.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/domain/models/models.dart';
import 'package:material_symbols_icons/symbols.dart';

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
              icon: const Icon(Symbols.person_add_rounded, size: 16),
              label: const Text('Invite member'),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (members.isEmpty)
            const EmptyState(
              icon: Symbols.group_rounded,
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
                                      Symbols.schedule_rounded,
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
                                        Symbols.code_rounded,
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
          icon: Symbols.shield_rounded,
        ),
      TeamRole.admin => (
          label: 'Admin',
          tone: StatusTone.info,
          icon: Symbols.admin_panel_settings_rounded,
        ),
      TeamRole.member => (
          label: 'Member',
          tone: StatusTone.success,
          icon: Symbols.person_rounded,
        ),
      TeamRole.viewer => (
          label: 'Viewer',
          tone: StatusTone.neutral,
          icon: Symbols.visibility_rounded,
        ),
    };
  }

  Future<void> _showInviteDialog(BuildContext context) async {
    final emailController = TextEditingController();
    TeamRole selectedRole = TeamRole.member;

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        useSafeArea: true,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
        builder: (sheetContext) {
          return StatefulBuilder(
            builder: (ctx, setSheetState) {
              final theme = Theme.of(ctx);
              final cs = theme.colorScheme;
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xs,
                  AppSpacing.xl,
                  AppSpacing.xl + MediaQuery.viewInsetsOf(ctx).bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: cs.primaryContainer,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                          child: Icon(
                            Symbols.person_add_rounded,
                            color: cs.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Invite team member',
                                style: theme.textTheme.titleLarge,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Send a workspace invite and assign a role.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    TextField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Teammate email',
                        hintText: 'teammate@example.org',
                        prefixIcon: Icon(Symbols.alternate_email_rounded),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Role', style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        for (final role in const <TeamRole>[
                          TeamRole.admin,
                          TeamRole.member,
                          TeamRole.viewer,
                        ])
                          ExpressiveTogglePill(
                            label: role.name.toUpperCase(),
                            selected: selectedRole == role,
                            onTap: () =>
                                setSheetState(() => selectedRole = role),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: FilledButton.tonal(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              final email = emailController.text.trim();
                              if (email.isEmpty) return;
                              Navigator.of(sheetContext).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  content: Text(
                                    'Demo mode: invitation prepared for $email '
                                    '(${selectedRole.name}).',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Symbols.send_rounded, size: 18),
                            label: const Text('Send invite'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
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
