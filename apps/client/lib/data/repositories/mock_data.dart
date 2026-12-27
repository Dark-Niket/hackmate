import '../../domain/models/models.dart';

/// DEMO / FIXTURE DATA — Clearly labelled non-production preview data.
class MockData {
  const MockData._();

  static final DateTime _baseTime = DateTime.utc(2026, 12, 20, 8, 0);

  static const UserProfile currentUser = UserProfile(
    id: 'user-1',
    displayName: 'Aarav Mehta',
    email: 'aarav@meridian.demo',
    timezone: 'Asia/Kolkata',
    notificationsEnabled: true,
  );

  static const List<TeamMember> teamMembers = [
    TeamMember(
      id: 'user-1',
      displayName: 'Aarav Mehta',
      email: 'aarav@meridian.demo',
      role: TeamRole.owner,
      timezone: 'Asia/Kolkata',
      githubLogin: 'aarav-dev',
    ),
    TeamMember(
      id: 'user-2',
      displayName: 'Priya Nair',
      email: 'priya@meridian.demo',
      role: TeamRole.admin,
      timezone: 'Asia/Kolkata',
      githubLogin: 'priya-builds',
    ),
    TeamMember(
      id: 'user-3',
      displayName: 'Rohan Kapoor',
      email: 'rohan@meridian.demo',
      role: TeamRole.member,
      timezone: 'Asia/Kolkata',
      githubLogin: 'rohan-ml',
    ),
    TeamMember(
      id: 'user-4',
      displayName: 'Elena Vance',
      email: 'elena@meridian.demo',
      role: TeamRole.viewer,
      timezone: 'UTC',
      githubLogin: 'elena-design',
    ),
  ];

  static final List<Hackathon> hackathons = [
    Hackathon(
      id: 'hack-1',
      teamId: 'team-meridian',
      name: 'Meridian AI Hackathon',
      organizer: 'Meridian Labs',
      description: 'Build developer-grade workflow tools with verifiable human '
          'checkpoints and clean audit trails.',
      websiteUrl: 'https://meridian.example.org',
      submissionUrl: 'https://portal.meridian.example.org/submit',
      format: EventFormat.online,
      timezone: 'Asia/Kolkata',
      startsAt: _baseTime.subtract(const Duration(days: 2)),
      endsAt: _baseTime.add(const Duration(days: 12)),
      participationStatus: ParticipationStatus.active,
      createdAt: _baseTime.subtract(const Duration(days: 10)),
      isDemo: true,
    ),
    Hackathon(
      id: 'hack-2',
      teamId: 'team-meridian',
      name: 'FinTech Sprint 2026',
      organizer: 'OpenLedger Collective',
      description:
          '48-hour hybrid sprint focused on compliant payment orchestration '
          'and real-time ledger reconciliation.',
      websiteUrl: 'https://fintechsprint.example.org',
      submissionUrl: 'https://fintechsprint.example.org/portal',
      format: EventFormat.hybrid,
      location: 'Bengaluru, India',
      timezone: 'Asia/Kolkata',
      startsAt: _baseTime.add(const Duration(days: 18)),
      endsAt: _baseTime.add(const Duration(days: 20)),
      participationStatus: ParticipationStatus.registered,
      createdAt: _baseTime.subtract(const Duration(days: 4)),
      isDemo: true,
    ),
  ];

  static final List<Milestone> milestones = [
    Milestone(
      id: 'ms-1',
      hackathonId: 'hack-1',
      title: 'Idea Abstract & Problem Statement',
      category: MilestoneCategory.ideaAbstract,
      description: 'Submit 500-word problem statement and architecture note.',
      dueAt: _baseTime.subtract(const Duration(days: 1)),
      timezone: 'Asia/Kolkata',
      sourceUrl: 'https://meridian.example.org/rules#abstract',
      sourceNote: 'Official Rulebook Section 2.1',
      requiredFormat: 'PDF (max 2 MB)',
      submissionPortalUrl: 'https://portal.meridian.example.org/abstract',
      ownerUserId: 'user-1',
      status: MilestoneStatus.confirmed,
      submittedAt: _baseTime.subtract(const Duration(days: 1, hours: 4)),
      evidenceUrl: 'https://portal.meridian.example.org/receipt/abs-8841',
      confirmationReference: 'MRD-ABS-8841',
    ),
    Milestone(
      id: 'ms-2',
      hackathonId: 'hack-1',
      title: 'Architecture & PPT Deck Submission',
      category: MilestoneCategory.pptSubmission,
      description: 'Upload 8-slide deck covering workflow DAG and security.',
      dueAt: _baseTime.add(const Duration(hours: 18)),
      timezone: 'Asia/Kolkata',
      sourceUrl: 'https://meridian.example.org/rules#ppt',
      sourceNote: 'Discord #announcements pinned message',
      requiredFormat: 'PDF or PPTX',
      submissionPortalUrl: 'https://portal.meridian.example.org/ppt',
      ownerUserId: 'user-2',
      status: MilestoneStatus.submitted,
      submittedAt: _baseTime.subtract(const Duration(hours: 2)),
      evidenceUrl: 'https://drive.example.org/meridian-deck-v3.pdf',
    ),
    Milestone(
      id: 'ms-3',
      hackathonId: 'hack-1',
      title: 'Prototype Checkpoint',
      category: MilestoneCategory.prototypeCheckpoint,
      description:
          'Demonstrate working task board, dependency lock, and review flow.',
      dueAt: _baseTime.add(const Duration(days: 3)),
      timezone: 'Asia/Kolkata',
      sourceUrl: 'https://meridian.example.org/rules#prototype',
      requiredFormat: 'Live URL + GitHub tag',
      submissionPortalUrl: 'https://portal.meridian.example.org/checkpoint',
      ownerUserId: 'user-1',
      status: MilestoneStatus.readyToSubmit,
    ),
    Milestone(
      id: 'ms-4',
      hackathonId: 'hack-1',
      title: 'Source Code & Demo Video',
      category: MilestoneCategory.demoVideo,
      description: 'Final repo tag and 3-minute walkthrough video.',
      dueAt: _baseTime.add(const Duration(days: 10)),
      timezone: 'Asia/Kolkata',
      requiredFormat: 'MP4 link + GitHub Release',
      submissionPortalUrl: 'https://portal.meridian.example.org/final',
      ownerUserId: 'user-3',
      status: MilestoneStatus.inProgress,
    ),
    Milestone(
      id: 'ms-5',
      hackathonId: 'hack-2',
      title: 'Team Registration & Verification',
      category: MilestoneCategory.registration,
      description: 'Confirm all 4 team members on the sprint portal.',
      dueAt: _baseTime.add(const Duration(days: 14)),
      timezone: 'Asia/Kolkata',
      requiredFormat: 'Portal confirmation',
      submissionPortalUrl: 'https://fintechsprint.example.org/team',
      ownerUserId: 'user-1',
      status: MilestoneStatus.notStarted,
    ),
  ];

  static final List<HackTask> tasks = [
    HackTask(
      id: 'task-1',
      hackathonId: 'hack-1',
      milestoneId: 'ms-1',
      title: 'Design auth & team membership schema',
      description:
          'Define team roles, RLS policies, and audit log tables for reviews.',
      status: TaskStatus.approved,
      priority: TaskPriority.high,
      creatorId: 'user-1',
      reviewerId: 'user-2',
      assigneeIds: const ['user-1'],
      downstreamRecipientId: 'user-2',
      dueAt: _baseTime.subtract(const Duration(days: 1)),
      timezone: 'Asia/Kolkata',
      handoffNotes:
          'Schema migration 001 is merged; RLS tests pass for cross-team '
          'denial.',
      linkedBranch: 'feat/auth-team-schema',
      pullRequestUrl: 'https://github.com/team/meridian-ai/pull/4',
      checklist: const [
        ChecklistItem(
          id: 'chk-1a',
          title: 'Add team_members role constraints',
          isCompleted: true,
        ),
        ChecklistItem(
          id: 'chk-1b',
          title: 'Verify cross-team RLS denial tests',
          isCompleted: true,
        ),
      ],
      dependsOnTaskIds: const [],
      reviews: [
        TaskReview(
          id: 'rev-1',
          taskId: 'task-1',
          reviewerId: 'user-2',
          decision: ReviewDecision.approved,
          comment: 'RLS policies and audit triggers look solid.',
          createdAt: _baseTime.subtract(const Duration(hours: 20)),
        ),
      ],
      handoffAck: HandoffAcknowledgement(
        id: 'ack-1',
        taskId: 'task-1',
        recipientId: 'user-2',
        status: HandoffAckStatus.acknowledged,
        note: 'Received schema; starting RPC implementation.',
        acknowledgedAt: _baseTime.subtract(const Duration(hours: 19)),
      ),
      createdAt: _baseTime.subtract(const Duration(days: 3)),
      updatedAt: _baseTime.subtract(const Duration(hours: 19)),
    ),
    HackTask(
      id: 'task-2',
      hackathonId: 'hack-1',
      milestoneId: 'ms-3',
      title: 'Implement review & dependency unlock RPC',
      description:
          'Server-side RPC that enforces non-self-approval and recalculates '
          'downstream task eligibility.',
      status: TaskStatus.readyForReview,
      priority: TaskPriority.urgent,
      creatorId: 'user-2',
      reviewerId: 'user-1',
      assigneeIds: const ['user-2'],
      downstreamRecipientId: 'user-3',
      dueAt: _baseTime.add(const Duration(hours: 12)),
      timezone: 'Asia/Kolkata',
      handoffNotes:
          'RPC validates reviewer role and prevents self-approval. Ready for '
          'review.',
      linkedBranch: 'feat/review-unlock-rpc',
      pullRequestUrl: 'https://github.com/team/meridian-ai/pull/11',
      checklist: const [
        ChecklistItem(
          id: 'chk-2a',
          title: 'Enforce non-self-approval check',
          isCompleted: true,
        ),
        ChecklistItem(
          id: 'chk-2b',
          title: 'Unlock downstream blocked tasks on approval',
          isCompleted: true,
        ),
      ],
      dependsOnTaskIds: const ['task-1'],
      reviews: const [],
      createdAt: _baseTime.subtract(const Duration(days: 2)),
      updatedAt: _baseTime.subtract(const Duration(hours: 2)),
    ),
    HackTask(
      id: 'task-3',
      hackathonId: 'hack-1',
      milestoneId: 'ms-3',
      title: 'Build milestone deadline timeline',
      description:
          'Display prepared, submitted, and confirmed states distinctly with '
          'timezone labels.',
      status: TaskStatus.inProgress,
      priority: TaskPriority.high,
      creatorId: 'user-1',
      reviewerId: 'user-2',
      assigneeIds: const ['user-1'],
      downstreamRecipientId: 'user-3',
      dueAt: _baseTime.add(const Duration(days: 1)),
      timezone: 'Asia/Kolkata',
      linkedBranch: 'feat/milestone-timeline',
      checklist: const [
        ChecklistItem(
          id: 'chk-3a',
          title: 'Render distinct prepared/submitted/confirmed badges',
          isCompleted: true,
        ),
        ChecklistItem(
          id: 'chk-3b',
          title: 'Show IANA timezone and overdue indicator',
          isCompleted: false,
        ),
      ],
      dependsOnTaskIds: const [],
      reviews: const [],
      createdAt: _baseTime.subtract(const Duration(days: 1)),
      updatedAt: _baseTime.subtract(const Duration(hours: 3)),
    ),
    HackTask(
      id: 'task-4',
      hackathonId: 'hack-1',
      milestoneId: 'ms-3',
      title: 'Wire client review & handoff sheet',
      description: 'Connect task detail drawer to review decision and handoff '
          'acknowledgement actions.',
      status: TaskStatus.blocked,
      priority: TaskPriority.high,
      creatorId: 'user-1',
      reviewerId: 'user-2',
      assigneeIds: const ['user-3'],
      downstreamRecipientId: 'user-1',
      dueAt: _baseTime.add(const Duration(days: 2)),
      timezone: 'Asia/Kolkata',
      checklist: const [
        ChecklistItem(
          id: 'chk-4a',
          title: 'Show blocking prerequisites clearly',
          isCompleted: false,
        ),
        ChecklistItem(
          id: 'chk-4b',
          title: 'Add handoff acknowledgement confirmation',
          isCompleted: false,
        ),
      ],
      dependsOnTaskIds: const ['task-2'],
      reviews: const [],
      createdAt: _baseTime.subtract(const Duration(days: 1)),
      updatedAt: _baseTime.subtract(const Duration(hours: 5)),
    ),
    HackTask(
      id: 'task-5',
      hackathonId: 'hack-1',
      milestoneId: 'ms-4',
      title: 'Record 3-minute product demo video',
      description:
          'Walk through hackathon creation, DAG dependency unlock, and Git '
          'evidence view.',
      status: TaskStatus.backlog,
      priority: TaskPriority.normal,
      creatorId: 'user-1',
      reviewerId: 'user-2',
      assigneeIds: const ['user-1', 'user-3'],
      dueAt: _baseTime.add(const Duration(days: 8)),
      timezone: 'Asia/Kolkata',
      checklist: const [
        ChecklistItem(
          id: 'chk-5a',
          title: 'Verify audio clarity and 1080p capture',
          isCompleted: false,
        ),
      ],
      dependsOnTaskIds: const ['task-3', 'task-4'],
      reviews: const [],
      createdAt: _baseTime.subtract(const Duration(hours: 18)),
      updatedAt: _baseTime.subtract(const Duration(hours: 18)),
    ),
  ];

  static final GitRepositorySummary gitSummary = GitRepositorySummary(
    repositoryId: 'repo-1',
    fullName: 'team/meridian-ai',
    htmlUrl: 'https://github.com/team/meridian-ai',
    defaultBranch: 'main',
    lastPushAt: _baseTime.subtract(const Duration(minutes: 42)),
    branchesCount: 5,
    openPullRequestsCount: 2,
  );

  static final List<GitEvent> gitEvents = [
    GitEvent(
      id: 'git-1',
      repositoryId: 'repo-1',
      eventType: 'push',
      actorLogin: 'priya-builds',
      refName: 'feat/review-unlock-rpc',
      commitSha: '9f4a2c1',
      summary: 'Add non-self-approval guard and dependency unlock trigger',
      occurredAt: _baseTime.subtract(const Duration(minutes: 42)),
    ),
    GitEvent(
      id: 'git-2',
      repositoryId: 'repo-1',
      eventType: 'pull_request',
      actorLogin: 'priya-builds',
      refName: 'feat/review-unlock-rpc',
      pullRequestNumber: 11,
      summary: 'Opened PR #11: Implement review & dependency unlock RPC',
      occurredAt: _baseTime.subtract(const Duration(hours: 2)),
    ),
    GitEvent(
      id: 'git-3',
      repositoryId: 'repo-1',
      eventType: 'push',
      actorLogin: 'aarav-dev',
      refName: 'feat/milestone-timeline',
      commitSha: '3c81d0e',
      summary: 'Separate prepared, submitted, and confirmed status chips',
      occurredAt: _baseTime.subtract(const Duration(hours: 3)),
    ),
  ];

  static final List<NotificationItem> notifications = [
    NotificationItem(
      id: 'notif-1',
      type: NotificationType.reviewRequested,
      title: 'Review requested: Implement review & dependency unlock RPC',
      body: 'Priya Nair submitted PR #11 for your review.',
      entityType: 'task',
      entityId: 'task-2',
      isRead: false,
      createdAt: _baseTime.subtract(const Duration(hours: 2)),
    ),
    NotificationItem(
      id: 'notif-2',
      type: NotificationType.deadline,
      title: 'Milestone due in 18 hours: Architecture & PPT Deck Submission',
      body: 'Submitted status recorded; awaiting portal confirmation.',
      entityType: 'milestone',
      entityId: 'ms-2',
      isRead: false,
      createdAt: _baseTime.subtract(const Duration(hours: 4)),
    ),
    NotificationItem(
      id: 'notif-3',
      type: NotificationType.gitActivity,
      title: 'New push on feat/review-unlock-rpc',
      body: 'priya-builds pushed commit 9f4a2c1 (evidence only).',
      entityType: 'git_event',
      entityId: 'git-1',
      isRead: true,
      createdAt: _baseTime.subtract(const Duration(minutes: 42)),
    ),
  ];
}
