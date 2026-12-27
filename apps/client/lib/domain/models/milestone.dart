/// Standard hackathon milestone categories.
enum MilestoneCategory {
  registration,
  teamFormation,
  problemStatement,
  ideaAbstract,
  pptSubmission,
  shortlisting,
  prototypeCheckpoint,
  sourceCode,
  demoVideo,
  finalPresentation,
  finalSubmission,
  custom,
}

/// Distinct lifecycle states for a milestone submission.
///
/// [readyToSubmit] (prepared), [submitted], and [confirmed] are intentionally
/// separate and must never be conflated.
enum MilestoneStatus {
  notStarted,
  inProgress,
  readyToSubmit,
  submitted,
  confirmed,
}

/// An independently tracked deadline or submission milestone for a hackathon.
class Milestone {
  const Milestone({
    required this.id,
    required this.hackathonId,
    required this.title,
    required this.category,
    this.description,
    required this.dueAt,
    required this.timezone,
    this.sourceUrl,
    this.sourceNote,
    this.requiredFormat,
    this.submissionPortalUrl,
    this.ownerUserId,
    required this.status,
    this.submittedAt,
    this.evidenceUrl,
    this.confirmationReference,
  });

  final String id;
  final String hackathonId;
  final String title;
  final MilestoneCategory category;
  final String? description;
  final DateTime dueAt;
  final String timezone;
  final String? sourceUrl;
  final String? sourceNote;
  final String? requiredFormat;
  final String? submissionPortalUrl;
  final String? ownerUserId;
  final MilestoneStatus status;
  final DateTime? submittedAt;
  final String? evidenceUrl;
  final String? confirmationReference;

  /// Returns true if the milestone is past [now] and not yet submitted or
  /// confirmed.
  bool isOverdue(DateTime now) {
    if (status == MilestoneStatus.submitted ||
        status == MilestoneStatus.confirmed) {
      return false;
    }
    return dueAt.isBefore(now);
  }

  /// Returns a copy of this [Milestone] with the given fields replaced.
  Milestone copyWith({
    String? id,
    String? hackathonId,
    String? title,
    MilestoneCategory? category,
    String? description,
    DateTime? dueAt,
    String? timezone,
    String? sourceUrl,
    String? sourceNote,
    String? requiredFormat,
    String? submissionPortalUrl,
    String? ownerUserId,
    MilestoneStatus? status,
    DateTime? submittedAt,
    String? evidenceUrl,
    String? confirmationReference,
  }) {
    return Milestone(
      id: id ?? this.id,
      hackathonId: hackathonId ?? this.hackathonId,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      dueAt: dueAt ?? this.dueAt,
      timezone: timezone ?? this.timezone,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      sourceNote: sourceNote ?? this.sourceNote,
      requiredFormat: requiredFormat ?? this.requiredFormat,
      submissionPortalUrl: submissionPortalUrl ?? this.submissionPortalUrl,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      evidenceUrl: evidenceUrl ?? this.evidenceUrl,
      confirmationReference:
          confirmationReference ?? this.confirmationReference,
    );
  }
}
