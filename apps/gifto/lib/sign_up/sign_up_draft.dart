import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/onboarding/legal_versions.dart';

/// What the sign-up steps have established so far, in memory only.
///
/// The birth month and year are never kept: only the attestation. The legal
/// versions are the ones shown when the person accepted (architecture §5.1).
class SignUpDraft {
  const SignUpDraft({
    this.ageAttested14Plus = false,
    this.acceptedLegal,
    this.accountCreated = false,
  });

  final bool ageAttested14Plus;
  final LegalVersions? acceptedLegal;

  /// The Firebase account exists; only the email check and the profile remain.
  final bool accountCreated;

  bool get legalAccepted => acceptedLegal != null;
}

final signUpDraftProvider =
    NotifierProvider<SignUpDraftController, SignUpDraft>(
      SignUpDraftController.new,
    );

class SignUpDraftController extends Notifier<SignUpDraft> {
  @override
  SignUpDraft build() => const SignUpDraft();

  void attestAge() => state = const SignUpDraft(ageAttested14Plus: true);

  void withdrawAge() => state = const SignUpDraft();

  /// Leaving sign-up forgets every step, so the next person on the device
  /// starts again at the age screen (ADR 0005).
  void reset() => state = const SignUpDraft();

  void acceptLegal(LegalVersions versions) {
    if (state.ageAttested14Plus) {
      state = SignUpDraft(
        ageAttested14Plus: true,
        acceptedLegal: versions,
        accountCreated: state.accountCreated,
      );
    }
  }

  /// The versions changed since the acceptance: read and accept them again.
  void legalOutdated() => state = SignUpDraft(
    ageAttested14Plus: state.ageAttested14Plus,
    accountCreated: state.accountCreated,
  );

  void accountWasCreated() => state = SignUpDraft(
    ageAttested14Plus: state.ageAttested14Plus,
    acceptedLegal: state.acceptedLegal,
    accountCreated: true,
  );
}
