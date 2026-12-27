/// Event format for a hackathon.
enum EventFormat {
  online,
  offline,
  hybrid,
}

/// User's participation status in a hackathon.
enum ParticipationStatus {
  interested,
  registered,
  active,
  completed,
  withdrawn,
}

/// Represents a hackathon workspace and its event metadata.
class Hackathon {
  const Hackathon({
    required this.id,
    this.teamId,
    required this.name,
    this.organizer,
    this.description,
    this.websiteUrl,
    this.submissionUrl,
    required this.format,
    this.location,
    required this.timezone,
    this.startsAt,
    this.endsAt,
    required this.participationStatus,
    required this.createdAt,
    this.isDemo = false,
  });

  final String id;
  final String? teamId;
  final String name;
  final String? organizer;
  final String? description;
  final String? websiteUrl;
  final String? submissionUrl;
  final EventFormat format;
  final String? location;
  final String timezone;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final ParticipationStatus participationStatus;
  final DateTime createdAt;
  final bool isDemo;

  /// Returns a copy of this [Hackathon] with the given fields replaced.
  Hackathon copyWith({
    String? id,
    String? teamId,
    String? name,
    String? organizer,
    String? description,
    String? websiteUrl,
    String? submissionUrl,
    EventFormat? format,
    String? location,
    String? timezone,
    DateTime? startsAt,
    DateTime? endsAt,
    ParticipationStatus? participationStatus,
    DateTime? createdAt,
    bool? isDemo,
  }) {
    return Hackathon(
      id: id ?? this.id,
      teamId: teamId ?? this.teamId,
      name: name ?? this.name,
      organizer: organizer ?? this.organizer,
      description: description ?? this.description,
      websiteUrl: websiteUrl ?? this.websiteUrl,
      submissionUrl: submissionUrl ?? this.submissionUrl,
      format: format ?? this.format,
      location: location ?? this.location,
      timezone: timezone ?? this.timezone,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      participationStatus: participationStatus ?? this.participationStatus,
      createdAt: createdAt ?? this.createdAt,
      isDemo: isDemo ?? this.isDemo,
    );
  }
}
