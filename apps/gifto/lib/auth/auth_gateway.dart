import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum CreateAccountOutcome {
  created,
  emailAlreadyInUse,
  invalidEmail,
  weakPassword,
  failed,
}

/// The person signed in on this device. [email] can be null for some
/// providers; being signed in does not depend on it.
class SignedInUser {
  const SignedInUser({required this.email});

  final String? email;
}

/// The app's door to Firebase Authentication (architecture §4.1).
abstract class AuthGateway {
  /// Creates an email and password account, then sends the verification
  /// email.
  Future<CreateAccountOutcome> createAccount({
    required String email,
    required String password,
  });

  /// Reloads the signed-in user and tells whether the email is verified.
  Future<bool> reloadEmailVerified();

  /// A newly issued ID token, so `email_verified` is current.
  Future<String> freshIdToken();

  /// Who is signed in now, or null, then every change.
  Stream<SignedInUser?> signedInUser();

  /// Ends the session on this device, including the one kept for the next
  /// start.
  Future<void> signOut();
}

final authGatewayProvider = Provider<AuthGateway>(
  (ref) => FirebaseAuthGateway(FirebaseAuth.instance),
);

final signedInUserProvider = StreamProvider<SignedInUser?>(
  (ref) => ref.watch(authGatewayProvider).signedInUser(),
);

class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway(this._auth);

  final FirebaseAuth _auth;

  @override
  Future<CreateAccountOutcome> createAccount({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await credential.user?.sendEmailVerification();
      return CreateAccountOutcome.created;
    } on FirebaseAuthException catch (error) {
      return switch (error.code) {
        'email-already-in-use' => CreateAccountOutcome.emailAlreadyInUse,
        'invalid-email' => CreateAccountOutcome.invalidEmail,
        'weak-password' || 'password-does-not-meet-requirements' =>
          CreateAccountOutcome.weakPassword,
        _ => CreateAccountOutcome.failed,
      };
    }
  }

  @override
  Future<bool> reloadEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) {
      return false;
    }
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  @override
  Future<String> freshIdToken() async {
    final token = await _auth.currentUser?.getIdToken(true);
    if (token == null) {
      throw StateError('No signed-in user.');
    }
    return token;
  }

  @override
  Stream<SignedInUser?> signedInUser() => _auth.authStateChanges().map(
    (user) => user == null ? null : SignedInUser(email: user.email),
  );

  @override
  Future<void> signOut() => _auth.signOut();
}
