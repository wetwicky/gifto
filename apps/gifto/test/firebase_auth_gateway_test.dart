import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifto/auth/auth_gateway.dart';

void main() {
  late _FakeAuth auth;
  late FirebaseAuthGateway gateway;

  setUp(() {
    auth = _FakeAuth();
    gateway = FirebaseAuthGateway(auth);
  });

  group('freshIdToken', () {
    test('forces a refresh, so email_verified is current', () async {
      auth.currentUser = _FakeUser(token: 'fresh-token');

      final token = await gateway.freshIdToken();

      expect(token, 'fresh-token');
      expect(auth.currentUser!.forceRefreshRequests, [true]);
    });

    test('without a signed-in user it throws', () async {
      expect(gateway.freshIdToken(), throwsStateError);
    });
  });

  group('reloadEmailVerified', () {
    test('reloads the user, then reads the flag', () async {
      auth.currentUser = _FakeUser(verifiedAfterReload: true);

      expect(await gateway.reloadEmailVerified(), isTrue);
      expect(auth.currentUser!.reloads, 1);
    });

    test('is false while the email is not verified', () async {
      auth.currentUser = _FakeUser();

      expect(await gateway.reloadEmailVerified(), isFalse);
    });

    test('is false without a signed-in user', () async {
      expect(await gateway.reloadEmailVerified(), isFalse);
    });
  });

  group('signedInUser', () {
    test('follows Firebase: the account while signed in, null after', () async {
      auth.states = Stream.fromIterable([
        _FakeUser(email: 'marie@example.com'),
        null,
      ]);

      final users = await gateway.signedInUser().toList();

      expect(users, hasLength(2));
      expect(users.first?.email, 'marie@example.com');
      expect(users.last, isNull);
    });
  });

  group('signOut', () {
    test('ends the Firebase session', () async {
      await gateway.signOut();

      expect(auth.signOuts, 1);
    });
  });

  group('signIn', () {
    test('signs in with the email and password, reloads, and reports a '
        'verified email', () async {
      final user = _FakeUser(verifiedAfterReload: true);
      auth.signedIn = user;

      final outcome = await gateway.signIn(
        email: 'marie@example.com',
        password: 'correct horse battery',
      );

      expect(outcome, SignInOutcome.signedInVerified);
      expect(auth.signedInWith, ('marie@example.com', 'correct horse battery'));
      expect(user.reloads, 1);
    });

    test('reports an email that is not verified yet', () async {
      auth.signedIn = _FakeUser();

      final outcome = await gateway.signIn(
        email: 'marie@example.com',
        password: 'correct horse battery',
      );

      expect(outcome, SignInOutcome.signedInUnverified);
    });

    test('when the reload fails, falls back to the cached flag', () async {
      auth.signedIn = _FakeUser(
        reloadError: FirebaseAuthException(code: 'network-request-failed'),
      );

      expect(
        await gateway.signIn(email: 'a@example.test', password: 'x'),
        SignInOutcome.signedInUnverified,
      );
    });

    const codes = {
      'invalid-credential': SignInOutcome.invalidCredentials,
      'INVALID_LOGIN_CREDENTIALS': SignInOutcome.invalidCredentials,
      'wrong-password': SignInOutcome.invalidCredentials,
      'user-not-found': SignInOutcome.invalidCredentials,
      'user-disabled': SignInOutcome.invalidCredentials,
      'invalid-email': SignInOutcome.invalidEmail,
      'too-many-requests': SignInOutcome.tooManyRequests,
      'network-request-failed': SignInOutcome.networkFailed,
      'operation-not-allowed': SignInOutcome.failed,
      'internal-error': SignInOutcome.failed,
    };
    codes.forEach((code, expected) {
      test('maps $code to ${expected.name}', () async {
        auth.signInError = FirebaseAuthException(code: code);

        final outcome = await gateway.signIn(
          email: 'a@example.test',
          password: 'x',
        );

        expect(outcome, expected);
      });
    });

    test('maps an error that is not from Firebase to failed', () async {
      auth.signInError = StateError('channel closed');

      expect(
        await gateway.signIn(email: 'a@example.test', password: 'x'),
        SignInOutcome.failed,
      );
    });
  });

  group('resendVerificationEmail', () {
    test('sends the verification email again to the signed-in user', () async {
      final user = _FakeUser();
      auth.currentUser = user;

      await gateway.resendVerificationEmail();

      expect(user.verificationEmails, 1);
    });

    test('without a signed-in user it throws', () async {
      expect(gateway.resendVerificationEmail(), throwsStateError);
    });
  });

  group('createAccount', () {
    test('creates the account and sends the verification email', () async {
      final user = _FakeUser();
      auth.created = user;

      final outcome = await gateway.createAccount(
        email: 'a@example.test',
        password: 'long enough password',
      );

      expect(outcome, CreateAccountOutcome.created);
      expect(auth.createdWith, 'a@example.test');
      expect(user.verificationEmails, 1);
    });

    const codes = {
      'email-already-in-use': CreateAccountOutcome.emailAlreadyInUse,
      'invalid-email': CreateAccountOutcome.invalidEmail,
      'weak-password': CreateAccountOutcome.weakPassword,
      'password-does-not-meet-requirements': CreateAccountOutcome.weakPassword,
      'network-request-failed': CreateAccountOutcome.failed,
      'too-many-requests': CreateAccountOutcome.failed,
    };
    codes.forEach((code, expected) {
      test('maps $code to ${expected.name}', () async {
        auth.createError = FirebaseAuthException(code: code);

        final outcome = await gateway.createAccount(
          email: 'a@example.test',
          password: 'x',
        );

        expect(outcome, expected);
      });
    });
  });
}

/// Only what [FirebaseAuthGateway] touches; anything else is a test error.
class _FakeAuth implements FirebaseAuth {
  @override
  _FakeUser? currentUser;

  _FakeUser? created;
  FirebaseAuthException? createError;
  String? createdWith;
  _FakeUser? signedIn;
  Object? signInError;
  (String, String)? signedInWith;
  Stream<_FakeUser?> states = const Stream.empty();
  var signOuts = 0;

  @override
  Stream<User?> authStateChanges() => states;

  @override
  Future<void> signOut() async => signOuts++;

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final error = signInError;
    if (error != null) {
      throw error;
    }
    signedInWith = (email, password);
    currentUser = signedIn;
    return _FakeCredential(signedIn);
  }

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final error = createError;
    if (error != null) {
      throw error;
    }
    createdWith = email;
    currentUser = created;
    return _FakeCredential(created);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeCredential implements UserCredential {
  _FakeCredential(this._user);

  final _FakeUser? _user;

  @override
  User? get user => _user;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeUser implements User {
  _FakeUser({
    this.token = 'token',
    this.verifiedAfterReload = false,
    this.email,
    this.reloadError,
  });

  final Object? reloadError;

  @override
  final String? email;

  final String token;
  final bool verifiedAfterReload;
  final forceRefreshRequests = <bool>[];
  var reloads = 0;
  var verificationEmails = 0;
  var _emailVerified = false;

  @override
  bool get emailVerified => _emailVerified;

  @override
  Future<void> reload() async {
    final error = reloadError;
    if (error != null) {
      throw error;
    }
    reloads++;
    _emailVerified = verifiedAfterReload;
  }

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    forceRefreshRequests.add(forceRefresh);
    return token;
  }

  @override
  Future<void> sendEmailVerification([
    ActionCodeSettings? actionCodeSettings,
  ]) async {
    verificationEmails++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
