import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:project_pothos/models/user_profile.dart';
import 'package:project_pothos/services/account_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('profile reads and writes use the Supabase profile schema', () async {
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'user_id': 'user-1',
              'name': 'Alex',
              'age': 30,
              'gender': 'Other',
              'daily_calorie_goal': 2200,
              'level': 2,
              'xp': 50,
            }),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        return http.Response('', 201, request: request);
      }),
    );
    addTearDown(client.dispose);
    final service = SupabaseAccountService(client);

    final profile = await service.getProfile('user-1');
    expect(profile?.name, 'Alex');
    expect(profile?.dailyCalorieGoal, 2200);
    expect(profile?.level, 2);
    expect(requests.single.url.queryParameters['user_id'], 'eq.user-1');

    await service.saveProfile(
      'user-1',
      UserProfile(
        name: 'Alex',
        age: 30,
        gender: 'Other',
        dailyCalorieGoal: 2200,
        level: 2,
        xp: 50,
      ),
    );
    expect(jsonDecode(requests.last.body), {
      'user_id': 'user-1',
      'name': 'Alex',
      'age': 30,
      'gender': 'Other',
      'daily_calorie_goal': 2200,
      'level': 2,
      'xp': 50,
    });
  });

  test('registration without a session requires email confirmation', () async {
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      authOptions: AuthClientOptions(pkceAsyncStorage: MemoryAuthStorage()),
      httpClient: MockClient((request) async {
        expect(request.url.path, '/auth/v1/signup');
        expect(jsonDecode(request.body)['email'], 'new@example.com');
        return http.Response(
          jsonEncode({
            'id': 'user-1',
            'aud': 'authenticated',
            'app_metadata': <String, dynamic>{},
            'user_metadata': <String, dynamic>{},
            'created_at': '2026-01-01T00:00:00Z',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(client.dispose);

    expect(
      await SupabaseAccountService(client)
          .createAccount('new@example.com', 'password'),
      isFalse,
    );
  });
}

class MemoryAuthStorage extends GotrueAsyncStorage {
  final Map<String, String> values = {};

  @override
  Future<String?> getItem({required String key}) async => values[key];

  @override
  Future<void> setItem({required String key, required String value}) async {
    values[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    values.remove(key);
  }
}
