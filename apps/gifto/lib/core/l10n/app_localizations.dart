import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('fr')];

  /// Application title
  ///
  /// In fr, this message translates to:
  /// **'gifto'**
  String get appTitle;

  /// Title of the placeholder home screen
  ///
  /// In fr, this message translates to:
  /// **'gifto'**
  String get homeTitle;

  /// Banner shown when the API is unreachable
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne'**
  String get offlineBanner;

  /// Home button that starts sign-up
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get signUpStart;

  /// Age screen question (ADR 0005); never states a threshold
  ///
  /// In fr, this message translates to:
  /// **'Quel est ton mois et ton année de naissance?'**
  String get ageScreenQuestion;

  /// Birth month selector hint
  ///
  /// In fr, this message translates to:
  /// **'Mois'**
  String get ageScreenMonth;

  /// Birth year selector hint
  ///
  /// In fr, this message translates to:
  /// **'Année'**
  String get ageScreenYear;

  /// Button that moves to the next sign-up step
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get continueAction;

  /// Neutral message shown under 14 (ADR 0005, US-GFT-34)
  ///
  /// In fr, this message translates to:
  /// **'Cette version de l\'app n\'offre pas de compte aux personnes de moins de 14 ans. Un accès avec le consentement d\'un parent ou tuteur est prévu plus tard.'**
  String get ageScreenUnderFourteen;

  /// Title of the policy and terms step
  ///
  /// In fr, this message translates to:
  /// **'Politique et conditions'**
  String get legalTitle;

  /// Link to the privacy policy
  ///
  /// In fr, this message translates to:
  /// **'Politique de confidentialité'**
  String get legalPrivacyPolicy;

  /// Link to the terms
  ///
  /// In fr, this message translates to:
  /// **'Conditions d\'utilisation'**
  String get legalTerms;

  /// Shown when a policy or terms link cannot be opened
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ouvrir le lien.'**
  String get linkOpenFailed;

  /// Mandatory acknowledgement checkbox
  ///
  /// In fr, this message translates to:
  /// **'J\'ai lu et j\'accepte la politique de confidentialité et les conditions d\'utilisation.'**
  String get legalAcknowledge;

  /// Title of the account step (US-GFT-01)
  ///
  /// In fr, this message translates to:
  /// **'Courriel et mot de passe'**
  String get accountStepTitle;

  /// Placeholder until US-GFT-01 adds the form
  ///
  /// In fr, this message translates to:
  /// **'La création du compte arrive bientôt.'**
  String get accountStepPending;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
