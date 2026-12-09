import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the sign-up steps have established so far, in memory only.
///
/// The birth month and year are never kept: only the attestation.
class SignUpDraft {
  const SignUpDraft({
    this.ageAttested14Plus = false,
    this.legalAccepted = false,
  });

  final bool ageAttested14Plus;
  final bool legalAccepted;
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

  /// Leaving sign-up forgets both steps, so the next person on the device
  /// starts again at the age screen (ADR 0005).
  void reset() => state = const SignUpDraft();

  void acceptLegal() {
    if (state.ageAttested14Plus) {
      state = const SignUpDraft(ageAttested14Plus: true, legalAccepted: true);
    }
  }
}
