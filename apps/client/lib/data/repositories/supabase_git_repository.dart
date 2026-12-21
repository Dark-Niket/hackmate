import '../../domain/models/git_activity.dart';
import '../supabase_client.dart';

/// Supabase-backed repository for connected Git repositories and events.
class SupabaseGitRepository {
  const SupabaseGitRepository();

  Future<GitRepositorySummary?> fetchRepositorySummary() async {
    final repos = await supabase
        .from('repositories')
        .select('id, full_name, html_url, default_branch, updated_at')
        .eq('is_selected', true)
        .limit(1);

    if (repos.isEmpty) return null;
    final repo = repos.first;
    final repoId = repo['id'] as String;

    final events = await supabase
        .from('git_events')
        .select('occurred_at, received_at, ref_name, event_type, action')
        .eq('repository_id', repoId)
        .order('received_at', ascending: false)
        .limit(50);

    DateTime lastPush =
        DateTime.tryParse(repo['updated_at'] as String? ?? '') ??
            DateTime.now().toUtc();
    final branches = <String>{};
    var openPrs = 0;

    for (final ev in events) {
      final ref = ev['ref_name'] as String?;
      if (ref != null && ref.isNotEmpty) branches.add(ref);
      if (ev['event_type'] == 'push') {
        final ts = DateTime.tryParse(
          (ev['occurred_at'] ?? ev['received_at']) as String? ?? '',
        );
        if (ts != null) {
          lastPush = ts.toUtc();
          break;
        }
      }
      if (ev['event_type'] == 'pull_request' && ev['action'] == 'opened') {
        openPrs++;
      }
    }

    return GitRepositorySummary(
      repositoryId: repoId,
      fullName: repo['full_name'] as String? ?? '',
      htmlUrl: repo['html_url'] as String? ?? '',
      defaultBranch: repo['default_branch'] as String? ?? 'main',
      lastPushAt: lastPush,
      branchesCount: branches.isEmpty ? 1 : branches.length,
      openPullRequestsCount: openPrs,
    );
  }

  Future<List<GitEvent>> fetchRecentEvents() async {
    final rows = await supabase
        .from('git_events')
        .select(
          'id, repository_id, event_type, actor_login, ref_name, '
          'commit_sha, pull_request_number, safe_summary, '
          'occurred_at, received_at',
        )
        .order('received_at', ascending: false)
        .limit(40);

    return [
      for (final row in rows)
        GitEvent(
          id: row['id'] as String,
          repositoryId: row['repository_id'] as String,
          eventType: row['event_type'] as String? ?? 'push',
          actorLogin: row['actor_login'] as String? ?? 'unknown',
          refName: row['ref_name'] as String?,
          commitSha: row['commit_sha'] as String?,
          pullRequestNumber: row['pull_request_number'] as int?,
          summary: _extractSummary(row['safe_summary'], row['event_type']),
          occurredAt: DateTime.tryParse(
                (row['occurred_at'] ?? row['received_at']) as String? ?? '',
              )?.toUtc() ??
              DateTime.now().toUtc(),
        ),
    ];
  }

  static String _extractSummary(dynamic safeSummary, dynamic eventType) {
    if (safeSummary is Map<String, dynamic>) {
      final summary = safeSummary['summary'];
      if (summary is String && summary.isNotEmpty) return summary;
    }
    return 'Git ${eventType ?? 'event'}';
  }
}
