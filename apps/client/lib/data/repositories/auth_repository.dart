import '../../domain/models/team_member.dart';
import 'mock_data.dart';

/// Contract for authentication and current user profile access.
abstract class AuthRepository {
  UserProfile? getCurrentUser();

  List<TeamMember> getTeamMembers();
}

/// Mock implementation backed by [MockData].
class MockAuthRepository implements AuthRepository {
  const MockAuthRepository();

  @override
  UserProfile? getCurrentUser() => MockData.currentUser;

  @override
  List<TeamMember> getTeamMembers() => List.unmodifiable(MockData.teamMembers);
}
