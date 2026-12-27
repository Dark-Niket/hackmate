import '../../domain/models/team_member.dart';
import 'mock_data.dart';

/// Contract for authentication and current user profile access.
abstract class AuthRepository {
  UserProfile? getCurrentUser();

  /// Restores an existing authenticated session on startup, if any.
  Future<UserProfile?> restoreSession();

  List<TeamMember> getTeamMembers();

  /// Signs in with email and password.
  Future<UserProfile?> signInWithEmail({
    required String email,
    required String password,
  });

  /// Registers a new account with email and password.
  Future<UserProfile?> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  });

  /// Signs in with Google. Returns null if the user cancels the sign-in flow.
  Future<UserProfile?> signInWithGoogle();

  /// Attempts Android Credential Manager One-Tap / lightweight Google sign-in.
  /// Returns null if no saved credential is selected or supported.
  Future<UserProfile?> attemptLightweightGoogleSignIn();

  /// Signs out the current user.
  Future<void> signOut();
}

/// Mock implementation backed by [MockData].
class MockAuthRepository implements AuthRepository {
  const MockAuthRepository();

  @override
  UserProfile? getCurrentUser() => MockData.currentUser;

  @override
  Future<UserProfile?> restoreSession() async => MockData.currentUser;

  @override
  List<TeamMember> getTeamMembers() => List.unmodifiable(MockData.teamMembers);

  @override
  Future<UserProfile?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return MockData.currentUser;
  }

  @override
  Future<UserProfile?> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    return MockData.currentUser;
  }

  @override
  Future<UserProfile?> signInWithGoogle() async {
    // Mock: no real Google integration. Returns the demo user.
    return MockData.currentUser;
  }

  @override
  Future<UserProfile?> attemptLightweightGoogleSignIn() async {
    return null;
  }

  @override
  Future<void> signOut() async {
    // No-op for mock.
  }
}
