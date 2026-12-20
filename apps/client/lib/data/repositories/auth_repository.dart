import '../../domain/models/team_member.dart';
import 'mock_data.dart';

/// Contract for authentication and current user profile access.
abstract class AuthRepository {
  UserProfile? getCurrentUser();

  List<TeamMember> getTeamMembers();

  /// Signs in with Google. Returns null if the user cancels the sign-in flow.
  Future<UserProfile?> signInWithGoogle();

  /// Signs out the current user.
  Future<void> signOut();
}

/// Mock implementation backed by [MockData].
class MockAuthRepository implements AuthRepository {
  const MockAuthRepository();

  @override
  UserProfile? getCurrentUser() => MockData.currentUser;

  @override
  List<TeamMember> getTeamMembers() => List.unmodifiable(MockData.teamMembers);

  @override
  Future<UserProfile?> signInWithGoogle() async {
    // Mock: no real Google integration. Returns the demo user.
    return MockData.currentUser;
  }

  @override
  Future<void> signOut() async {
    // No-op for mock.
  }
}
