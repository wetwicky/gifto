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
  String get accountStepPending => 'La création du compte arrive bientôt.';
}
