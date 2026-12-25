// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'gifto';

  @override
  String get homeTitle => 'gifto';

  @override
  String get offlineBanner => 'Hors ligne';

  @override
  String get signUpStart => 'Créer un compte';

  @override
  String homeAccount(String email) {
    return 'Compte : $email';
  }

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get ageScreenQuestion =>
      'Quel est ton mois et ton année de naissance?';

  @override
  String get ageScreenMonth => 'Mois';

  @override
  String get ageScreenYear => 'Année';

  @override
  String get continueAction => 'Continuer';

  @override
  String get ageScreenUnderFourteen =>
      'Cette version de l\'app n\'offre pas de compte aux personnes de moins de 14 ans. Un accès avec le consentement d\'un parent ou tuteur est prévu plus tard.';

  @override
  String get legalTitle => 'Politique et conditions';

  @override
  String get legalPrivacyPolicy => 'Politique de confidentialité';

  @override
  String get legalTerms => 'Conditions d\'utilisation';

  @override
  String get linkOpenFailed => 'Impossible d\'ouvrir le lien.';

  @override
  String get legalAcknowledge =>
      'J\'ai lu et j\'accepte la politique de confidentialité et les conditions d\'utilisation.';

  @override
  String get accountStepTitle => 'Courriel et mot de passe';

  @override
  String get emailLabel => 'Courriel';

  @override
  String get passwordLabel => 'Mot de passe';

  @override
  String get passwordHint => 'Au moins 12 caractères.';

  @override
  String get passwordTooShort =>
      'Le mot de passe doit avoir au moins 12 caractères.';

  @override
  String get passwordRefused =>
      'Ce mot de passe est refusé. Choisis-en un autre.';

  @override
  String get emailInvalid => 'Ce courriel n\'est pas valide.';

  @override
  String get emailAlreadyInUse =>
      'Un compte existe déjà avec ce courriel. Connecte-toi.';

  @override
  String get accountCreationFailed =>
      'La création du compte n’a pas abouti. Réessaie.';

  @override
  String get createAccountAction => 'Créer le compte';

  @override
  String get verifyEmailTitle => 'Vérifie ta boîte courriel';

  @override
  String get verifyEmailBody =>
      'Nous t\'avons envoyé un lien de confirmation. Ouvre-le pour activer ton compte; cette page continue ensuite toute seule.';

  @override
  String get verifyEmailSpamHint =>
      'Le courriel vient d\'une adresse gratuite : s\'il n\'arrive pas, regarde dans tes courriels indésirables.';

  @override
  String get onboardingFailed =>
      'La création du compte n’a pas abouti. Nouvel essai bientôt.';

  @override
  String get legalVersionsFailed =>
      'Impossible de charger la version de la politique et des conditions.';

  @override
  String get retryAction => 'Réessayer';

  @override
  String get signInStart => 'Se connecter';

  @override
  String get signInTitle => 'Se connecter';

  @override
  String get signInAction => 'Se connecter';

  @override
  String get signInInvalidCredentials =>
      'Le courriel ou le mot de passe n\'est pas correct.';

  @override
  String get signInInvalidEmail => 'Ce courriel n\'est pas valide.';

  @override
  String get signInEmailRequired => 'Entre ton courriel.';

  @override
  String get signInPasswordRequired => 'Entre ton mot de passe.';

  @override
  String get signInTooManyRequests => 'Trop de tentatives. Réessaie plus tard.';

  @override
  String get signInNetworkFailed =>
      'Pas de connexion. Vérifie ton réseau et réessaie.';

  @override
  String get signInFailed => 'La connexion n\'a pas abouti. Réessaie.';

  @override
  String get signInNoAccount => 'Pas encore de compte? Créer un compte';

  @override
  String get showPassword => 'Afficher le mot de passe';

  @override
  String get hidePassword => 'Masquer le mot de passe';

  @override
  String get goToSignIn => 'Se connecter';

  @override
  String get resendVerification => 'Renvoyer le courriel';

  @override
  String get resendVerificationFailed =>
      'L\'envoi n\'a pas abouti. Réessaie plus tard.';

  @override
  String get finishSignUpTitle => 'Termine la création de ton compte';

  @override
  String get finishSignUpBody =>
      'Ton adresse courriel est confirmée. Accepte la politique et les conditions pour terminer.';

  @override
  String get finishSignUpFailed =>
      'La création du compte n\'a pas abouti. Réessaie.';

  @override
  String get sessionUnreadable => 'Impossible de lire la session.';
}
