import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../../domain/models/team_member.dart';
import '../supabase_client.dart';
import 'auth_repository.dart';

/// Real Supabase-backed authentication implementation.
///
/// Uses `google_sign_in` v7+ on all platforms, which delegates to Android
/// Credential Manager on Android for the modern bottom modal sheet.
class SupabaseAuthRepository implements AuthRepository {
  bool _googleInitialized = false;

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    final webClientId = AppConfig.googleWebClientId.trim();
    await GoogleSignIn.instance.initialize(
      // Android uses serverClientId (Web OAuth client) to mint an ID token.
      // On web we also pass it as clientId for consistency.
      clientId: kIsWeb && webClientId.isNotEmpty ? webClientId : null,
      serverClientId: webClientId.isEmpty ? null : webClientId,
    );
    _googleInitialized = true;
  }

  UserProfile? _profile;
  final Map<String, List<TeamMember>> _teamMembersCache = {};

  @override
  UserProfile? getCurrentUser() => _profile;

  @override
  Future<UserProfile?> restoreSession() async {
    if (_profile != null) return _profile;
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return null;
      _profile = await _fetchOrCreateProfile(user);
      await _loadTeamMembers(user.id);
      return _profile;
    } catch (_) {
      return null;
    }
  }

  @override
  List<TeamMember> getTeamMembers() =>
      _profile == null ? const [] : _teamMembersCache[_profile!.id] ?? const [];

  @override
  Future<UserProfile?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw Exception('Sign-in returned no user.');
      }
      _profile = await _fetchOrCreateProfile(user);
      await _loadTeamMembers(user.id);
      return _profile;
    } on AuthException catch (error) {
      throw Exception(error.message);
    } on Exception catch (error) {
      throw Exception('Email sign-in failed: $error');
    }
  }

  @override
  Future<UserProfile?> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final trimmedName = displayName?.trim();
      final response = await supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: trimmedName != null && trimmedName.isNotEmpty
            ? {'full_name': trimmedName}
            : null,
      );
      final user = response.user;
      if (user == null) {
        throw Exception('Sign-up returned no user.');
      }
      if (response.session == null) {
        throw Exception(
          'Account created. Check your email to confirm before signing in.',
        );
      }
      _profile = await _fetchOrCreateProfile(user);
      await _loadTeamMembers(user.id);
      return _profile;
    } on AuthException catch (error) {
      throw Exception(error.message);
    } on Exception catch (error) {
      throw Exception('Sign-up failed: $error');
    }
  }

  @override
  Future<UserProfile?> attemptLightweightGoogleSignIn() async {
    try {
      if (AppConfig.supabasePublishableKey.isEmpty ||
          AppConfig.googleWebClientId.isEmpty) {
        return null;
      }
      await _ensureGoogleInitialized();
      final attempt = GoogleSignIn.instance.attemptLightweightAuthentication();
      final account = attempt == null ? null : await attempt;
      if (account == null) return null;
      return _completeGoogleSignIn(account);
    } catch (_) {
      // Lightweight sign-in is opportunistic; never block or show errors.
      return null;
    }
  }

  @override
  Future<UserProfile?> signInWithGoogle() async {
    try {
      AppConfig.validate();
      await _ensureGoogleInitialized();

      // Prefer Android Credential Manager bottom sheet (`attemptLightweightAuthentication`)
      // when the user taps "Continue with Google", falling back to full
      // interactive `authenticate()` if no saved credential is available.
      GoogleSignInAccount? account;
      try {
        final attempt =
            GoogleSignIn.instance.attemptLightweightAuthentication();
        if (attempt != null) {
          account = await attempt;
        }
      } on GoogleSignInException catch (error) {
        if (error.code == GoogleSignInExceptionCode.canceled) {
          return null;
        }
      } catch (_) {
        // Fall back to explicit interactive authenticate() below.
      }

      if (account == null) {
        try {
          account = await GoogleSignIn.instance.authenticate();
        } on GoogleSignInException catch (error) {
          if (error.code == GoogleSignInExceptionCode.canceled) {
            return null;
          }
          rethrow;
        }
      }

      return await _completeGoogleSignIn(account);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      throw Exception(
        'Google sign-in failed (${error.code.name}): ${error.description ?? error}',
      );
    } on AuthException catch (error) {
      throw Exception(error.message);
    } catch (error) {
      throw Exception('Google sign-in failed: $error');
    }
  }

  Future<UserProfile?> _completeGoogleSignIn(
    GoogleSignInAccount account,
  ) async {
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw Exception(
        'Google sign-in returned no ID token. Check GOOGLE_WEB_CLIENT_ID '
        'and the Google Cloud / Supabase OAuth configuration.',
      );
    }

    // Request profile/email scopes so Supabase receives a complete identity
    // token context. The access token is included when available.
    String? accessToken;
    try {
      const scopes = <String>['email', 'profile'];
      final authorization =
          await account.authorizationClient.authorizationForScopes(scopes) ??
              await account.authorizationClient.authorizeScopes(scopes);
      accessToken = authorization.accessToken;
    } catch (_) {
      // Access token is optional for Supabase ID-token sign-in; continue.
    }

    final response = await supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );
    final user = response.user;
    if (user == null) {
      throw Exception('Supabase sign-in returned no user.');
    }

    _profile = await _fetchOrCreateProfile(user);
    try {
      await _loadTeamMembers(user.id);
    } catch (_) {
      // Team loading failure must not block user sign-in.
    }
    return _profile;
  }

  Future<UserProfile?> _fetchOrCreateProfile(User user) async {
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
    final displayName = (user.userMetadata?['full_name'] ??
        user.userMetadata?['name'] ??
        user.email?.split('@').first ??
        'User') as String;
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
    final myMemberships = await supabase
        .from('team_members')
        .select('team_id, role')
        .eq('user_id', userId);

    final teamIds = <String>[
      for (final m in myMemberships)
        if (m['team_id'] is String) m['team_id'] as String,
    ];

    if (teamIds.isEmpty) {
      _teamMembersCache[userId] = [
        if (_profile != null)
          TeamMember(
            id: _profile!.id,
            displayName: _profile!.displayName,
            email: _profile!.email,
            role: TeamRole.owner,
            timezone: _profile!.timezone,
            githubLogin: null,
          ),
      ];
      return;
    }

    final allMemberships = await supabase
        .from('team_members')
        .select('user_id, role')
        .inFilter('team_id', teamIds);

    final memberRoles = <String, TeamRole>{};
    for (final row in allMemberships) {
      final memberId = row['user_id'] as String?;
      if (memberId == null) continue;
      memberRoles.putIfAbsent(
        memberId,
        () => _parseRole(row['role'] as String?),
      );
    }

    final memberIds = memberRoles.keys.toList();
    final profilesById = <String, Map<String, dynamic>>{};
    if (memberIds.isNotEmpty) {
      final profiles = await supabase
          .from('profiles')
          .select('id, display_name, timezone')
          .inFilter('id', memberIds);
      for (final p in profiles) {
        final pid = p['id'] as String?;
        if (pid != null) profilesById[pid] = p;
      }
    }

    _teamMembersCache[userId] = [
      for (final entry in memberRoles.entries)
        TeamMember(
          id: entry.key,
          displayName: (profilesById[entry.key]?['display_name'] as String?) ??
              (entry.key == userId
                  ? (_profile?.displayName ?? 'You')
                  : 'Teammate'),
          email: entry.key == userId ? (_profile?.email ?? '') : '',
          role: entry.value,
          timezone: (profilesById[entry.key]?['timezone'] as String?) ?? 'UTC',
          githubLogin: null,
        ),
    ];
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
    _profile = null;
    _teamMembersCache.clear();
    try {
      if (_googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {
      // Google sign-out failure must not block Supabase sign-out.
    }
    try {
      await supabase.auth.signOut();
    } catch (_) {
      // Local session is already cleared; ignore network sign-out failures.
    }
  }
}
