import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/features/auth/domain/auth_exceptions.dart';
import 'package:mental_zen/features/auth/domain/auth_repository.dart';
import 'package:mental_zen/features/auth/domain/auth_state.dart';
import 'package:mental_zen/features/auth/domain/auth_validators.dart';
import 'package:mental_zen/features/auth/domain/user_entity.dart';
import 'package:mental_zen/features/auth/ui/signin_screen.dart';

class _TestAuthRepo implements AuthRepository {
  final _controller = StreamController<UserEntity?>.broadcast();
  UserEntity? _user;
  bool googleTapped = false;
  bool shouldCancelGoogle = false;

  @override
  Stream<UserEntity?> get authStateChanges => _controller.stream;

  @override
  UserEntity? get currentUser => _user;

  @override
  Future<UserEntity> signInWithEmailPassword(
    String email,
    String password,
  ) async {
    _user = UserEntity(uid: 'u1', email: email);
    return _user!;
  }

  @override
  Future<UserEntity> signUpWithEmailPassword(
    String email,
    String password,
  ) async {
    _user = UserEntity(uid: 'u1', email: email);
    return _user!;
  }

  @override
  Future<UserEntity> signInWithGoogle() async {
    googleTapped = true;
    if (shouldCancelGoogle) {
      throw AuthException.fromFirebaseCode('google-sign-in-cancelled');
    }
    _user = const UserEntity(uid: 'g1', email: 'student@gmail.com');
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<void> signOut() async {
    _user = null;
  }
}

void main() {
  group('Auth Domain - UserEntity', () {
    test('Happy path: instantiates UserEntity with required fields', () {
      const user = UserEntity(
        uid: 'user_123',
        email: 'student@example.edu',
        displayName: 'Student Tester',
      );

      expect(user.uid, equals('user_123'));
      expect(user.email, equals('student@example.edu'));
      expect(user.displayName, equals('Student Tester'));
    });
  });

  group('Auth Domain - Validators', () {
    test('Happy path: valid email and password return null (no error)', () {
      expect(AuthValidators.validateEmail('user@domain.com'), isNull);
      expect(AuthValidators.validatePassword('validpass123'), isNull);
    });

    test(
      'Invalid input: malformed or empty email returns validation error string',
      () {
        expect(
          AuthValidators.validateEmail(''),
          equals('Email cannot be empty'),
        );
        expect(
          AuthValidators.validateEmail('invalid-email'),
          equals('Please enter a valid email address'),
        );
        expect(
          AuthValidators.validateEmail('test@'),
          equals('Please enter a valid email address'),
        );
      },
    );

    test('Boundary: password with exactly 6 characters succeeds; 5 characters fails', () {
      // 6 chars is the Firebase Auth minimum requirement
      expect(AuthValidators.validatePassword('123456'), isNull);
      expect(
        AuthValidators.validatePassword('12345'),
        equals('Password must be at least 6 characters'),
      );
    });

    test('Failure branch: AuthException maps platform error codes to typed domain exceptions', () {
      final userNotFound = AuthException.fromFirebaseCode('user-not-found');
      expect(userNotFound, isA<UserNotFoundException>());
      expect(userNotFound.message, equals('No account found with this email.'));

      final wrongPassword = AuthException.fromFirebaseCode('wrong-password');
      expect(wrongPassword, isA<InvalidCredentialsException>());
      expect(
        wrongPassword.message,
        equals('Incorrect password. Please try again.'),
      );

      final networkTimeout = AuthException.fromFirebaseCode(
        'network-request-failed',
      );
      expect(networkTimeout, isA<NetworkAuthException>());
      expect(
        networkTimeout.message,
        equals('Network connection lost. Please check your internet.'),
      );

      final unknown = AuthException.fromFirebaseCode('unknown-error');
      expect(unknown, isA<AuthException>());
      expect(
        unknown.message,
        equals('Authentication failed. Please try again.'),
      );

      final cancelled = AuthException.fromFirebaseCode(
        'google-sign-in-cancelled',
      );
      expect(cancelled.message, equals('Google sign-in was cancelled.'));
    });

    testWidgets('Continue with Google triggers signInWithGoogle', (
      tester,
    ) async {
      final repo = _TestAuthRepo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: SignInScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      expect(repo.googleTapped, isTrue);
    });
  });
}
