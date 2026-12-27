import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hackmate/application/providers/app_providers.dart';
import 'package:hackmate/core/theme/app_spacing.dart';
import 'package:hackmate/core/theme/app_typography.dart';
import 'package:hackmate/core/widgets/widgets.dart';
import 'package:hackmate/domain/models/models.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Lists all hackathons with status filtering and search.
class HackathonListScreen extends ConsumerStatefulWidget {
  const HackathonListScreen({super.key});

  @override
  ConsumerState<HackathonListScreen> createState() =>
      _HackathonListScreenState();
}

class _HackathonListScreenState extends ConsumerState<HackathonListScreen> {
  ParticipationStatus? _statusFilter;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDesktop =
        MediaQuery.sizeOf(context).width >= AppBreakpoints.desktop;

    final hackathons = ref.watch(hackathonsProvider);
    final milestones = ref.watch(milestonesProvider);

    final filtered = hackathons.where((h) {
      if (_statusFilter != null && h.participationStatus != _statusFilter) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesName = h.name.toLowerCase().contains(q);
        final matchesOrganizer = (h.organizer ?? '').toLowerCase().contains(q);
        if (!matchesName && !matchesOrganizer) return false;
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 24 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hackathons',
                          style: AppTypography.displayEmphasized(
                            colorScheme.onSurface,
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Track events, submission portals, and milestone deadlines.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.push('/hackathons/new'),
                    icon: const Icon(Symbols.add_rounded, size: 18),
                    label: const Text('Add hackathon'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Symbols.search_rounded, size: 20),
                  hintText: 'Search hackathons',
                  fillColor: colorScheme.surfaceContainerHigh,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    borderSide: BorderSide(
                      color: colorScheme.primary,
                      width: 2,
                    ),
                  ),
                ),
                onChanged: (value) =>
                    setState(() => _searchQuery = value.trim()),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ExpressiveTogglePill(
                    label: 'All',
                    selected: _statusFilter == null,
                    onTap: () => setState(() => _statusFilter = null),
                  ),
                  for (final status in ParticipationStatus.values)
                    ExpressiveTogglePill(
                      label: _statusLabel(status),
                      selected: _statusFilter == status,
                      onTap: () => setState(() {
                        _statusFilter = _statusFilter == status ? null : status;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              if (filtered.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Symbols.flag_rounded,
                        size: 32,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No hackathons match your filter',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Clear filters or add a new hackathon to begin tracking milestones.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final hackathon in filtered) ...[
                  _HackathonCard(
                    hackathon: hackathon,
                    milestones: milestones
                        .where((m) => m.hackathonId == hackathon.id)
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        ),
      ),
    );
  }

  String _statusLabel(ParticipationStatus status) {
    return switch (status) {
      ParticipationStatus.interested => 'Interested',
      ParticipationStatus.registered => 'Registered',
      ParticipationStatus.active => 'Active',
      ParticipationStatus.completed => 'Completed',
      ParticipationStatus.withdrawn => 'Withdrawn',
    };
  }
}

class _HackathonCard extends StatelessWidget {
  const _HackathonCard({
    required this.hackathon,
    required this.milestones,
  });

  final Hackathon hackathon;
  final List<Milestone> milestones;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final submittedCount = milestones
        .where(
          (m) =>
              m.status == MilestoneStatus.submitted ||
              m.status == MilestoneStatus.confirmed,
        )
        .length;

    return Material(
      color: colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () => context.push('/hackathons/${hackathon.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            hackathon.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 2,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: Text(
                            hackathon.participationStatus.name.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${hackathon.organizer ?? 'Independent'} · ${hackathon.format.name} · ${hackathon.timezone}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (hackathon.description != null &&
                        hackathon.description!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        hackathon.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (milestones.isNotEmpty) ...[
                      ExpressiveWavyProgressIndicator(
                        value: submittedCount / milestones.length,
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        Text(
                          '$submittedCount / ${milestones.length} milestones submitted',
                          style: AppTypography.monoSm(
                            colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (hackathon.endsAt != null) ...[
                          const SizedBox(width: 16),
                          Text(
                            'Ends ${_formatDate(hackathon.endsAt!)}',
                            style: AppTypography.monoSm(
                              colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                Symbols.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final u = dt.toUtc();
    return '${u.year}-${u.month.toString().padLeft(2, '0')}-${u.day.toString().padLeft(2, '0')}';
  }
}
