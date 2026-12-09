import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_pothos/main.dart';
import 'package:project_pothos/models/user_profile.dart';
import 'package:project_pothos/services/account_service.dart';

class FakeAccounts implements AccountService {
  final changes = StreamController<AccountUser?>.broadcast();
  UserProfile? profile;
  String? createdEmail;
  String? createdPassword;

  @override
  Stream<AccountUser?> get authChanges => changes.stream;

  @override
  Future<bool> createAccount(String email, String password) async {
    createdEmail = email;
    createdPassword = password;
    changes.add(AccountUser(id: 'user-1', email: email));
    return true;
  }

  @override
  Future<void> signIn(String email, String password) async {
    await createAccount(email, password);
  }

  @override
  Future<void> signInWithGoogle() async {
    await createAccount('google@example.com', '');
  }

  @override
  Future<void> signOut() async => changes.add(null);

  @override
  Future<UserProfile?> getProfile(String userId) async => profile;

  @override
  Stream<UserProfile?> watchProfile(String userId) => Stream.value(profile);

  @override
  Future<void> saveProfile(String userId, UserProfile profile) async {
    this.profile = profile;
  }
}

void main() {
  testWidgets('sign-in shows dashboard and sign-out restores account prompt', (
    tester,
  ) async {
    final accounts = FakeAccounts();
    addTearDown(accounts.changes.close);

    await tester.pumpWidget(ProjectPothos(accounts: accounts));
    accounts.changes.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Sign in or create an account'), findsOneWidget);

    await tester.tap(find.text('Sign in or create an account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'test@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text("Today's Progress"), findsOneWidget);
    expect(find.text('Create Profile'), findsNothing);
    expect(find.text('Sign in or create an account'), findsNothing);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Complete Profile'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in or create an account'), findsOneWidget);
  });

  testWidgets('profile loading errors are shown instead of an account prompt', (
    tester,
  ) async {
    final accounts = FailingProfileAccounts();
    addTearDown(accounts.changes.close);
    await tester.pumpWidget(ProjectPothos(accounts: accounts));
    accounts.changes.add(const AccountUser(id: 'user-1'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load your account profile.'), findsOneWidget);
    expect(find.text('Create Profile'), findsNothing);
  });

  testWidgets('signed-out profile offers account sign-in', (tester) async {
    final accounts = FakeAccounts();
    addTearDown(accounts.changes.close);
    await tester.pumpWidget(ProjectPothos(accounts: accounts));
    accounts.changes.add(null);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Keep your profile with your account'), findsOneWidget);
    await tester.ensureVisible(find.text('Sign in or create an account'));
    await tester.tap(find.text('Sign in or create an account'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('home profile creation registers with email and password', (
    tester,
  ) async {
    final accounts = FakeAccounts();
    addTearDown(accounts.changes.close);
    await tester.pumpWidget(ProjectPothos(accounts: accounts));
    accounts.changes.add(null);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Start your journey'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email and password.'), findsOneWidget);
    expect(accounts.createdEmail, isNull);

    await tester.enterText(find.byType(TextField).at(0), ' new@example.com ');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(accounts.createdEmail, 'new@example.com');
    expect(accounts.createdPassword, 'password');
    expect(find.text("Today's Progress"), findsOneWidget);
  });

  testWidgets('profile creation offers account and local paths', (
    tester,
  ) async {
    final accounts = FakeAccounts();
    addTearDown(accounts.changes.close);
    await tester.pumpWidget(ProjectPothos(accounts: accounts));
    accounts.changes.add(null);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Create Profile'));
    await tester.tap(find.text('Create Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Start your journey'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Email'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Password'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create local profile instead'));
    await tester.tap(find.text('Create local profile instead'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Name'), findsOneWidget);
  });

  testWidgets('registration explains email confirmation when required', (
    tester,
  ) async {
    final accounts = ConfirmationAccounts();
    addTearDown(accounts.changes.close);
    await tester.pumpWidget(ProjectPothos(accounts: accounts));
    accounts.changes.add(null);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'new@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(
      find.text('Check your email for a confirmation link, then sign in.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(ElevatedButton, 'Sign in'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
      '',
    );
    expect(find.text("Today's Progress"), findsNothing);
  });

  testWidgets('new accounts can save an account profile', (tester) async {
    final accounts = FakeAccounts();
    addTearDown(accounts.changes.close);
    await tester.pumpWidget(ProjectPothos(accounts: accounts));
    accounts.changes.add(null);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign in or create an account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'new@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text("Today's Progress"), findsOneWidget);
    expect(find.text('Create Profile'), findsNothing);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complete Profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Alex');
    await tester.enterText(find.byType(TextField).at(1), '30');
    await tester.enterText(find.byType(TextField).at(2), '2200');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(accounts.profile?.name, 'Alex');
    expect(accounts.profile?.dailyCalorieGoal, 2200);
    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('Create Profile'), findsNothing);
  });
}

class FailingProfileAccounts extends FakeAccounts {
  @override
  Stream<UserProfile?> watchProfile(String userId) =>
      Stream.error(Exception('Profile service unavailable'));
}

class ConfirmationAccounts extends FakeAccounts {
  @override
  Future<bool> createAccount(String email, String password) async => false;
}
