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

  /// Profile line naming the signed-in account
  ///
  /// In fr, this message translates to:
  /// **'Compte : {email}'**
  String homeAccount(String email);

  /// Button that signs out of the current session
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get signOut;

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

  /// Neutral message shown when the user is under 14 (ADR 0005)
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

  /// Title of the email and password sign-up step
  ///
  /// In fr, this message translates to:
  /// **'Courriel et mot de passe'**
  String get accountStepTitle;

  /// Email field label
  ///
  /// In fr, this message translates to:
  /// **'Courriel'**
  String get emailLabel;

  /// Password field label
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get passwordLabel;

  /// Password rule (architecture §9.1: 12 characters, no composition rule)
  ///
  /// In fr, this message translates to:
  /// **'Au moins 12 caractères.'**
  String get passwordHint;

  /// Shown when the password has fewer than 12 characters
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe doit avoir au moins 12 caractères.'**
  String get passwordTooShort;

  /// Firebase refused the password
  ///
  /// In fr, this message translates to:
  /// **'Ce mot de passe est refusé. Choisis-en un autre.'**
  String get passwordRefused;

  /// Firebase refused the email address
  ///
  /// In fr, this message translates to:
  /// **'Ce courriel n\'est pas valide.'**
  String get emailInvalid;

  /// Error shown when the email address is already registered
  ///
  /// In fr, this message translates to:
  /// **'Un compte existe déjà avec ce courriel. Connecte-toi.'**
  String get emailAlreadyInUse;

  /// Any other account creation error
  ///
  /// In fr, this message translates to:
  /// **'La création du compte n’a pas abouti. Réessaie.'**
  String get accountCreationFailed;

  /// Button that creates the account
  ///
  /// In fr, this message translates to:
  /// **'Créer le compte'**
  String get createAccountAction;

  /// Title of the email verification wait screen
  ///
  /// In fr, this message translates to:
  /// **'Vérifie ta boîte courriel'**
  String get verifyEmailTitle;

  /// Email verification wait screen text
  ///
  /// In fr, this message translates to:
  /// **'Nous t\'avons envoyé un lien de confirmation. Ouvre-le pour activer ton compte; cette page continue ensuite toute seule.'**
  String get verifyEmailBody;

  /// Help text reminding the user to check their spam folder
  ///
  /// In fr, this message translates to:
  /// **'Le courriel vient d\'une adresse gratuite : s\'il n\'arrive pas, regarde dans tes courriels indésirables.'**
  String get verifyEmailSpamHint;

  /// POST /v1/onboarding failed; the screen retries on the next check
  ///
  /// In fr, this message translates to:
  /// **'La création du compte n’a pas abouti. Nouvel essai bientôt.'**
  String get onboardingFailed;

  /// The legal versions file could not be fetched; the checkbox stays disabled
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger la version de la politique et des conditions.'**
  String get legalVersionsFailed;

  /// Retry button
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get retryAction;

  /// Start screen button that opens sign-in
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get signInStart;

  /// Title of the sign-in screen
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get signInTitle;

  /// Button that submits sign-in
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get signInAction;

  /// Wrong password, unknown email or disabled account: never says which (enumeration protection, ADR 0004)
  ///
  /// In fr, this message translates to:
  /// **'Le courriel ou le mot de passe n\'est pas correct.'**
  String get signInInvalidCredentials;

  /// The email address is not well formed (format only)
  ///
  /// In fr, this message translates to:
  /// **'Ce courriel n\'est pas valide.'**
  String get signInInvalidEmail;

  /// The email field is empty on sign-in
  ///
  /// In fr, this message translates to:
  /// **'Entre ton courriel.'**
  String get signInEmailRequired;

  /// The password field is empty on sign-in
  ///
  /// In fr, this message translates to:
  /// **'Entre ton mot de passe.'**
  String get signInPasswordRequired;

  /// Firebase throttled repeated sign-in attempts
  ///
  /// In fr, this message translates to:
  /// **'Trop de tentatives. Réessaie plus tard.'**
  String get signInTooManyRequests;

  /// Sign-in could not reach Firebase
  ///
  /// In fr, this message translates to:
  /// **'Pas de connexion. Vérifie ton réseau et réessaie.'**
  String get signInNetworkFailed;

  /// Any other sign-in error
  ///
  /// In fr, this message translates to:
  /// **'La connexion n\'a pas abouti. Réessaie.'**
  String get signInFailed;

  /// Link from sign-in to sign-up
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de compte? Créer un compte'**
  String get signInNoAccount;

  /// Password visibility toggle, when the password is hidden
  ///
  /// In fr, this message translates to:
  /// **'Afficher le mot de passe'**
  String get showPassword;

  /// Password visibility toggle, when the password is shown
  ///
  /// In fr, this message translates to:
  /// **'Masquer le mot de passe'**
  String get hidePassword;

  /// Button under the sign-up message that an account already exists
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get goToSignIn;

  /// Verification screen button that resends the verification email
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer le courriel'**
  String get resendVerification;

  /// Sending the verification email again failed
  ///
  /// In fr, this message translates to:
  /// **'L\'envoi n\'a pas abouti. Réessaie plus tard.'**
  String get resendVerificationFailed;

  /// Title of the screen that finishes a sign-up resumed by signing in
  ///
  /// In fr, this message translates to:
  /// **'Termine la création de ton compte'**
  String get finishSignUpTitle;

  /// Finish sign-up screen text
  ///
  /// In fr, this message translates to:
  /// **'Ton adresse courriel est confirmée. Accepte la politique et les conditions pour terminer.'**
  String get finishSignUpBody;

  /// Finishing the sign-up failed; the person can try again
  ///
  /// In fr, this message translates to:
  /// **'La création du compte n\'a pas abouti. Réessaie.'**
  String get finishSignUpFailed;

  /// Start screen message shown when the session could not be read
  ///
  /// In fr, this message translates to:
  /// **'Impossible de lire la session.'**
  String get sessionUnreadable;

  /// Profile line showing the user's display name
  ///
  /// In fr, this message translates to:
  /// **'Nom affiché : {name}'**
  String homeDisplayName(String name);

  /// Profile line shown when no display name is set
  ///
  /// In fr, this message translates to:
  /// **'Aucun nom affiché'**
  String get homeDisplayNameNotSet;

  /// Home button that opens the display name screen
  ///
  /// In fr, this message translates to:
  /// **'Modifier le nom'**
  String get editDisplayName;

  /// Home button that opens the display name screen when no name is set
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un nom'**
  String get addDisplayName;

  /// Title of the display name screen
  ///
  /// In fr, this message translates to:
  /// **'Nom affiché'**
  String get displayNameTitle;

  /// Display name field label
  ///
  /// In fr, this message translates to:
  /// **'Nom affiché'**
  String get displayNameLabel;

  /// Display name field helper
  ///
  /// In fr, this message translates to:
  /// **'Au plus 50 caractères.'**
  String get displayNameHint;

  /// Empty display name
  ///
  /// In fr, this message translates to:
  /// **'Entre un nom affiché.'**
  String get displayNameRequired;

  /// Display name over 50 characters
  ///
  /// In fr, this message translates to:
  /// **'Le nom affiché doit avoir au plus 50 caractères.'**
  String get displayNameTooLong;

  /// Display name with forbidden characters
  ///
  /// In fr, this message translates to:
  /// **'Ce nom contient des caractères qui ne sont pas permis.'**
  String get displayNameInvalidCharacters;

  /// Button that saves the display name
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get saveAction;

  /// Button that leaves the display name screen without saving
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancelAction;

  /// Confirmation after saving the display name
  ///
  /// In fr, this message translates to:
  /// **'Nom affiché enregistré.'**
  String get displayNameSaved;

  /// Saving the display name failed
  ///
  /// In fr, this message translates to:
  /// **'Le nom n\'a pas été enregistré. Réessaie.'**
  String get displayNameSaveFailed;

  /// The display name changed on another device (412)
  ///
  /// In fr, this message translates to:
  /// **'Ton nom a été modifié ailleurs. Vérifie-le et enregistre de nouveau.'**
  String get displayNameConflict;

  /// Shown when offline, editing is disabled
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne : le nom ne peut pas être modifié.'**
  String get displayNameOffline;

  /// The profile could not be loaded
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger ton profil. Réessaie.'**
  String get profileLoadFailed;

  /// Title of the My Lists screen
  ///
  /// In fr, this message translates to:
  /// **'Mes listes'**
  String get listsTitle;

  /// Tooltip for the profile icon button in the app bar
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get profileTooltip;

  /// Title of the profile screen
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// Empty state message when the user has no wishlists
  ///
  /// In fr, this message translates to:
  /// **'Tu n\'as pas encore de liste.'**
  String get listsEmpty;

  /// Button label to open the create-list form
  ///
  /// In fr, this message translates to:
  /// **'Créer une liste'**
  String get createListAction;

  /// Title of the create-list screen
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle liste'**
  String get createListTitle;

  /// Submit button label on the create-list form
  ///
  /// In fr, this message translates to:
  /// **'Créer'**
  String get createListSubmit;

  /// Title of the rename-list screen
  ///
  /// In fr, this message translates to:
  /// **'Renommer la liste'**
  String get renameListTitle;

  /// Tooltip for the rename-list action button
  ///
  /// In fr, this message translates to:
  /// **'Renommer « {name} »'**
  String renameListTooltip(String name);

  /// Label for the list name text field
  ///
  /// In fr, this message translates to:
  /// **'Nom de la liste'**
  String get listNameLabel;

  /// Placeholder hint for the list name text field
  ///
  /// In fr, this message translates to:
  /// **'Au plus 80 caractères.'**
  String get listNameHint;

  /// Validation message when the list name is empty
  ///
  /// In fr, this message translates to:
  /// **'Entre un nom de liste.'**
  String get listNameRequired;

  /// Validation message when the list name exceeds the maximum length
  ///
  /// In fr, this message translates to:
  /// **'Le nom de la liste doit avoir au plus 80 caractères.'**
  String get listNameTooLong;

  /// Validation message when the list name contains disallowed characters
  ///
  /// In fr, this message translates to:
  /// **'Ce nom contient des caractères qui ne sont pas permis.'**
  String get listNameInvalidCharacters;

  /// Snackbar confirmation after creating a list
  ///
  /// In fr, this message translates to:
  /// **'Liste créée.'**
  String get listCreated;

  /// Snackbar confirmation after renaming a list
  ///
  /// In fr, this message translates to:
  /// **'Liste renommée.'**
  String get listRenamed;

  /// Error message when the user has reached the maximum number of lists
  ///
  /// In fr, this message translates to:
  /// **'Tu as déjà 50 listes.'**
  String get listLimitReached;

  /// Error message when creating or renaming a list fails
  ///
  /// In fr, this message translates to:
  /// **'La liste n\'a pas été enregistrée. Réessaie.'**
  String get listSaveFailed;

  /// Error message when renaming a list conflicts with a concurrent change
  ///
  /// In fr, this message translates to:
  /// **'Cette liste a été modifiée ailleurs. Vérifie son nom et enregistre de nouveau.'**
  String get listRenameConflict;

  /// Error message when the requested list no longer exists
  ///
  /// In fr, this message translates to:
  /// **'Cette liste n\'est plus disponible.'**
  String get listGone;

  /// Error message when loading the user's lists fails
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger tes listes. Réessaie.'**
  String get listsLoadFailed;

  /// Message shown on the lists screen when offline with no cached lists
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne : tes listes ne peuvent pas être modifiées.'**
  String get listsOffline;

  /// Button label to open the add-wish form
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un souhait'**
  String get addWishAction;

  /// Title of the add-wish screen
  ///
  /// In fr, this message translates to:
  /// **'Nouveau souhait'**
  String get addWishTitle;

  /// Submit button label on the add-wish form
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get addWishSubmit;

  /// Title of the edit-wish screen
  ///
  /// In fr, this message translates to:
  /// **'Modifier le souhait'**
  String get editWishTitle;

  /// Tooltip for the edit-wish action button
  ///
  /// In fr, this message translates to:
  /// **'Modifier « {name} »'**
  String editWishTooltip(String name);

  /// Tooltip for the delete-wish action button
  ///
  /// In fr, this message translates to:
  /// **'Supprimer « {name} »'**
  String deleteWishTooltip(String name);

  /// Label for the wish name text field
  ///
  /// In fr, this message translates to:
  /// **'Nom du souhait'**
  String get wishNameLabel;

  /// Placeholder hint for the wish name text field
  ///
  /// In fr, this message translates to:
  /// **'Au plus 120 caractères.'**
  String get wishNameHint;

  /// Validation message when the wish name is empty
  ///
  /// In fr, this message translates to:
  /// **'Entre un nom de souhait.'**
  String get wishNameRequired;

  /// Validation message when the wish name exceeds the maximum length
  ///
  /// In fr, this message translates to:
  /// **'Le nom du souhait doit avoir au plus 120 caractères.'**
  String get wishNameTooLong;

  /// Validation message when the wish name contains disallowed characters
  ///
  /// In fr, this message translates to:
  /// **'Ce nom contient des caractères qui ne sont pas permis.'**
  String get wishNameInvalidCharacters;

  /// Label for the optional wish notes text field
  ///
  /// In fr, this message translates to:
  /// **'Notes (facultatif)'**
  String get wishNotesLabel;

  /// Placeholder hint for the wish notes text field
  ///
  /// In fr, this message translates to:
  /// **'Au plus 1 000 caractères.'**
  String get wishNotesHint;

  /// Validation message when the wish notes exceed the maximum length
  ///
  /// In fr, this message translates to:
  /// **'Les notes doivent avoir au plus 1 000 caractères.'**
  String get wishNotesTooLong;

  /// Validation message when the wish notes contain disallowed characters
  ///
  /// In fr, this message translates to:
  /// **'Les notes contiennent des caractères qui ne sont pas permis.'**
  String get wishNotesInvalidCharacters;

  /// Empty state message when a wishlist has no wishes
  ///
  /// In fr, this message translates to:
  /// **'Cette liste n\'a pas encore de souhait.'**
  String get wishesEmpty;

  /// Snackbar confirmation after adding a wish
  ///
  /// In fr, this message translates to:
  /// **'Souhait ajouté.'**
  String get wishAdded;

  /// Snackbar confirmation after updating a wish
  ///
  /// In fr, this message translates to:
  /// **'Souhait modifié.'**
  String get wishUpdated;

  /// Snackbar confirmation after deleting a wish
  ///
  /// In fr, this message translates to:
  /// **'Souhait supprimé.'**
  String get wishDeleted;

  /// Error message when a list has reached the maximum number of wishes
  ///
  /// In fr, this message translates to:
  /// **'Cette liste a déjà 200 souhaits.'**
  String get wishLimitReached;

  /// Error message when saving a wish fails
  ///
  /// In fr, this message translates to:
  /// **'Le souhait n\'a pas été enregistré. Réessaie.'**
  String get wishSaveFailed;

  /// Error message when deleting a wish fails
  ///
  /// In fr, this message translates to:
  /// **'Le souhait n\'a pas été supprimé. Réessaie.'**
  String get wishDeleteFailed;

  /// Error message when editing a wish conflicts with a concurrent change
  ///
  /// In fr, this message translates to:
  /// **'Ce souhait a été modifié ailleurs. Vérifie-le et enregistre de nouveau.'**
  String get wishEditConflict;

  /// Error message when deleting a wish conflicts with a concurrent change
  ///
  /// In fr, this message translates to:
  /// **'Ce souhait a été modifié ailleurs. Vérifie-le avant de le supprimer.'**
  String get wishDeleteConflict;

  /// Error message when the requested wish no longer exists
  ///
  /// In fr, this message translates to:
  /// **'Ce souhait n\'est plus dans la liste.'**
  String get wishGone;

  /// Title of the delete-wish confirmation dialog
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce souhait?'**
  String get deleteWishTitle;

  /// Body text of the delete-wish confirmation dialog
  ///
  /// In fr, this message translates to:
  /// **'« {name} » sera retiré de la liste.'**
  String deleteWishText(String name);

  /// Destructive confirm button label in deletion dialogs
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get deleteAction;

  /// Error message when loading a list's details fails
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger cette liste. Réessaie.'**
  String get listDetailLoadFailed;

  /// Message shown on the list detail screen when offline with no cached data
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne : les souhaits ne peuvent pas être modifiés.'**
  String get listDetailOffline;

  /// Tooltip for the delete-list action button
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la liste'**
  String get deleteListTooltip;

  /// Title of the delete-list confirmation dialog
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la liste « {name} »?'**
  String deleteListTitle(String name);

  /// Body text of the delete-list dialog when the list has no wishes
  ///
  /// In fr, this message translates to:
  /// **'Cette action est définitive.'**
  String get deleteListTextEmpty;

  /// Body text of the delete-list dialog when the list has one wish
  ///
  /// In fr, this message translates to:
  /// **'Son souhait sera aussi supprimé. Cette action est définitive.'**
  String get deleteListTextOne;

  /// Body text of the delete-list dialog when the list has multiple wishes
  ///
  /// In fr, this message translates to:
  /// **'Ses {count} souhaits seront aussi supprimés. Cette action est définitive.'**
  String deleteListTextMany(int count);

  /// Snackbar confirmation after deleting a list
  ///
  /// In fr, this message translates to:
  /// **'Liste supprimée.'**
  String get listDeleted;

  /// Error message when deleting a list fails
  ///
  /// In fr, this message translates to:
  /// **'La liste n\'a pas été supprimée. Réessaie.'**
  String get listDeleteFailed;

  /// Error message when deleting a list conflicts with a concurrent change
  ///
  /// In fr, this message translates to:
  /// **'Cette liste a été modifiée ailleurs. Vérifie-la avant de la supprimer.'**
  String get listDeleteConflict;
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
