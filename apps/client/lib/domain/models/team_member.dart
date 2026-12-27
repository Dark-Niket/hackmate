/// Role of a member within a hackathon team.
enum TeamRole {
  owner,
  admin,
  member,
  viewer,
}

/// A member of a hackathon team.
class TeamMember {
  const TeamMember({
    required this.id,
    required this.displayName,
    required this.email,
    required this.role,
    required this.timezone,
    this.githubLogin,
  });

  final String id;
  final String displayName;
  final String email;
  final TeamRole role;
  final String timezone;
  final String? githubLogin;
}

/// Profile and preferences of the currently authenticated user.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    required this.email,
    required this.timezone,
    required this.notificationsEnabled,
  });

  final String id;
  final String displayName;
  final String email;
  final String timezone;
  final bool notificationsEnabled;

  /// Returns a copy of this [UserProfile] with the given fields replaced.
  UserProfile copyWith({
    String? id,
    String? displayName,
    String? email,
    String? timezone,
    bool? notificationsEnabled,
  }) {
    return UserProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      timezone: timezone ?? this.timezone,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    );
  }
}
