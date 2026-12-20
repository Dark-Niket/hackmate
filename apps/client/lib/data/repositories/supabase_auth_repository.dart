import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/team_member.dart';
import '../supabase_client.dart';
import 'auth_repository.dart';

/// Real Supabase-backed authentication implementation.
///
/// Google Sign-In obtains an ID token which is exchanged for a Supabase
/// session via `signInWithIdToken`. The Supabase user JWT drives RLS and the
/// trusted RPCs. Profile data is read from the `profiles` table.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository() {
    _googleSignIn.onCurrentUserChanged.listen((_) {
      // Reactive sign-out detection is handled by Supabase auth state changes.
    });
  }

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: <String>['email', 'profile'],
    serverClientId: const String.fromEnvironment(
      'GOOGLE_WEB_CLIENT_ID',
      defaultValue: '',
    ),
  );

  UserProfile? _profile;

  @override
  UserProfile? getCurrentUser() => _profile;

  @override
  List<TeamMember> getTeamMembers() => _profile == null
      ? const []
      : _teamMembersCache[_profile!.id] ?? const [];

  final Map<String, List<TeamMember>> _teamMembersCache = {};

  @override
  Future<UserProfile?> signInWithGoogle() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) {
        return null;
      }

      final googleAuth = await account.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null) {
        throw Exception('Google sign-in returned no ID token.');
      }

      final response = await supabase.auth.signInWithIdToken(
        idToken: idToken,
        provider: 'google',
      );
      final user = response.user;
      if (user == null) {
        throw Exception('Supabase sign-in returned no user.');
      }

      _profile = await _fetchOrCreateProfile(user);
      await _loadTeamMembers(user.id);
      return _profile;
    } on Exception catch (error) {
      throw Exception('Google sign-in failed: $error');
    }
  }

  Future<UserProfile?> _fetchOrCreateProfile(
    AuthUser user,
  ) async {
    final profileData = await supabase
        .from('profiles')
        .select('id, display_name, timezone, created_at, updated_at')
        .eq('id', user.id)
        .maybeSingle();

    if (profileData != null && profileData['id'] != null) {
      return UserProfile(
        id: profileData['id'] as String,
        displayName: profileData['display_name'] as String? ?? user.email ?? '',
        email: user.email ?? '',
        timezone: profileData['timezone'] as String? ?? 'UTC',
        notificationsEnabled: true,
      );
    }

    // No profile exists yet: create one from the Supabase auth user metadata.
    final displayName = user.userMetadata?['full_name'] ??
        user.userMetadata?['name'] ??
        user.email?.split('@').first ??
        'User';
    final email = user.email ?? '';

    await supabase.from('profiles').insert({
      'id': user.id,
      'display_name': displayName,
      'timezone': 'UTC',
    });

    return UserProfile(
      id: user.id,
      displayName: displayName,
      email: email,
      timezone: 'UTC',
      notificationsEnabled: true,
    );
  }

  Future<void> _loadTeamMembers(String userId) async {
    final memberships = await supabase
        .from('team_members')
        .select('team_id, role, joined_at, teams(name, slug)')
        .eq('user_id', userId);

    final members = <TeamMember>[];
    for (final m in memberships) {
      final team = m['teams'] as Map<String, dynamic>?;
      members.add(
        TeamMember(
          id: userId,
          displayName: _profile?.displayName ?? '',
          email: _profile?.email ?? '',
          role: _parseRole(m['role'] as String?),
          timezone: _profile?.timezone ?? 'UTC',
          githubLogin: null,
        ),
      );
    }

    _teamMembersCache[userId] = members;
  }

  TeamRole _parseRole(String? role) {
    switch (role) {
      case 'owner':
        return TeamRole.owner;
      case 'admin':
        return TeamRole.admin;
      case 'member':
        return TeamRole.member;
      case 'viewer':
        return TeamRole.viewer;
      default:
        return TeamRole.member;
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Google sign-out failure must not block Supabase sign-out.
    }
    await supabase.auth.signOut();
    _profile = null;
    _teamMembersCache.clear();
  }
}
