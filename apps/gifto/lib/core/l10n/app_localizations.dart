import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// Open the personal data export
  ///
  /// In en, this message translates to:
  /// **'Export my data'**
  String get exportAction;

  /// Personal data export in progress
  ///
  /// In en, this message translates to:
  /// **'Preparing export...'**
  String get exportWorking;

  /// Warning before sharing personal data
  ///
  /// In en, this message translates to:
  /// **'Your export contains private information. Choose a safe place to save it.'**
  String get exportPrivacy;

  /// Personal data export requires a connection
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to export your data.'**
  String get exportOffline;

  /// Personal data export failed
  ///
  /// In en, this message translates to:
  /// **'Could not export your data. Check your account and connection, then try again.'**
  String get exportFailed;

  /// Confirmed reservation
  ///
  /// In en, this message translates to:
  /// **'Wish reserved.'**
  String get reservationCreated;

  /// Choose what the wish recipient can see
  ///
  /// In en, this message translates to:
  /// **'Reservation visibility'**
  String get visibilityTitle;

  /// Reservation privacy choices
  ///
  /// In en, this message translates to:
  /// **'Choose what the list owner can see about your reservation.'**
  String get visibilityExplanation;

  /// Hide the reservation from the owner
  ///
  /// In en, this message translates to:
  /// **'Nothing'**
  String get visibilityNothing;

  /// Reveal reservation status without the reserver identity
  ///
  /// In en, this message translates to:
  /// **'Reserved, without my name'**
  String get visibilityAnonymous;

  /// Reveal reservation status and reserver name
  ///
  /// In en, this message translates to:
  /// **'Reserved, with my name'**
  String get visibilityFull;

  /// Save reservation visibility
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get visibilitySave;

  /// Confirmed visibility update
  ///
  /// In en, this message translates to:
  /// **'Reservation visibility updated.'**
  String get visibilityUpdated;

  /// Visibility update failure
  ///
  /// In en, this message translates to:
  /// **'Could not update visibility. Refresh and try again.'**
  String get visibilityFailed;

  /// Action to report a shared list
  ///
  /// In en, this message translates to:
  /// **'Report list'**
  String get reportList;

  /// Action to report a visible person
  ///
  /// In en, this message translates to:
  /// **'Report person'**
  String get reportPerson;

  /// Required short explanation for a report
  ///
  /// In en, this message translates to:
  /// **'Reason for report'**
  String get reportReason;

  /// Submit a report
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get reportSubmit;

  /// Close report dialog
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get reportClose;

  /// Confirmation after report persistence
  ///
  /// In en, this message translates to:
  /// **'Report received for review. Thank you.'**
  String get reportSuccess;

  /// Report submission failed or target is no longer available
  ///
  /// In en, this message translates to:
  /// **'Could not send this report. Please try again.'**
  String get reportFailed;

  /// Reports require an online connection
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to send a report.'**
  String get reportOffline;

  /// Report dialog invalidated by an account change
  ///
  /// In en, this message translates to:
  /// **'Your session changed. Close this dialog and try again.'**
  String get reportSessionChanged;

  /// Current display name of the connected owner of a shared list
  ///
  /// In en, this message translates to:
  /// **'Shared by {name}'**
  String sharedListOwnerLabel(String name);

  /// Safe attribution fallback without email or identity inference
  ///
  /// In en, this message translates to:
  /// **'Shared by a connection without a display name'**
  String get sharedListOwnerUnnamed;

  /// Wishlist sharing settings title and tooltip
  ///
  /// In en, this message translates to:
  /// **'Share this list'**
  String get sharingTitle;

  /// Private by default sharing guidance
  ///
  /// In en, this message translates to:
  /// **'Only the connections you choose can see this list. Turn off access to stop sharing.'**
  String get sharingExplanation;

  /// Offline sharing is read only
  ///
  /// In en, this message translates to:
  /// **'Offline: sharing cannot be changed.'**
  String get sharingOffline;

  /// No eligible sharing targets
  ///
  /// In en, this message translates to:
  /// **'No active connections. Accept an invitation in Connections first.'**
  String get sharingNoConnections;

  /// No identity inferred for an unnamed or unavailable connection
  ///
  /// In en, this message translates to:
  /// **'Connection without a display name'**
  String get sharingUnnamed;

  /// Grant enabled
  ///
  /// In en, this message translates to:
  /// **'Can see the wishes'**
  String get sharingAllowed;

  /// Grant disabled
  ///
  /// In en, this message translates to:
  /// **'Cannot see this list'**
  String get sharingPrivate;

  /// Confirmed sharing success
  ///
  /// In en, this message translates to:
  /// **'List shared.'**
  String get sharingGranted;

  /// Confirmed revocation success
  ///
  /// In en, this message translates to:
  /// **'Access revoked.'**
  String get sharingRevoked;

  /// Stale conditional grant operation
  ///
  /// In en, this message translates to:
  /// **'Sharing changed elsewhere. Review the refreshed settings and try again.'**
  String get sharingConflict;

  /// Unknown sharing failure, never assumes success
  ///
  /// In en, this message translates to:
  /// **'Could not load or change sharing. Try again.'**
  String get sharingFailed;

  /// Privacy safe unavailable list message
  ///
  /// In en, this message translates to:
  /// **'This list is no longer available to you.'**
  String get sharingGone;

  /// Verified email required for connection-bound grants
  ///
  /// In en, this message translates to:
  /// **'Verify your email in Connections to see or share lists.'**
  String get sharingVerify;

  /// Recipient list discovery title and tooltip
  ///
  /// In en, this message translates to:
  /// **'Shared with me'**
  String get sharedListsTitle;

  /// Only explicit grants are discovered
  ///
  /// In en, this message translates to:
  /// **'No lists are currently shared with you.'**
  String get sharedListsEmpty;

  /// In-memory recipient content stays readable offline; access is rechecked online
  ///
  /// In en, this message translates to:
  /// **'Offline: already-loaded shared wishes are read-only. Reconnect to check access.'**
  String get sharedListsOffline;

  /// Reserve a wish from a shared list
  ///
  /// In en, this message translates to:
  /// **'Reserve'**
  String get reserveWish;

  /// Confirm reservation visibility
  ///
  /// In en, this message translates to:
  /// **'Reserve this wish? The list owner will not see it.'**
  String get reserveWishConfirm;

  /// Heading for the current user's reservations
  ///
  /// In en, this message translates to:
  /// **'My reservations'**
  String get myReservations;

  /// A reservation on a list no longer accessible
  ///
  /// In en, this message translates to:
  /// **'List no longer available'**
  String get reservationNoAccess;

  /// No description provided for @reservationReference.
  ///
  /// In en, this message translates to:
  /// **'Reference: {reference}'**
  String reservationReference(String reference);

  /// Cancel a reservation
  ///
  /// In en, this message translates to:
  /// **'Cancel reservation'**
  String get cancelReservation;

  /// Refresh for the current reservation version
  ///
  /// In en, this message translates to:
  /// **'Refresh to manage this reservation.'**
  String get reservationNeedsRefresh;

  /// Confirm cancelling a reservation
  ///
  /// In en, this message translates to:
  /// **'Cancel this reservation? Someone else can reserve the wish.'**
  String get cancelReservationConfirm;

  /// Reservation cancellation succeeded
  ///
  /// In en, this message translates to:
  /// **'Reservation cancelled.'**
  String get cancelReservationSuccess;

  /// Reservation cancellation failed
  ///
  /// In en, this message translates to:
  /// **'Could not cancel this reservation. Refresh and try again.'**
  String get cancelReservationFailed;

  /// Reservation discovery failed
  ///
  /// In en, this message translates to:
  /// **'Could not load your reservations. Refresh to try again.'**
  String get myReservationsFailed;

  /// A wish reserved in the current screen
  ///
  /// In en, this message translates to:
  /// **'Reserved by you'**
  String get reservedByYou;

  /// An unreserved wish
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get wishAvailable;

  /// Reserved wish with no available reserver name
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get reservedUnnamed;

  /// A wish reserved by a connection
  ///
  /// In en, this message translates to:
  /// **'Reserved by {name}'**
  String reservedBy(String name);

  /// A reservation has been created with hidden visibility
  ///
  /// In en, this message translates to:
  /// **'Wish reserved. The list owner cannot see your reservation.'**
  String get reserveWishSuccess;

  /// A reservation could not be made due to a conflicting change
  ///
  /// In en, this message translates to:
  /// **'Could not reserve: the wish may already be reserved or the list changed. Refresh and try again.'**
  String get reserveWishConflict;

  /// Access to the shared wish was denied
  ///
  /// In en, this message translates to:
  /// **'This wish is no longer available to you.'**
  String get reserveWishUnavailable;

  /// Reservation result is unknown after an error
  ///
  /// In en, this message translates to:
  /// **'Could not confirm the reservation. Check your connection before trying again.'**
  String get reserveWishFailed;

  /// Connection invitations screen
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get invitationsTitle;

  /// Connection management screen title
  ///
  /// In en, this message translates to:
  /// **'Manage connections'**
  String get connectionsTitle;

  /// Empty connection list
  ///
  /// In en, this message translates to:
  /// **'You have no connections.'**
  String get connectionsEmpty;

  /// Fallback name for a connection
  ///
  /// In en, this message translates to:
  /// **'Unnamed connection'**
  String get connectionUnnamed;

  /// Remove a connection
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get connectionRemove;

  /// Connection removal confirmation title
  ///
  /// In en, this message translates to:
  /// **'Remove connection?'**
  String get connectionRemoveTitle;

  /// Consequences of removing a connection
  ///
  /// In en, this message translates to:
  /// **'You will both lose access to lists shared with each other. Reservations will remain and can still be managed. Reconnecting will not restore old shares.'**
  String get connectionRemoveExplanation;

  /// Connection removal success
  ///
  /// In en, this message translates to:
  /// **'Connection removed.'**
  String get connectionRemoved;

  /// Stale connection removal
  ///
  /// In en, this message translates to:
  /// **'This connection is no longer available. The list has been refreshed.'**
  String get connectionUnavailable;

  /// Connection operation failed
  ///
  /// In en, this message translates to:
  /// **'Could not load or remove the connection. Please retry.'**
  String get connectionFailed;

  /// Open connection invitations
  ///
  /// In en, this message translates to:
  /// **'Connections and invitations'**
  String get invitationsTooltip;

  /// Email address to invite
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get inviteEmail;

  /// Send a connection invitation
  ///
  /// In en, this message translates to:
  /// **'Send invitation'**
  String get inviteSend;

  /// Invitation created
  ///
  /// In en, this message translates to:
  /// **'Invitation sent.'**
  String get inviteSent;

  /// Invitation already pending
  ///
  /// In en, this message translates to:
  /// **'Invitation already sent.'**
  String get invitePending;

  /// The person is already connected
  ///
  /// In en, this message translates to:
  /// **'You are already connected.'**
  String get inviteConnected;

  /// Invalid invitation email
  ///
  /// In en, this message translates to:
  /// **'Enter another valid email address.'**
  String get inviteInvalid;

  /// Invitation request failed
  ///
  /// In en, this message translates to:
  /// **'Could not complete the request. Try again.'**
  String get inviteFailed;

  /// Incoming invitations heading
  ///
  /// In en, this message translates to:
  /// **'Invitations received'**
  String get invitationsIncoming;

  /// No incoming invitations
  ///
  /// In en, this message translates to:
  /// **'No invitations yet.'**
  String get invitationsEmpty;

  /// Accept a received invitation
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get inviteAccept;

  /// Decline a received invitation
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get inviteDecline;

  /// Invitation acceptance confirmation
  ///
  /// In en, this message translates to:
  /// **'Invitation accepted.'**
  String get inviteAccepted;

  /// Invitation decline confirmation
  ///
  /// In en, this message translates to:
  /// **'Invitation declined.'**
  String get inviteDeclined;

  /// Invitation was already decided or is unavailable
  ///
  /// In en, this message translates to:
  /// **'This invitation is no longer available.'**
  String get inviteUnavailable;

  /// Verified email is needed for invitations
  ///
  /// In en, this message translates to:
  /// **'Verify your email to send or see invitations.'**
  String get inviteVerifyRequired;

  /// No email address is available to verify
  ///
  /// In en, this message translates to:
  /// **'Your account has no email address. Add and verify an email with your sign-in provider, then sign in again.'**
  String get inviteNoEmail;

  /// Verification email was sent
  ///
  /// In en, this message translates to:
  /// **'Verification email sent. Open the link, then check again here.'**
  String get inviteVerificationSent;

  /// Email verification is not complete
  ///
  /// In en, this message translates to:
  /// **'Your email is not verified yet.'**
  String get inviteVerificationNotReady;

  /// Check email verification again
  ///
  /// In en, this message translates to:
  /// **'Check verification'**
  String get inviteCheckVerification;

  /// Email verification failed
  ///
  /// In en, this message translates to:
  /// **'Could not send or check verification. Try again.'**
  String get inviteVerificationFailed;

  /// Optional wish price
  ///
  /// In en, this message translates to:
  /// **'Amount (optional)'**
  String get wishAmountLabel;

  /// Wish amount entry hint
  ///
  /// In en, this message translates to:
  /// **'Up to 99,999,999.9999; leave blank to remove'**
  String get wishAmountHint;

  /// Invalid wish amount
  ///
  /// In en, this message translates to:
  /// **'Enter a non-negative amount with at most four decimal places, up to 99,999,999.9999.'**
  String get wishAmountInvalid;

  /// Currency of a wish amount
  ///
  /// In en, this message translates to:
  /// **'Amount currency'**
  String get wishCurrencyLabel;

  /// Invalid or missing wish currency
  ///
  /// In en, this message translates to:
  /// **'Enter a supported three-letter currency code.'**
  String get wishCurrencyInvalid;

  /// Title of the default currency preference
  ///
  /// In en, this message translates to:
  /// **'Default currency'**
  String get currencyTitle;

  /// Shown when no default currency is set
  ///
  /// In en, this message translates to:
  /// **'No default currency'**
  String get currencyNotSet;

  /// Current default currency code
  ///
  /// In en, this message translates to:
  /// **'Default currency: {currency}'**
  String currencyCurrent(String currency);

  /// Button to edit the default currency
  ///
  /// In en, this message translates to:
  /// **'Set default currency'**
  String get currencyEdit;

  /// Hint for entering a currency code
  ///
  /// In en, this message translates to:
  /// **'Three-letter currency code, for example CAD or EUR'**
  String get currencyHint;

  /// Invalid or unsupported currency code
  ///
  /// In en, this message translates to:
  /// **'Enter a supported three-letter currency code.'**
  String get currencyInvalid;

  /// Default currency save failed
  ///
  /// In en, this message translates to:
  /// **'Could not save your currency. Try again.'**
  String get currencySaveFailed;

  /// Default currency save conflicted with another profile change
  ///
  /// In en, this message translates to:
  /// **'Your profile changed. Check the currency and try again.'**
  String get currencyConflict;

  /// Default currency saved confirmation
  ///
  /// In en, this message translates to:
  /// **'Default currency saved.'**
  String get currencySaved;

  /// Label for the wish's product links
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get wishLinksLabel;

  /// Label for an individual product link
  ///
  /// In en, this message translates to:
  /// **'Product link'**
  String get wishLinkLabel;

  /// Add another product link
  ///
  /// In en, this message translates to:
  /// **'Add a link'**
  String get wishLinkAdd;

  /// Remove a product link
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get wishLinkRemove;

  /// Error for an invalid product link
  ///
  /// In en, this message translates to:
  /// **'Enter a valid HTTP or HTTPS web address.'**
  String get wishLinksInvalid;

  /// Application title
  ///
  /// In en, this message translates to:
  /// **'gifto'**
  String get appTitle;

  /// Title of the placeholder home screen
  ///
  /// In en, this message translates to:
  /// **'gifto'**
  String get homeTitle;

  /// Banner shown when the API is unreachable
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineBanner;

  /// Home button that starts sign-up
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get signUpStart;

  /// Profile line naming the signed-in account
  ///
  /// In en, this message translates to:
  /// **'Account: {email}'**
  String homeAccount(String email);

  /// Button that signs out of the current session
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// Age screen question (ADR 0005); never states a threshold
  ///
  /// In en, this message translates to:
  /// **'What is your month and year of birth?'**
  String get ageScreenQuestion;

  /// Birth month selector hint
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get ageScreenMonth;

  /// Birth year selector hint
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get ageScreenYear;

  /// Button that moves to the next sign-up step
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// Neutral message shown when the user is under 14 (ADR 0005)
  ///
  /// In en, this message translates to:
  /// **'This version of the app does not offer accounts to people under 14. Access with a parent or guardian\'s consent is planned for later.'**
  String get ageScreenUnderFourteen;

  /// Title of the policy and terms step
  ///
  /// In en, this message translates to:
  /// **'Privacy policy and terms'**
  String get legalTitle;

  /// Link to the privacy policy
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get legalPrivacyPolicy;

  /// Link to the terms
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get legalTerms;

  /// Shown when a policy or terms link cannot be opened
  ///
  /// In en, this message translates to:
  /// **'Could not open the link.'**
  String get linkOpenFailed;

  /// Mandatory acknowledgement checkbox
  ///
  /// In en, this message translates to:
  /// **'I have read and accept the privacy policy and terms of use.'**
  String get legalAcknowledge;

  /// Title of the email and password sign-up step
  ///
  /// In en, this message translates to:
  /// **'Email and password'**
  String get accountStepTitle;

  /// Email field label
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// Password field label
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// Password rule (architecture §9.1: 12 characters, no composition rule)
  ///
  /// In en, this message translates to:
  /// **'At least 12 characters.'**
  String get passwordHint;

  /// Shown when the password has fewer than 12 characters
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 12 characters.'**
  String get passwordTooShort;

  /// Firebase refused the password
  ///
  /// In en, this message translates to:
  /// **'This password was refused. Choose another one.'**
  String get passwordRefused;

  /// Firebase refused the email address
  ///
  /// In en, this message translates to:
  /// **'This email address is not valid.'**
  String get emailInvalid;

  /// Error shown when the email address is already registered
  ///
  /// In en, this message translates to:
  /// **'An account already exists with this email address. Sign in instead.'**
  String get emailAlreadyInUse;

  /// Any other account creation error
  ///
  /// In en, this message translates to:
  /// **'Could not create your account. Try again.'**
  String get accountCreationFailed;

  /// Button that creates the account
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccountAction;

  /// Title of the email verification wait screen
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get verifyEmailTitle;

  /// Email verification wait screen text
  ///
  /// In en, this message translates to:
  /// **'We sent you a confirmation link. Open it to activate your account; this page will then continue automatically.'**
  String get verifyEmailBody;

  /// Help text reminding the user to check their spam folder
  ///
  /// In en, this message translates to:
  /// **'The email comes from a free address: if it does not arrive, check your spam folder.'**
  String get verifyEmailSpamHint;

  /// POST /v1/onboarding failed; the screen retries on the next check
  ///
  /// In en, this message translates to:
  /// **'Could not finish creating your account. Retrying shortly.'**
  String get onboardingFailed;

  /// The legal versions file could not be fetched; the checkbox stays disabled
  ///
  /// In en, this message translates to:
  /// **'Could not load the privacy policy and terms version.'**
  String get legalVersionsFailed;

  /// Retry button
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retryAction;

  /// Start screen button that opens sign-in
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInStart;

  /// Title of the sign-in screen
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// Button that submits sign-in
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInAction;

  /// Wrong password, unknown email or disabled account: never says which (enumeration protection, ADR 0004)
  ///
  /// In en, this message translates to:
  /// **'The email address or password is not correct.'**
  String get signInInvalidCredentials;

  /// The email address is not well formed (format only)
  ///
  /// In en, this message translates to:
  /// **'This email address is not valid.'**
  String get signInInvalidEmail;

  /// The email field is empty on sign-in
  ///
  /// In en, this message translates to:
  /// **'Enter your email address.'**
  String get signInEmailRequired;

  /// The password field is empty on sign-in
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get signInPasswordRequired;

  /// Firebase throttled repeated sign-in attempts
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get signInTooManyRequests;

  /// Sign-in could not reach Firebase
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your network and try again.'**
  String get signInNetworkFailed;

  /// Any other sign-in error
  ///
  /// In en, this message translates to:
  /// **'Could not sign in. Try again.'**
  String get signInFailed;

  /// Link from sign-in to sign-up
  ///
  /// In en, this message translates to:
  /// **'No account yet? Create an account'**
  String get signInNoAccount;

  /// Password visibility toggle, when the password is hidden
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// Password visibility toggle, when the password is shown
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// Button under the sign-up message that an account already exists
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get goToSignIn;

  /// Verification screen button that resends the verification email
  ///
  /// In en, this message translates to:
  /// **'Resend email'**
  String get resendVerification;

  /// Sending the verification email again failed
  ///
  /// In en, this message translates to:
  /// **'Could not resend the email. Try again later.'**
  String get resendVerificationFailed;

  /// Title of the screen that finishes a sign-up resumed by signing in
  ///
  /// In en, this message translates to:
  /// **'Finish creating your account'**
  String get finishSignUpTitle;

  /// Finish sign-up screen text
  ///
  /// In en, this message translates to:
  /// **'Your email address is confirmed. Accept the privacy policy and terms to finish.'**
  String get finishSignUpBody;

  /// Finishing the sign-up failed; the person can try again
  ///
  /// In en, this message translates to:
  /// **'Could not finish creating your account. Try again.'**
  String get finishSignUpFailed;

  /// Start screen message shown when the session could not be read
  ///
  /// In en, this message translates to:
  /// **'Could not read your session.'**
  String get sessionUnreadable;

  /// Profile line showing the user's display name
  ///
  /// In en, this message translates to:
  /// **'Display name: {name}'**
  String homeDisplayName(String name);

  /// Profile line shown when no display name is set
  ///
  /// In en, this message translates to:
  /// **'No display name set'**
  String get homeDisplayNameNotSet;

  /// Home button that opens the display name screen
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get editDisplayName;

  /// Home button that opens the display name screen when no name is set
  ///
  /// In en, this message translates to:
  /// **'Add a name'**
  String get addDisplayName;

  /// Title of the display name screen
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayNameTitle;

  /// Display name field label
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayNameLabel;

  /// Display name field helper
  ///
  /// In en, this message translates to:
  /// **'At most 50 characters.'**
  String get displayNameHint;

  /// Empty display name
  ///
  /// In en, this message translates to:
  /// **'Enter a display name.'**
  String get displayNameRequired;

  /// Display name over 50 characters
  ///
  /// In en, this message translates to:
  /// **'Display name must be at most 50 characters.'**
  String get displayNameTooLong;

  /// Display name with forbidden characters
  ///
  /// In en, this message translates to:
  /// **'This name contains characters that are not allowed.'**
  String get displayNameInvalidCharacters;

  /// Button that saves the display name
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveAction;

  /// Button that leaves the display name screen without saving
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// Confirmation after saving the display name
  ///
  /// In en, this message translates to:
  /// **'Display name saved.'**
  String get displayNameSaved;

  /// Saving the display name failed
  ///
  /// In en, this message translates to:
  /// **'Could not save your name. Try again.'**
  String get displayNameSaveFailed;

  /// The display name changed on another device (412)
  ///
  /// In en, this message translates to:
  /// **'Your name was changed elsewhere. Review it and save again.'**
  String get displayNameConflict;

  /// Shown when offline, editing is disabled
  ///
  /// In en, this message translates to:
  /// **'Offline: your name cannot be edited.'**
  String get displayNameOffline;

  /// The profile could not be loaded
  ///
  /// In en, this message translates to:
  /// **'Could not load your profile. Try again.'**
  String get profileLoadFailed;

  /// Title of the My Lists screen
  ///
  /// In en, this message translates to:
  /// **'My lists'**
  String get listsTitle;

  /// Tooltip for the profile icon button in the app bar
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTooltip;

  /// Title of the profile screen
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// Empty state message when the user has no wishlists
  ///
  /// In en, this message translates to:
  /// **'You do not have any lists yet.'**
  String get listsEmpty;

  /// Button label to open the create-list form
  ///
  /// In en, this message translates to:
  /// **'Create a list'**
  String get createListAction;

  /// Title of the create-list screen
  ///
  /// In en, this message translates to:
  /// **'New list'**
  String get createListTitle;

  /// Submit button label on the create-list form
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get createListSubmit;

  /// Title of the rename-list screen
  ///
  /// In en, this message translates to:
  /// **'Rename list'**
  String get renameListTitle;

  /// Tooltip for the rename-list action button
  ///
  /// In en, this message translates to:
  /// **'Rename \"{name}\"'**
  String renameListTooltip(String name);

  /// Label for the list name text field
  ///
  /// In en, this message translates to:
  /// **'List name'**
  String get listNameLabel;

  /// Placeholder hint for the list name text field
  ///
  /// In en, this message translates to:
  /// **'At most 80 characters.'**
  String get listNameHint;

  /// Validation message when the list name is empty
  ///
  /// In en, this message translates to:
  /// **'Enter a list name.'**
  String get listNameRequired;

  /// Validation message when the list name exceeds the maximum length
  ///
  /// In en, this message translates to:
  /// **'List name must be at most 80 characters.'**
  String get listNameTooLong;

  /// Validation message when the list name contains disallowed characters
  ///
  /// In en, this message translates to:
  /// **'This name contains characters that are not allowed.'**
  String get listNameInvalidCharacters;

  /// Snackbar confirmation after creating a list
  ///
  /// In en, this message translates to:
  /// **'List created.'**
  String get listCreated;

  /// Snackbar confirmation after renaming a list
  ///
  /// In en, this message translates to:
  /// **'List renamed.'**
  String get listRenamed;

  /// Error message when the user has reached the maximum number of lists
  ///
  /// In en, this message translates to:
  /// **'You already have 50 lists.'**
  String get listLimitReached;

  /// Error message when creating or renaming a list fails
  ///
  /// In en, this message translates to:
  /// **'Could not save the list. Try again.'**
  String get listSaveFailed;

  /// Error message when renaming a list conflicts with a concurrent change
  ///
  /// In en, this message translates to:
  /// **'This list was changed elsewhere. Review its name and save again.'**
  String get listRenameConflict;

  /// Error message when the requested list no longer exists
  ///
  /// In en, this message translates to:
  /// **'This list is no longer available.'**
  String get listGone;

  /// Error message when loading the user's lists fails
  ///
  /// In en, this message translates to:
  /// **'Could not load your lists. Try again.'**
  String get listsLoadFailed;

  /// Message shown on the lists screen when offline with no cached lists
  ///
  /// In en, this message translates to:
  /// **'Offline: your lists cannot be edited.'**
  String get listsOffline;

  /// Button label to open the add-wish form
  ///
  /// In en, this message translates to:
  /// **'Add a wish'**
  String get addWishAction;

  /// Title of the add-wish screen
  ///
  /// In en, this message translates to:
  /// **'New wish'**
  String get addWishTitle;

  /// Submit button label on the add-wish form
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addWishSubmit;

  /// Title of the edit-wish screen
  ///
  /// In en, this message translates to:
  /// **'Edit wish'**
  String get editWishTitle;

  /// Tooltip for the edit-wish action button
  ///
  /// In en, this message translates to:
  /// **'Edit \"{name}\"'**
  String editWishTooltip(String name);

  /// Tooltip for the delete-wish action button
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"'**
  String deleteWishTooltip(String name);

  /// Label for the wish name text field
  ///
  /// In en, this message translates to:
  /// **'Wish name'**
  String get wishNameLabel;

  /// Placeholder hint for the wish name text field
  ///
  /// In en, this message translates to:
  /// **'At most 120 characters.'**
  String get wishNameHint;

  /// Validation message when the wish name is empty
  ///
  /// In en, this message translates to:
  /// **'Enter a wish name.'**
  String get wishNameRequired;

  /// Validation message when the wish name exceeds the maximum length
  ///
  /// In en, this message translates to:
  /// **'Wish name must be at most 120 characters.'**
  String get wishNameTooLong;

  /// Validation message when the wish name contains disallowed characters
  ///
  /// In en, this message translates to:
  /// **'This name contains characters that are not allowed.'**
  String get wishNameInvalidCharacters;

  /// Label for the optional wish notes text field
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get wishNotesLabel;

  /// Placeholder hint for the wish notes text field
  ///
  /// In en, this message translates to:
  /// **'At most 1,000 characters.'**
  String get wishNotesHint;

  /// Validation message when the wish notes exceed the maximum length
  ///
  /// In en, this message translates to:
  /// **'Notes must be at most 1,000 characters.'**
  String get wishNotesTooLong;

  /// Validation message when the wish notes contain disallowed characters
  ///
  /// In en, this message translates to:
  /// **'Notes contain characters that are not allowed.'**
  String get wishNotesInvalidCharacters;

  /// Empty state message when a wishlist has no wishes
  ///
  /// In en, this message translates to:
  /// **'This list does not have any wishes yet.'**
  String get wishesEmpty;

  /// Snackbar confirmation after adding a wish
  ///
  /// In en, this message translates to:
  /// **'Wish added.'**
  String get wishAdded;

  /// Snackbar confirmation after updating a wish
  ///
  /// In en, this message translates to:
  /// **'Wish updated.'**
  String get wishUpdated;

  /// Snackbar confirmation after deleting a wish
  ///
  /// In en, this message translates to:
  /// **'Wish deleted.'**
  String get wishDeleted;

  /// Error message when a list has reached the maximum number of wishes
  ///
  /// In en, this message translates to:
  /// **'This list already has 200 wishes.'**
  String get wishLimitReached;

  /// Error message when saving a wish fails
  ///
  /// In en, this message translates to:
  /// **'Could not save the wish. Try again.'**
  String get wishSaveFailed;

  /// Error message when deleting a wish fails
  ///
  /// In en, this message translates to:
  /// **'Could not delete the wish. Try again.'**
  String get wishDeleteFailed;

  /// Error message when editing a wish conflicts with a concurrent change
  ///
  /// In en, this message translates to:
  /// **'This wish was changed elsewhere. Review it and save again.'**
  String get wishEditConflict;

  /// Error message when deleting a wish conflicts with a concurrent change
  ///
  /// In en, this message translates to:
  /// **'This wish was changed elsewhere. Review it before deleting.'**
  String get wishDeleteConflict;

  /// Error message when the requested wish no longer exists
  ///
  /// In en, this message translates to:
  /// **'This wish is no longer in the list.'**
  String get wishGone;

  /// Title of the delete-wish confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Delete this wish?'**
  String get deleteWishTitle;

  /// Body text of the delete-wish confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be removed from the list.'**
  String deleteWishText(String name);

  /// Destructive confirm button label in deletion dialogs
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAction;

  /// Error message when loading a list's details fails
  ///
  /// In en, this message translates to:
  /// **'Could not load this list. Try again.'**
  String get listDetailLoadFailed;

  /// Message shown on the list detail screen when offline with no cached data
  ///
  /// In en, this message translates to:
  /// **'Offline: wishes cannot be edited.'**
  String get listDetailOffline;

  /// Tooltip for the delete-list action button
  ///
  /// In en, this message translates to:
  /// **'Delete list'**
  String get deleteListTooltip;

  /// Title of the delete-list confirmation dialog
  ///
  /// In en, this message translates to:
  /// **'Delete list \"{name}\"?'**
  String deleteListTitle(String name);

  /// Snackbar confirmation after deleting a list
  ///
  /// In en, this message translates to:
  /// **'List deleted.'**
  String get listDeleted;

  /// Error message when deleting a list fails
  ///
  /// In en, this message translates to:
  /// **'Could not delete the list. Try again.'**
  String get listDeleteFailed;

  /// Error message when deleting a list conflicts with a concurrent change
  ///
  /// In en, this message translates to:
  /// **'This list was changed elsewhere. Review it before deleting.'**
  String get listDeleteConflict;

  /// Body of the list deletion confirmation; counts wishes only.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{This action is permanent.} =1{Its wish will also be deleted. This action is permanent.} other{Its {count} wishes will also be deleted. This action is permanent.}}'**
  String deleteListConfirmationText(int count);

  /// Title of events screen
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get eventsTitle;

  /// Action to create an event
  ///
  /// In en, this message translates to:
  /// **'Create event'**
  String get eventCreate;

  /// Birthday event type
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get eventBirthday;

  /// Fallback when an event beneficiary has no available display name
  ///
  /// In en, this message translates to:
  /// **'Unnamed person'**
  String get eventUnnamedPerson;

  /// Exchange event type
  ///
  /// In en, this message translates to:
  /// **'Gift exchange'**
  String get eventExchange;

  /// An exchange event date poll
  ///
  /// In en, this message translates to:
  /// **'Date poll'**
  String get pollTitle;

  /// Create an undated exchange with date options
  ///
  /// In en, this message translates to:
  /// **'Propose dates instead'**
  String get pollCreate;

  /// Add an option to a date poll
  ///
  /// In en, this message translates to:
  /// **'Add a proposed date'**
  String get pollAddDate;

  /// Number of votes for a date
  ///
  /// In en, this message translates to:
  /// **'votes'**
  String get pollVotes;

  /// A date tied for the most votes
  ///
  /// In en, this message translates to:
  /// **'Most available'**
  String get pollMost;

  /// Save selected date votes
  ///
  /// In en, this message translates to:
  /// **'Save my votes'**
  String get pollSaveVotes;

  /// Finalize the event with this date
  ///
  /// In en, this message translates to:
  /// **'Choose this date'**
  String get pollChoose;

  /// Confirm finalizing an event date poll
  ///
  /// In en, this message translates to:
  /// **'Choose this date? Voting will close.'**
  String get pollConfirm;

  /// Birthday beneficiary selector
  ///
  /// In en, this message translates to:
  /// **'Birthday person'**
  String get eventBeneficiary;

  /// Event participant selection
  ///
  /// In en, this message translates to:
  /// **'Participants'**
  String get eventParticipants;

  /// Current person in event participant list
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get eventYou;

  /// Event date selector
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get eventDate;

  /// Yearly event recurrence option and label
  ///
  /// In en, this message translates to:
  /// **'Repeats yearly'**
  String get eventYearly;

  /// Action to draw gift exchange recipients
  ///
  /// In en, this message translates to:
  /// **'Run draw'**
  String get eventDraw;

  /// Confirm the one-time exchange draw
  ///
  /// In en, this message translates to:
  /// **'This occurrence cannot be drawn again. Add exclusions before running the draw.'**
  String get eventDrawConfirm;

  /// Explain explicit exchange exclusions
  ///
  /// In en, this message translates to:
  /// **'Enter pairings you want to exclude, including any previous pairing you know. Previous draws are not revealed.'**
  String get eventExclusionHelp;

  /// Giver in an excluded pairing
  ///
  /// In en, this message translates to:
  /// **'Gift giver'**
  String get eventExclusionGiver;

  /// Recipient in an excluded pairing
  ///
  /// In en, this message translates to:
  /// **'Cannot give to'**
  String get eventExclusionRecipient;

  /// Exclude both directions of a pairing
  ///
  /// In en, this message translates to:
  /// **'Exclude both directions (couple)'**
  String get eventExclusionMutual;

  /// Add an excluded pairing
  ///
  /// In en, this message translates to:
  /// **'Add exclusion'**
  String get eventExclusionAdd;

  /// Remove an excluded pairing
  ///
  /// In en, this message translates to:
  /// **'Remove exclusion'**
  String get eventExclusionRemove;

  /// Limits for an exchange draw with exclusions
  ///
  /// In en, this message translates to:
  /// **'Exclusions support up to 128 participants and 4096 pairings.'**
  String get eventExclusionLimit;

  /// Exclusions prevent a complete draw
  ///
  /// In en, this message translates to:
  /// **'No complete draw satisfies these exclusions. Change the exclusions and try again.'**
  String get eventDrawImpossible;

  /// Confirmation that an exchange draw completed
  ///
  /// In en, this message translates to:
  /// **'The draw is complete.'**
  String get eventDrawn;

  /// Action and dialog title for the user's exchange recipient
  ///
  /// In en, this message translates to:
  /// **'My recipient'**
  String get eventMyRecipient;

  /// No visible draw is available
  ///
  /// In en, this message translates to:
  /// **'Your recipient is not available yet.'**
  String get eventDrawUnavailable;

  /// Exchange draw cannot currently be completed or read
  ///
  /// In en, this message translates to:
  /// **'The draw is unavailable or has already been run. Check the participants and try again.'**
  String get eventDrawConflict;

  /// Event target amount input
  ///
  /// In en, this message translates to:
  /// **'Target amount'**
  String get eventTarget;

  /// Empty event list
  ///
  /// In en, this message translates to:
  /// **'No events yet.'**
  String get eventEmpty;

  /// Event loading or saving failed
  ///
  /// In en, this message translates to:
  /// **'Could not load or save events. Please try again.'**
  String get eventFailed;

  /// Events require a connection
  ///
  /// In en, this message translates to:
  /// **'Connect to view or create events.'**
  String get eventOffline;

  /// Event validation error
  ///
  /// In en, this message translates to:
  /// **'Check the date, person, amount and currency.'**
  String get eventInvalid;

  /// Event creation confirmation
  ///
  /// In en, this message translates to:
  /// **'Event created.'**
  String get eventCreated;

  /// Title and action for managing a shared purchase.
  ///
  /// In en, this message translates to:
  /// **'Shared purchase'**
  String get purchaseTitle;

  /// Action to create a shared purchase.
  ///
  /// In en, this message translates to:
  /// **'Create shared purchase'**
  String get purchaseCreate;

  /// Explains how a purchase currency is selected.
  ///
  /// In en, this message translates to:
  /// **'Optional three-letter currency. The wish currency takes precedence; otherwise your preference is used if blank.'**
  String get purchaseCurrencyHint;

  /// Explains how purchase invitations are delivered.
  ///
  /// In en, this message translates to:
  /// **'Added connections can see an invitation in the app. No email or push notification is sent.'**
  String get purchaseInvitationHint;

  /// Heading for received shared purchase invitations.
  ///
  /// In en, this message translates to:
  /// **'Shared purchase invitations'**
  String get purchaseInvitationsTitle;

  /// Empty purchase invitation inbox.
  ///
  /// In en, this message translates to:
  /// **'No shared purchase invitations.'**
  String get purchaseInvitationsEmpty;

  /// Explains the limited details in a purchase invitation.
  ///
  /// In en, this message translates to:
  /// **'Ask the inviter for gift details. An invitation is not a recorded payment.'**
  String get purchaseInvitationsHint;

  /// Purchase invitation inbox is unavailable offline.
  ///
  /// In en, this message translates to:
  /// **'Connect to see shared purchase invitations.'**
  String get purchaseInvitationsOffline;

  /// Purchase invitation inbox failed to load.
  ///
  /// In en, this message translates to:
  /// **'Could not load shared purchase invitations. Try again.'**
  String get purchaseInvitationsFailed;

  /// The reserver as a participant.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get purchaseSelf;

  /// Participant selection label.
  ///
  /// In en, this message translates to:
  /// **'Participant'**
  String get purchaseParticipant;

  /// Action to add a purchase participant.
  ///
  /// In en, this message translates to:
  /// **'Add participant'**
  String get purchaseAdd;

  /// Action to edit a participant amount.
  ///
  /// In en, this message translates to:
  /// **'Edit amount'**
  String get purchaseEdit;

  /// Action to remove a participant.
  ///
  /// In en, this message translates to:
  /// **'Remove participant'**
  String get purchaseRemove;

  /// Participant amount label.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get purchaseAmount;

  /// Invalid participant amount.
  ///
  /// In en, this message translates to:
  /// **'Enter a non-negative amount with at most four decimal places.'**
  String get purchaseAmountInvalid;

  /// Explains why a purchase is locked.
  ///
  /// In en, this message translates to:
  /// **'A settlement has been recorded. Participants cannot be changed.'**
  String get purchaseSettled;

  /// Purchase unavailable while offline.
  ///
  /// In en, this message translates to:
  /// **'Offline: reconnect to manage this purchase.'**
  String get purchaseOffline;

  /// Purchase dialog session changed.
  ///
  /// In en, this message translates to:
  /// **'Your session changed. Close this dialog and try again.'**
  String get purchaseSessionChanged;

  /// Purchase request failed.
  ///
  /// In en, this message translates to:
  /// **'Could not load or update this purchase. Try again.'**
  String get purchaseFailed;

  /// Purchase changed concurrently or was settled.
  ///
  /// In en, this message translates to:
  /// **'The purchase or reservation changed. Reload before trying again.'**
  String get purchaseConflict;

  /// Purchase request contained invalid input.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid currency or amount and try again.'**
  String get purchaseInvalid;

  /// Purchase resource is unavailable.
  ///
  /// In en, this message translates to:
  /// **'The reservation or participant is no longer available.'**
  String get purchaseUnavailable;

  /// Character counter under a text field.
  ///
  /// In en, this message translates to:
  /// **'{count}/{max}'**
  String characterCounter(int count, int max);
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
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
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
