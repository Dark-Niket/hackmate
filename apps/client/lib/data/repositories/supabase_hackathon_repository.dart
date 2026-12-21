import '../../domain/models/hackathon.dart';
import '../../domain/models/milestone.dart';
import '../supabase_client.dart';

/// Supabase-backed repository for hackathons and milestones.
class SupabaseHackathonRepository {
  const SupabaseHackathonRepository();

  Future<List<Hackathon>> fetchHackathons() async {
    final rows = await supabase
        .from('hackathons')
        .select()
        .isFilter('archived_at', null)
        .order('created_at', ascending: false);

    return [for (final row in rows) _hackathonFromMap(row)];
  }

  Future<List<Milestone>> fetchMilestones() async {
    final rows = await supabase
        .from('milestones')
        .select()
        .order('due_at', ascending: true);

    return [for (final row in rows) _milestoneFromMap(row)];
  }

  Future<Hackathon> createHackathon(Hackathon hackathon, String userId) async {
    final inserted = await supabase
        .from('hackathons')
        .insert({
          'team_id': hackathon.teamId,
          'created_by': userId,
          'name': hackathon.name,
          'organizer': hackathon.organizer,
          'description': hackathon.description,
          'website_url': hackathon.websiteUrl,
          'submission_url': hackathon.submissionUrl,
          'format': hackathon.format.name,
          'location': hackathon.location,
          'timezone': hackathon.timezone,
          'starts_at': hackathon.startsAt?.toUtc().toIso8601String(),
          'ends_at': hackathon.endsAt?.toUtc().toIso8601String(),
          'participation_status': hackathon.participationStatus.name,
        })
        .select()
        .single();

    return _hackathonFromMap(inserted);
  }

  Future<Hackathon> updateHackathon(Hackathon hackathon) async {
    final updated = await supabase
        .from('hackathons')
        .update({
          'name': hackathon.name,
          'organizer': hackathon.organizer,
          'description': hackathon.description,
          'website_url': hackathon.websiteUrl,
          'submission_url': hackathon.submissionUrl,
          'format': hackathon.format.name,
          'location': hackathon.location,
          'timezone': hackathon.timezone,
          'starts_at': hackathon.startsAt?.toUtc().toIso8601String(),
          'ends_at': hackathon.endsAt?.toUtc().toIso8601String(),
          'participation_status': hackathon.participationStatus.name,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', hackathon.id)
        .select()
        .single();

    return _hackathonFromMap(updated);
  }

  Future<Milestone> createMilestone(Milestone milestone) async {
    final inserted = await supabase
        .from('milestones')
        .insert({
          'hackathon_id': milestone.hackathonId,
          'title': milestone.title,
          'category': _categoryToDb(milestone.category),
          'description': milestone.description,
          'due_at': milestone.dueAt.toUtc().toIso8601String(),
          'timezone': milestone.timezone,
          'source_url': milestone.sourceUrl,
          'source_note': milestone.sourceNote,
          'required_format': milestone.requiredFormat,
          'submission_portal_url': milestone.submissionPortalUrl,
          'owner_user_id': milestone.ownerUserId,
          'status': _milestoneStatusToDb(milestone.status),
        })
        .select()
        .single();

    return _milestoneFromMap(inserted);
  }

  Future<Milestone> updateMilestone(Milestone milestone) async {
    final updated = await supabase
        .from('milestones')
        .update({
          'title': milestone.title,
          'category': _categoryToDb(milestone.category),
          'description': milestone.description,
          'due_at': milestone.dueAt.toUtc().toIso8601String(),
          'timezone': milestone.timezone,
          'source_url': milestone.sourceUrl,
          'source_note': milestone.sourceNote,
          'required_format': milestone.requiredFormat,
          'submission_portal_url': milestone.submissionPortalUrl,
          'owner_user_id': milestone.ownerUserId,
          'status': _milestoneStatusToDb(milestone.status),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', milestone.id)
        .select()
        .single();

    return _milestoneFromMap(updated);
  }

  /// Calls the trusted `record_milestone_submission` RPC for `submitted` or
  /// `confirmed` transitions.
  Future<void> recordMilestoneSubmission({
    required String milestoneId,
    required MilestoneStatus status,
    String? evidenceUrl,
    String? confirmationReference,
  }) async {
    final params = <String, dynamic>{
      'p_milestone_id': milestoneId,
      'p_status': _milestoneStatusToDb(status),
    };
    if (evidenceUrl != null && evidenceUrl.isNotEmpty) {
      params['p_evidence_url'] = evidenceUrl;
    }
    if (confirmationReference != null && confirmationReference.isNotEmpty) {
      params['p_confirmation_reference'] = confirmationReference;
    }

    final result = await supabase.rpc<Map<String, dynamic>>(
      'record_milestone_submission',
      params: params,
    );

    if (result.containsKey('error')) {
      throw StateError(
        result['message'] as String? ?? 'Milestone submission failed',
      );
    }
  }

  static Hackathon _hackathonFromMap(Map<String, dynamic> map) {
    return Hackathon(
      id: map['id'] as String,
      teamId: map['team_id'] as String?,
      name: map['name'] as String? ?? '',
      organizer: map['organizer'] as String?,
      description: map['description'] as String?,
      websiteUrl: map['website_url'] as String?,
      submissionUrl: map['submission_url'] as String?,
      format: EventFormat.values.firstWhere(
        (e) => e.name == map['format'],
        orElse: () => EventFormat.online,
      ),
      location: map['location'] as String?,
      timezone: map['timezone'] as String? ?? 'UTC',
      startsAt: _parseDate(map['starts_at']),
      endsAt: _parseDate(map['ends_at']),
      participationStatus: ParticipationStatus.values.firstWhere(
        (e) => e.name == map['participation_status'],
        orElse: () => ParticipationStatus.interested,
      ),
      createdAt: _parseDate(map['created_at']) ?? DateTime.now().toUtc(),
    );
  }

  static Milestone _milestoneFromMap(Map<String, dynamic> map) {
    return Milestone(
      id: map['id'] as String,
      hackathonId: map['hackathon_id'] as String,
      title: map['title'] as String? ?? '',
      category: _categoryFromDb(map['category'] as String?),
      description: map['description'] as String?,
      dueAt: _parseDate(map['due_at']) ?? DateTime.now().toUtc(),
      timezone: map['timezone'] as String? ?? 'UTC',
      sourceUrl: map['source_url'] as String?,
      sourceNote: map['source_note'] as String?,
      requiredFormat: map['required_format'] as String?,
      submissionPortalUrl: map['submission_portal_url'] as String?,
      ownerUserId: map['owner_user_id'] as String?,
      status: _milestoneStatusFromDb(map['status'] as String?),
      submittedAt: _parseDate(map['submitted_at']),
      evidenceUrl: map['evidence_url'] as String?,
      confirmationReference: map['confirmation_reference'] as String?,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value)?.toUtc();
    }
    return null;
  }

  static String _milestoneStatusToDb(MilestoneStatus status) {
    switch (status) {
      case MilestoneStatus.notStarted:
        return 'not_started';
      case MilestoneStatus.inProgress:
        return 'in_progress';
      case MilestoneStatus.readyToSubmit:
        return 'ready_to_submit';
      case MilestoneStatus.submitted:
        return 'submitted';
      case MilestoneStatus.confirmed:
        return 'confirmed';
    }
  }

  static MilestoneStatus _milestoneStatusFromDb(String? status) {
    switch (status) {
      case 'not_started':
        return MilestoneStatus.notStarted;
      case 'in_progress':
        return MilestoneStatus.inProgress;
      case 'ready_to_submit':
        return MilestoneStatus.readyToSubmit;
      case 'submitted':
        return MilestoneStatus.submitted;
      case 'confirmed':
        return MilestoneStatus.confirmed;
      default:
        return MilestoneStatus.notStarted;
    }
  }

  static String _categoryToDb(MilestoneCategory category) {
    switch (category) {
      case MilestoneCategory.registration:
        return 'registration';
      case MilestoneCategory.teamFormation:
        return 'team_formation';
      case MilestoneCategory.problemStatement:
        return 'problem_statement';
      case MilestoneCategory.ideaAbstract:
        return 'idea_abstract';
      case MilestoneCategory.pptSubmission:
        return 'ppt_submission';
      case MilestoneCategory.shortlisting:
        return 'shortlisting';
      case MilestoneCategory.prototypeCheckpoint:
        return 'prototype_checkpoint';
      case MilestoneCategory.sourceCode:
        return 'source_code';
      case MilestoneCategory.demoVideo:
        return 'demo_video';
      case MilestoneCategory.finalPresentation:
        return 'final_presentation';
      case MilestoneCategory.finalSubmission:
        return 'final_submission';
      case MilestoneCategory.custom:
        return 'custom';
    }
  }

  static MilestoneCategory _categoryFromDb(String? category) {
    switch (category) {
      case 'registration':
        return MilestoneCategory.registration;
      case 'team_formation':
        return MilestoneCategory.teamFormation;
      case 'problem_statement':
        return MilestoneCategory.problemStatement;
      case 'idea_abstract':
        return MilestoneCategory.ideaAbstract;
      case 'ppt_submission':
        return MilestoneCategory.pptSubmission;
      case 'shortlisting':
        return MilestoneCategory.shortlisting;
      case 'prototype_checkpoint':
        return MilestoneCategory.prototypeCheckpoint;
      case 'source_code':
        return MilestoneCategory.sourceCode;
      case 'demo_video':
        return MilestoneCategory.demoVideo;
      case 'final_presentation':
        return MilestoneCategory.finalPresentation;
      case 'final_submission':
        return MilestoneCategory.finalSubmission;
      default:
        return MilestoneCategory.custom;
    }
  }
}
