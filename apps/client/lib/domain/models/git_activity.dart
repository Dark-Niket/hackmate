/// Client-facing summary of a connected Git repository.
class GitRepositorySummary {
  const GitRepositorySummary({
    required this.repositoryId,
    required this.fullName,
    required this.htmlUrl,
    required this.defaultBranch,
    required this.lastPushAt,
    required this.branchesCount,
    required this.openPullRequestsCount,
  });

  final String repositoryId;
  final String fullName;
  final String htmlUrl;
  final String defaultBranch;
  final DateTime lastPushAt;
  final int branchesCount;
  final int openPullRequestsCount;
}

/// Client-facing Git webhook activity event.
///
/// Git events provide evidence of activity, never proof of task completion.
class GitEvent {
  const GitEvent({
    required this.id,
    required this.repositoryId,
    required this.eventType,
    required this.actorLogin,
    this.refName,
    this.commitSha,
    this.pullRequestNumber,
    required this.summary,
    required this.occurredAt,
  });

  final String id;
  final String repositoryId;
  final String eventType;
  final String actorLogin;
  final String? refName;
  final String? commitSha;
  final int? pullRequestNumber;
  final String summary;
  final DateTime occurredAt;
}
