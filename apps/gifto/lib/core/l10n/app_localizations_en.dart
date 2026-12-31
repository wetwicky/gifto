// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get exportAction => 'Export my data';

  @override
  String get exportWorking => 'Preparing export...';

  @override
  String get exportPrivacy =>
      'Your export contains private information. Choose a safe place to save it.';

  @override
  String get exportOffline => 'Connect to the internet to export your data.';

  @override
  String get exportFailed =>
      'Could not export your data. Check your account and connection, then try again.';

  @override
  String get reservationCreated => 'Wish reserved.';

  @override
  String get visibilityTitle => 'Reservation visibility';

  @override
  String get visibilityExplanation =>
      'Choose what the list owner can see about your reservation.';

  @override
  String get visibilityNothing => 'Nothing';

  @override
  String get visibilityAnonymous => 'Reserved, without my name';

  @override
  String get visibilityFull => 'Reserved, with my name';

  @override
  String get visibilitySave => 'Save';

  @override
  String get visibilityUpdated => 'Reservation visibility updated.';

  @override
  String get visibilityFailed =>
      'Could not update visibility. Refresh and try again.';

  @override
  String get reportList => 'Report list';

  @override
  String get reportPerson => 'Report person';

  @override
  String get reportReason => 'Reason for report';

  @override
  String get reportSubmit => 'Send report';

  @override
  String get reportClose => 'Close';

  @override
  String get reportSuccess => 'Report received for review. Thank you.';

  @override
  String get reportFailed => 'Could not send this report. Please try again.';

  @override
  String get reportOffline => 'Connect to the internet to send a report.';

  @override
  String get reportSessionChanged =>
      'Your session changed. Close this dialog and try again.';

  @override
  String sharedListOwnerLabel(String name) {
    return 'Shared by $name';
  }

  @override
  String get sharedListOwnerUnnamed =>
      'Shared by a connection without a display name';

  @override
  String get sharingTitle => 'Share this list';

  @override
  String get sharingExplanation =>
      'Only the connections you choose can see this list. Turn off access to stop sharing.';

  @override
  String get sharingOffline => 'Offline: sharing cannot be changed.';

  @override
  String get sharingNoConnections =>
      'No active connections. Accept an invitation in Connections first.';

  @override
  String get sharingUnnamed => 'Connection without a display name';

  @override
  String get sharingAllowed => 'Can see the wishes';

  @override
  String get sharingPrivate => 'Cannot see this list';

  @override
  String get sharingGranted => 'List shared.';

  @override
  String get sharingRevoked => 'Access revoked.';

  @override
  String get sharingConflict =>
      'Sharing changed elsewhere. Review the refreshed settings and try again.';

  @override
  String get sharingFailed => 'Could not load or change sharing. Try again.';

  @override
  String get sharingGone => 'This list is no longer available to you.';

  @override
  String get sharingVerify =>
      'Verify your email in Connections to see or share lists.';

  @override
  String get sharedListsTitle => 'Shared with me';

  @override
  String get sharedListsEmpty => 'No lists are currently shared with you.';

  @override
  String get sharedListsOffline =>
      'Offline: already-loaded shared wishes are read-only. Reconnect to check access.';

  @override
  String get reserveWish => 'Reserve';

  @override
  String get reserveWishConfirm =>
      'Reserve this wish? The list owner will not see it.';

  @override
  String get myReservations => 'My reservations';

  @override
  String get reservationNoAccess => 'List no longer available';

  @override
  String reservationReference(String reference) {
    return 'Reference: $reference';
  }

  @override
  String get cancelReservation => 'Cancel reservation';

  @override
  String get reservationNeedsRefresh => 'Refresh to manage this reservation.';

  @override
  String get cancelReservationConfirm =>
      'Cancel this reservation? Someone else can reserve the wish.';

  @override
  String get cancelReservationSuccess => 'Reservation cancelled.';

  @override
  String get cancelReservationFailed =>
      'Could not cancel this reservation. Refresh and try again.';

  @override
  String get myReservationsFailed =>
      'Could not load your reservations. Refresh to try again.';

  @override
  String get reservedByYou => 'Reserved by you';

  @override
  String get wishAvailable => 'Available';

  @override
  String get reservedUnnamed => 'Reserved';

  @override
  String reservedBy(String name) {
    return 'Reserved by $name';
  }

  @override
  String get reserveWishSuccess =>
      'Wish reserved. The list owner cannot see your reservation.';

  @override
  String get reserveWishConflict =>
      'Could not reserve: the wish may already be reserved or the list changed. Refresh and try again.';

  @override
  String get reserveWishUnavailable =>
      'This wish is no longer available to you.';

  @override
  String get reserveWishFailed =>
      'Could not confirm the reservation. Check your connection before trying again.';

  @override
  String get invitationsTitle => 'Connections';

  @override
  String get connectionsTitle => 'Manage connections';

  @override
  String get connectionsEmpty => 'You have no connections.';

  @override
  String get connectionUnnamed => 'Unnamed connection';

  @override
  String get connectionRemove => 'Remove';

  @override
  String get connectionRemoveTitle => 'Remove connection?';

  @override
  String get connectionRemoveExplanation =>
      'You will both lose access to lists shared with each other. Reservations will remain and can still be managed. Reconnecting will not restore old shares.';

  @override
  String get connectionRemoved => 'Connection removed.';

  @override
  String get connectionUnavailable =>
      'This connection is no longer available. The list has been refreshed.';

  @override
  String get connectionFailed =>
      'Could not load or remove the connection. Please retry.';

  @override
  String get invitationsTooltip => 'Connections and invitations';

  @override
  String get inviteEmail => 'Email address';

  @override
  String get inviteSend => 'Send invitation';

  @override
  String get inviteSent => 'Invitation sent.';

  @override
  String get invitePending => 'Invitation already sent.';

  @override
  String get inviteConnected => 'You are already connected.';

  @override
  String get inviteInvalid => 'Enter another valid email address.';

  @override
  String get inviteFailed => 'Could not complete the request. Try again.';

  @override
  String get invitationsIncoming => 'Invitations received';

  @override
  String get invitationsEmpty => 'No invitations yet.';

  @override
  String get inviteAccept => 'Accept';

  @override
  String get inviteDecline => 'Decline';

  @override
  String get inviteAccepted => 'Invitation accepted.';

  @override
  String get inviteDeclined => 'Invitation declined.';

  @override
  String get inviteUnavailable => 'This invitation is no longer available.';

  @override
  String get inviteVerifyRequired =>
      'Verify your email to send or see invitations.';

  @override
  String get inviteNoEmail =>
      'Your account has no email address. Add and verify an email with your sign-in provider, then sign in again.';

  @override
  String get inviteVerificationSent =>
      'Verification email sent. Open the link, then check again here.';

  @override
  String get inviteVerificationNotReady => 'Your email is not verified yet.';

  @override
  String get inviteCheckVerification => 'Check verification';

  @override
  String get inviteVerificationFailed =>
      'Could not send or check verification. Try again.';

  @override
  String get wishAmountLabel => 'Amount (optional)';

  @override
  String get wishAmountHint => 'Up to 99,999,999.9999; leave blank to remove';

  @override
  String get wishAmountInvalid =>
      'Enter a non-negative amount with at most four decimal places, up to 99,999,999.9999.';

  @override
  String get wishCurrencyLabel => 'Amount currency';

  @override
  String get wishCurrencyInvalid =>
      'Enter a supported three-letter currency code.';

  @override
  String get currencyTitle => 'Default currency';

  @override
  String get currencyNotSet => 'No default currency';

  @override
  String currencyCurrent(String currency) {
    return 'Default currency: $currency';
  }

  @override
  String get currencyEdit => 'Set default currency';

  @override
  String get currencyHint =>
      'Three-letter currency code, for example CAD or EUR';

  @override
  String get currencyInvalid => 'Enter a supported three-letter currency code.';

  @override
  String get currencySaveFailed => 'Could not save your currency. Try again.';

  @override
  String get currencyConflict =>
      'Your profile changed. Check the currency and try again.';

  @override
  String get currencySaved => 'Default currency saved.';

  @override
  String get wishLinksLabel => 'Links';

  @override
  String get wishLinkLabel => 'Product link';

  @override
  String get wishLinkAdd => 'Add a link';

  @override
  String get wishLinkRemove => 'Remove link';

  @override
  String get wishLinksInvalid => 'Enter a valid HTTP or HTTPS web address.';

  @override
  String get appTitle => 'gifto';

  @override
  String get homeTitle => 'gifto';

  @override
  String get offlineBanner => 'Offline';

  @override
  String get signUpStart => 'Create an account';

  @override
  String homeAccount(String email) {
    return 'Account: $email';
  }

  @override
  String get signOut => 'Sign out';

  @override
  String get ageScreenQuestion => 'What is your month and year of birth?';

  @override
  String get ageScreenMonth => 'Month';

  @override
  String get ageScreenYear => 'Year';

  @override
  String get continueAction => 'Continue';

  @override
  String get ageScreenUnderFourteen =>
      'This version of the app does not offer accounts to people under 14. Access with a parent or guardian\'s consent is planned for later.';

  @override
  String get legalTitle => 'Privacy policy and terms';

  @override
  String get legalPrivacyPolicy => 'Privacy policy';

  @override
  String get legalTerms => 'Terms of use';

  @override
  String get linkOpenFailed => 'Could not open the link.';

  @override
  String get legalAcknowledge =>
      'I have read and accept the privacy policy and terms of use.';

  @override
  String get accountStepTitle => 'Email and password';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint => 'At least 12 characters.';

  @override
  String get passwordTooShort => 'Password must be at least 12 characters.';

  @override
  String get passwordRefused =>
      'This password was refused. Choose another one.';

  @override
  String get emailInvalid => 'This email address is not valid.';

  @override
  String get emailAlreadyInUse =>
      'An account already exists with this email address. Sign in instead.';

  @override
  String get accountCreationFailed =>
      'Could not create your account. Try again.';

  @override
  String get createAccountAction => 'Create account';

  @override
  String get verifyEmailTitle => 'Check your email';

  @override
  String get verifyEmailBody =>
      'We sent you a confirmation link. Open it to activate your account; this page will then continue automatically.';

  @override
  String get verifyEmailSpamHint =>
      'The email comes from a free address: if it does not arrive, check your spam folder.';

  @override
  String get onboardingFailed =>
      'Could not finish creating your account. Retrying shortly.';

  @override
  String get legalVersionsFailed =>
      'Could not load the privacy policy and terms version.';

  @override
  String get retryAction => 'Try again';

  @override
  String get signInStart => 'Sign in';

  @override
  String get signInTitle => 'Sign in';

  @override
  String get signInAction => 'Sign in';

  @override
  String get signInInvalidCredentials =>
      'The email address or password is not correct.';

  @override
  String get signInInvalidEmail => 'This email address is not valid.';

  @override
  String get signInEmailRequired => 'Enter your email address.';

  @override
  String get signInPasswordRequired => 'Enter your password.';

  @override
  String get signInTooManyRequests => 'Too many attempts. Try again later.';

  @override
  String get signInNetworkFailed =>
      'No connection. Check your network and try again.';

  @override
  String get signInFailed => 'Could not sign in. Try again.';

  @override
  String get signInNoAccount => 'No account yet? Create an account';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get goToSignIn => 'Sign in';

  @override
  String get resendVerification => 'Resend email';

  @override
  String get resendVerificationFailed =>
      'Could not resend the email. Try again later.';

  @override
  String get finishSignUpTitle => 'Finish creating your account';

  @override
  String get finishSignUpBody =>
      'Your email address is confirmed. Accept the privacy policy and terms to finish.';

  @override
  String get finishSignUpFailed =>
      'Could not finish creating your account. Try again.';

  @override
  String get sessionUnreadable => 'Could not read your session.';

  @override
  String homeDisplayName(String name) {
    return 'Display name: $name';
  }

  @override
  String get homeDisplayNameNotSet => 'No display name set';

  @override
  String get editDisplayName => 'Edit name';

  @override
  String get addDisplayName => 'Add a name';

  @override
  String get displayNameTitle => 'Display name';

  @override
  String get displayNameLabel => 'Display name';

  @override
  String get displayNameHint => 'At most 50 characters.';

  @override
  String get displayNameRequired => 'Enter a display name.';

  @override
  String get displayNameTooLong =>
      'Display name must be at most 50 characters.';

  @override
  String get displayNameInvalidCharacters =>
      'This name contains characters that are not allowed.';

  @override
  String get saveAction => 'Save';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get displayNameSaved => 'Display name saved.';

  @override
  String get displayNameSaveFailed => 'Could not save your name. Try again.';

  @override
  String get displayNameConflict =>
      'Your name was changed elsewhere. Review it and save again.';

  @override
  String get displayNameOffline => 'Offline: your name cannot be edited.';

  @override
  String get profileLoadFailed => 'Could not load your profile. Try again.';

  @override
  String get listsTitle => 'My lists';

  @override
  String get profileTooltip => 'Profile';

  @override
  String get profileTitle => 'Profile';

  @override
  String get listsEmpty => 'You do not have any lists yet.';

  @override
  String get createListAction => 'Create a list';

  @override
  String get createListTitle => 'New list';

  @override
  String get createListSubmit => 'Create';

  @override
  String get renameListTitle => 'Rename list';

  @override
  String renameListTooltip(String name) {
    return 'Rename \"$name\"';
  }

  @override
  String get listNameLabel => 'List name';

  @override
  String get listNameHint => 'At most 80 characters.';

  @override
  String get listNameRequired => 'Enter a list name.';

  @override
  String get listNameTooLong => 'List name must be at most 80 characters.';

  @override
  String get listNameInvalidCharacters =>
      'This name contains characters that are not allowed.';

  @override
  String get listCreated => 'List created.';

  @override
  String get listRenamed => 'List renamed.';

  @override
  String get listLimitReached => 'You already have 50 lists.';

  @override
  String get listSaveFailed => 'Could not save the list. Try again.';

  @override
  String get listRenameConflict =>
      'This list was changed elsewhere. Review its name and save again.';

  @override
  String get listGone => 'This list is no longer available.';

  @override
  String get listsLoadFailed => 'Could not load your lists. Try again.';

  @override
  String get listsOffline => 'Offline: your lists cannot be edited.';

  @override
  String get addWishAction => 'Add a wish';

  @override
  String get addWishTitle => 'New wish';

  @override
  String get addWishSubmit => 'Add';

  @override
  String get editWishTitle => 'Edit wish';

  @override
  String editWishTooltip(String name) {
    return 'Edit \"$name\"';
  }

  @override
  String deleteWishTooltip(String name) {
    return 'Delete \"$name\"';
  }

  @override
  String get wishNameLabel => 'Wish name';

  @override
  String get wishNameHint => 'At most 120 characters.';

  @override
  String get wishNameRequired => 'Enter a wish name.';

  @override
  String get wishNameTooLong => 'Wish name must be at most 120 characters.';

  @override
  String get wishNameInvalidCharacters =>
      'This name contains characters that are not allowed.';

  @override
  String get wishNotesLabel => 'Notes (optional)';

  @override
  String get wishNotesHint => 'At most 1,000 characters.';

  @override
  String get wishNotesTooLong => 'Notes must be at most 1,000 characters.';

  @override
  String get wishNotesInvalidCharacters =>
      'Notes contain characters that are not allowed.';

  @override
  String get wishesEmpty => 'This list does not have any wishes yet.';

  @override
  String get wishAdded => 'Wish added.';

  @override
  String get wishUpdated => 'Wish updated.';

  @override
  String get wishDeleted => 'Wish deleted.';

  @override
  String get wishLimitReached => 'This list already has 200 wishes.';

  @override
  String get wishSaveFailed => 'Could not save the wish. Try again.';

  @override
  String get wishDeleteFailed => 'Could not delete the wish. Try again.';

  @override
  String get wishEditConflict =>
      'This wish was changed elsewhere. Review it and save again.';

  @override
  String get wishDeleteConflict =>
      'This wish was changed elsewhere. Review it before deleting.';

  @override
  String get wishGone => 'This wish is no longer in the list.';

  @override
  String get deleteWishTitle => 'Delete this wish?';

  @override
  String deleteWishText(String name) {
    return '\"$name\" will be removed from the list.';
  }

  @override
  String get deleteAction => 'Delete';

  @override
  String get listDetailLoadFailed => 'Could not load this list. Try again.';

  @override
  String get listDetailOffline => 'Offline: wishes cannot be edited.';

  @override
  String get deleteListTooltip => 'Delete list';

  @override
  String deleteListTitle(String name) {
    return 'Delete list \"$name\"?';
  }

  @override
  String get listDeleted => 'List deleted.';

  @override
  String get listDeleteFailed => 'Could not delete the list. Try again.';

  @override
  String get listDeleteConflict =>
      'This list was changed elsewhere. Review it before deleting.';

  @override
  String deleteListConfirmationText(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Its $countString wishes will also be deleted. This action is permanent.',
      one: 'Its wish will also be deleted. This action is permanent.',
      zero: 'This action is permanent.',
    );
    return '$_temp0';
  }

  @override
  String get eventsTitle => 'Events';

  @override
  String get eventCreate => 'Create event';

  @override
  String get eventBirthday => 'Birthday';

  @override
  String get eventUnnamedPerson => 'Unnamed person';

  @override
  String get eventExchange => 'Gift exchange';

  @override
  String get pollTitle => 'Date poll';

  @override
  String get pollCreate => 'Propose dates instead';

  @override
  String get pollAddDate => 'Add a proposed date';

  @override
  String get pollVotes => 'votes';

  @override
  String get pollMost => 'Most available';

  @override
  String get pollSaveVotes => 'Save my votes';

  @override
  String get pollChoose => 'Choose this date';

  @override
  String get pollConfirm => 'Choose this date? Voting will close.';

  @override
  String get eventBeneficiary => 'Birthday person';

  @override
  String get eventParticipants => 'Participants';

  @override
  String get eventYou => 'You';

  @override
  String get eventDate => 'Date';

  @override
  String get eventYearly => 'Repeats yearly';

  @override
  String get eventDraw => 'Run draw';

  @override
  String get eventDrawConfirm =>
      'This occurrence cannot be drawn again. Add exclusions before running the draw.';

  @override
  String get eventExclusionHelp =>
      'Enter pairings you want to exclude, including any previous pairing you know. Previous draws are not revealed.';

  @override
  String get eventExclusionGiver => 'Gift giver';

  @override
  String get eventExclusionRecipient => 'Cannot give to';

  @override
  String get eventExclusionMutual => 'Exclude both directions (couple)';

  @override
  String get eventExclusionAdd => 'Add exclusion';

  @override
  String get eventExclusionRemove => 'Remove exclusion';

  @override
  String get eventExclusionLimit =>
      'Exclusions support up to 128 participants and 4096 pairings.';

  @override
  String get eventDrawImpossible =>
      'No complete draw satisfies these exclusions. Change the exclusions and try again.';

  @override
  String get eventDrawn => 'The draw is complete.';

  @override
  String get eventMyRecipient => 'My recipient';

  @override
  String get eventDrawUnavailable => 'Your recipient is not available yet.';

  @override
  String get eventDrawConflict =>
      'The draw is unavailable or has already been run. Check the participants and try again.';

  @override
  String get eventTarget => 'Target amount';

  @override
  String get eventEmpty => 'No events yet.';

  @override
  String get eventFailed => 'Could not load or save events. Please try again.';

  @override
  String get eventOffline => 'Connect to view or create events.';

  @override
  String get eventInvalid => 'Check the date, person, amount and currency.';

  @override
  String get eventCreated => 'Event created.';

  @override
  String get purchaseTitle => 'Shared purchase';

  @override
  String get purchaseCreate => 'Create shared purchase';

  @override
  String get purchaseCurrencyHint =>
      'Optional three-letter currency. The wish currency takes precedence; otherwise your preference is used if blank.';

  @override
  String get purchaseInvitationHint =>
      'Added connections can see an invitation in the app. No email or push notification is sent.';

  @override
  String get purchaseInvitationsTitle => 'Shared purchase invitations';

  @override
  String get purchaseInvitationsEmpty => 'No shared purchase invitations.';

  @override
  String get purchaseInvitationsHint =>
      'Ask the inviter for gift details. An invitation is not a recorded payment.';

  @override
  String get purchaseInvitationsOffline =>
      'Connect to see shared purchase invitations.';

  @override
  String get purchaseInvitationsFailed =>
      'Could not load shared purchase invitations. Try again.';

  @override
  String get purchaseSelf => 'You';

  @override
  String get purchaseParticipant => 'Participant';

  @override
  String get purchaseAdd => 'Add participant';

  @override
  String get purchaseEdit => 'Edit amount';

  @override
  String get purchaseRemove => 'Remove participant';

  @override
  String get purchaseAmount => 'Amount';

  @override
  String get purchaseAmountInvalid =>
      'Enter a non-negative amount with at most four decimal places.';

  @override
  String get purchaseSettled =>
      'A settlement has been recorded. Participants cannot be changed.';

  @override
  String get purchaseOffline => 'Offline: reconnect to manage this purchase.';

  @override
  String get purchaseSessionChanged =>
      'Your session changed. Close this dialog and try again.';

  @override
  String get purchaseFailed =>
      'Could not load or update this purchase. Try again.';

  @override
  String get purchaseConflict =>
      'The purchase or reservation changed. Reload before trying again.';

  @override
  String get purchaseInvalid =>
      'Choose a valid currency or amount and try again.';

  @override
  String get purchaseUnavailable =>
      'The reservation or participant is no longer available.';

  @override
  String characterCounter(int count, int max) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return '$countString/$maxString';
  }
}
