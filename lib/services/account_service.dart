import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';

class AccountUser {
  const AccountUser({required this.id, this.email, this.displayName});

  final String id;
  final String? email;
  final String? displayName;
}

abstract class AccountService {
  Stream<AccountUser?> get authChanges;

  Future<void> signIn(String email, String password);
  Future<bool> createAccount(String email, String password);
  Future<void> signInWithGoogle();
  Future<void> signOut();
  Stream<UserProfile?> watchProfile(String userId);
  Future<UserProfile?> getProfile(String userId);
  Future<void> saveProfile(String userId, UserProfile profile);
}

class SupabaseAccountService implements AccountService {
  SupabaseAccountService(this._client);

  final SupabaseClient _client;

  @override
  Stream<AccountUser?> get authChanges =>
      _client.auth.onAuthStateChange.map((state) {
        final user = state.session?.user;
        if (user == null) return null;
        final name = user.userMetadata?['full_name'];
        return AccountUser(
          id: user.id,
          email: user.email,
          displayName: name is String ? name : null,
        );
      });

  @override
  Future<void> signIn(String email, String password) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<bool> createAccount(String email, String password) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
    );
    if (response.user == null) {
      throw const AuthException('Account creation returned no user.');
    }
    return response.session != null;
  }

  @override
  Future<void> signInWithGoogle() async {
    final launched = await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: '${Uri.base.origin}${Uri.base.path}',
    );
    if (!launched) {
      throw const AuthException('Could not open Google sign-in.');
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  UserProfile _profileFromRow(Map<String, dynamic> row) => UserProfile(
    name: row['name'] as String,
    age: row['age'] as int,
    gender: row['gender'] as String,
    dailyCalorieGoal: row['daily_calorie_goal'] as int,
    level: row['level'] as int,
    xp: row['xp'] as int,
  );

  @override
  Stream<UserProfile?> watchProfile(String userId) => _client
      .from('profiles')
      .stream(primaryKey: ['user_id'])
      .eq('user_id', userId)
      .map((rows) => rows.isEmpty ? null : _profileFromRow(rows.single));

  @override
  Future<UserProfile?> getProfile(String userId) async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    return row == null ? null : _profileFromRow(row);
  }

  @override
  Future<void> saveProfile(String userId, UserProfile profile) async {
    await _client.from('profiles').upsert({
      'user_id': userId,
      'name': profile.name,
      'age': profile.age,
      'gender': profile.gender,
      'daily_calorie_goal': profile.dailyCalorieGoal,
      'level': profile.level,
      'xp': profile.xp,
    });
  }
}
