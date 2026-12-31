// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get exportAction => 'Exporter mes données';

  @override
  String get exportWorking => 'Préparation de l’exportation...';

  @override
  String get exportPrivacy =>
      'Ton exportation contient des renseignements privés. Choisis un endroit sûr pour l’enregistrer.';

  @override
  String get exportOffline =>
      'Connecte-toi à Internet pour exporter tes données.';

  @override
  String get exportFailed =>
      'Impossible d’exporter tes données. Vérifie ton compte et ta connexion, puis réessaie.';

  @override
  String get reservationCreated => 'Souhait réservé.';

  @override
  String get visibilityTitle => 'Visibilité de la réservation';

  @override
  String get visibilityExplanation =>
      'Choisis ce que la personne propriétaire de la liste peut voir de ta réservation.';

  @override
  String get visibilityNothing => 'Rien';

  @override
  String get visibilityAnonymous => 'Réservé, sans mon nom';

  @override
  String get visibilityFull => 'Réservé, avec mon nom';

  @override
  String get visibilitySave => 'Enregistrer';

  @override
  String get visibilityUpdated => 'Visibilité de la réservation mise à jour.';

  @override
  String get visibilityFailed =>
      'Impossible de modifier la visibilité. Actualise et réessaie.';

  @override
  String get reportList => 'Signaler la liste';

  @override
  String get reportPerson => 'Signaler la personne';

  @override
  String get reportReason => 'Raison du signalement';

  @override
  String get reportSubmit => 'Envoyer le signalement';

  @override
  String get reportClose => 'Fermer';

  @override
  String get reportSuccess => 'Signalement reçu pour examen. Merci.';

  @override
  String get reportFailed => 'Impossible d’envoyer ce signalement. Réessaie.';

  @override
  String get reportOffline =>
      'Connecte-toi à Internet pour envoyer un signalement.';

  @override
  String get reportSessionChanged =>
      'Ta session a changé. Ferme cette fenêtre et réessaie.';

  @override
  String sharedListOwnerLabel(String name) {
    return 'Partagée par $name';
  }

  @override
  String get sharedListOwnerUnnamed =>
      'Partagée par une relation sans nom d’affichage';

  @override
  String get sharingTitle => 'Partager cette liste';

  @override
  String get sharingExplanation =>
      'Seules les relations que tu choisis peuvent voir cette liste. Désactive l’accès pour arrêter le partage.';

  @override
  String get sharingOffline =>
      'Hors ligne : le partage ne peut pas être modifié.';

  @override
  String get sharingNoConnections =>
      'Aucune relation active. Accepte d’abord une invitation dans Relations.';

  @override
  String get sharingUnnamed => 'Relation sans nom d’affichage';

  @override
  String get sharingAllowed => 'Peut voir les souhaits';

  @override
  String get sharingPrivate => 'Ne peut pas voir cette liste';

  @override
  String get sharingGranted => 'Liste partagée.';

  @override
  String get sharingRevoked => 'Accès révoqué.';

  @override
  String get sharingConflict =>
      'Le partage a changé ailleurs. Vérifie les paramètres actualisés et réessaie.';

  @override
  String get sharingFailed =>
      'Impossible de charger ou de modifier le partage. Réessaie.';

  @override
  String get sharingGone => 'Cette liste n’est plus accessible.';

  @override
  String get sharingVerify =>
      'Vérifie ton courriel dans Relations pour voir ou partager des listes.';

  @override
  String get sharedListsTitle => 'Partagées avec moi';

  @override
  String get sharedListsEmpty =>
      'Aucune liste n’est actuellement partagée avec toi.';

  @override
  String get sharedListsOffline =>
      'Hors ligne : les souhaits partagés déjà chargés sont en lecture seule. Reconnecte-toi pour vérifier l’accès.';

  @override
  String get reserveWish => 'Réserver';

  @override
  String get reserveWishConfirm =>
      'Réserver ce souhait? La personne propriétaire ne le verra pas.';

  @override
  String get myReservations => 'Mes réservations';

  @override
  String get reservationNoAccess => 'Liste non disponible';

  @override
  String reservationReference(String reference) {
    return 'Référence : $reference';
  }

  @override
  String get cancelReservation => 'Annuler la réservation';

  @override
  String get reservationNeedsRefresh =>
      'Actualise pour gérer cette réservation.';

  @override
  String get cancelReservationConfirm =>
      'Annuler cette réservation? Une autre personne pourra réserver le souhait.';

  @override
  String get cancelReservationSuccess => 'Réservation annulée.';

  @override
  String get cancelReservationFailed =>
      'Impossible d’annuler cette réservation. Actualise et réessaie.';

  @override
  String get myReservationsFailed =>
      'Impossible de charger tes réservations. Actualise pour réessayer.';

  @override
  String get reservedByYou => 'Réservé par toi';

  @override
  String get wishAvailable => 'Disponible';

  @override
  String get reservedUnnamed => 'Réservé';

  @override
  String reservedBy(String name) {
    return 'Réservé par $name';
  }

  @override
  String get reserveWishSuccess =>
      'Souhait réservé. La personne propriétaire ne peut pas voir ta réservation.';

  @override
  String get reserveWishConflict =>
      'Réservation impossible : le souhait est peut-être déjà réservé ou la liste a changé. Actualise et réessaie.';

  @override
  String get reserveWishUnavailable => 'Ce souhait ne t’est plus accessible.';

  @override
  String get reserveWishFailed =>
      'Impossible de confirmer la réservation. Vérifie ta connexion avant de réessayer.';

  @override
  String get invitationsTitle => 'Relations';

  @override
  String get connectionsTitle => 'Gérer les relations';

  @override
  String get connectionsEmpty => 'Vous n\'avez aucune relation.';

  @override
  String get connectionUnnamed => 'Relation sans nom';

  @override
  String get connectionRemove => 'Supprimer';

  @override
  String get connectionRemoveTitle => 'Supprimer la relation ?';

  @override
  String get connectionRemoveExplanation =>
      'Vous perdrez tous les deux l\'accès aux listes partagées entre vous. Les réservations resteront et pourront être gérées. Une nouvelle relation ne rétablira pas les anciens partages.';

  @override
  String get connectionRemoved => 'Relation supprimée.';

  @override
  String get connectionUnavailable =>
      'Cette relation n\'est plus disponible. La liste a été actualisée.';

  @override
  String get connectionFailed =>
      'Impossible de charger ou de supprimer la relation. Veuillez réessayer.';

  @override
  String get invitationsTooltip => 'Relations et invitations';

  @override
  String get inviteEmail => 'Adresse courriel';

  @override
  String get inviteSend => 'Envoyer une invitation';

  @override
  String get inviteSent => 'Invitation envoyée.';

  @override
  String get invitePending => 'Invitation déjà envoyée.';

  @override
  String get inviteConnected => 'Vous êtes déjà en relation.';

  @override
  String get inviteInvalid => 'Entre une autre adresse courriel valide.';

  @override
  String get inviteFailed => 'La demande a échoué. Réessaie.';

  @override
  String get invitationsIncoming => 'Invitations reçues';

  @override
  String get invitationsEmpty => 'Aucune invitation pour le moment.';

  @override
  String get inviteAccept => 'Accepter';

  @override
  String get inviteDecline => 'Refuser';

  @override
  String get inviteAccepted => 'Invitation acceptée.';

  @override
  String get inviteDeclined => 'Invitation refusée.';

  @override
  String get inviteUnavailable => 'Cette invitation n’est plus disponible.';

  @override
  String get inviteVerifyRequired =>
      'Vérifie ton courriel pour envoyer ou voir les invitations.';

  @override
  String get inviteNoEmail =>
      'Ton compte n\'a pas d\'adresse courriel. Ajoute et vérifie une adresse auprès de ton fournisseur de connexion, puis reconnecte-toi.';

  @override
  String get inviteVerificationSent =>
      'Courriel de vérification envoyé. Ouvre le lien, puis vérifie ici.';

  @override
  String get inviteVerificationNotReady =>
      'Ton courriel n\'est pas encore vérifié.';

  @override
  String get inviteCheckVerification => 'Vérifier maintenant';

  @override
  String get inviteVerificationFailed => 'La vérification a échoué. Réessaie.';

  @override
  String get wishAmountLabel => 'Montant (facultatif)';

  @override
  String get wishAmountHint =>
      'Maximum 99 999 999,9999; laisser vide pour retirer';

  @override
  String get wishAmountInvalid =>
      'Entre un montant positif ou nul avec au plus quatre décimales, jusqu\'à 99 999 999,9999.';

  @override
  String get wishCurrencyLabel => 'Devise du montant';

  @override
  String get wishCurrencyInvalid =>
      'Entre un code de devise valide à trois lettres.';

  @override
  String get currencyTitle => 'Devise par défaut';

  @override
  String get currencyNotSet => 'Aucune devise par défaut';

  @override
  String currencyCurrent(String currency) {
    return 'Devise par défaut : $currency';
  }

  @override
  String get currencyEdit => 'Choisir la devise par défaut';

  @override
  String get currencyHint =>
      'Code de devise à trois lettres, par exemple CAD ou EUR';

  @override
  String get currencyInvalid =>
      'Entre un code de devise valide à trois lettres.';

  @override
  String get currencySaveFailed =>
      'Impossible d\'enregistrer ta devise. Réessaie.';

  @override
  String get currencyConflict =>
      'Ton profil a changé. Vérifie la devise et réessaie.';

  @override
  String get currencySaved => 'Devise par défaut enregistrée.';

  @override
  String get wishLinksLabel => 'Liens';

  @override
  String get wishLinkLabel => 'Lien vers un produit';

  @override
  String get wishLinkAdd => 'Ajouter un lien';

  @override
  String get wishLinkRemove => 'Retirer le lien';

  @override
  String get wishLinksInvalid => 'Entre une adresse Web HTTP ou HTTPS valide.';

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

  @override
  String homeDisplayName(String name) {
    return 'Nom affiché : $name';
  }

  @override
  String get homeDisplayNameNotSet => 'Aucun nom affiché';

  @override
  String get editDisplayName => 'Modifier le nom';

  @override
  String get addDisplayName => 'Ajouter un nom';

  @override
  String get displayNameTitle => 'Nom affiché';

  @override
  String get displayNameLabel => 'Nom affiché';

  @override
  String get displayNameHint => 'Au plus 50 caractères.';

  @override
  String get displayNameRequired => 'Entre un nom affiché.';

  @override
  String get displayNameTooLong =>
      'Le nom affiché doit avoir au plus 50 caractères.';

  @override
  String get displayNameInvalidCharacters =>
      'Ce nom contient des caractères qui ne sont pas permis.';

  @override
  String get saveAction => 'Enregistrer';

  @override
  String get cancelAction => 'Annuler';

  @override
  String get displayNameSaved => 'Nom affiché enregistré.';

  @override
  String get displayNameSaveFailed =>
      'Le nom n\'a pas été enregistré. Réessaie.';

  @override
  String get displayNameConflict =>
      'Ton nom a été modifié ailleurs. Vérifie-le et enregistre de nouveau.';

  @override
  String get displayNameOffline =>
      'Hors ligne : le nom ne peut pas être modifié.';

  @override
  String get profileLoadFailed => 'Impossible de charger ton profil. Réessaie.';

  @override
  String get listsTitle => 'Mes listes';

  @override
  String get profileTooltip => 'Profil';

  @override
  String get profileTitle => 'Profil';

  @override
  String get listsEmpty => 'Tu n\'as pas encore de liste.';

  @override
  String get createListAction => 'Créer une liste';

  @override
  String get createListTitle => 'Nouvelle liste';

  @override
  String get createListSubmit => 'Créer';

  @override
  String get renameListTitle => 'Renommer la liste';

  @override
  String renameListTooltip(String name) {
    return 'Renommer « $name »';
  }

  @override
  String get listNameLabel => 'Nom de la liste';

  @override
  String get listNameHint => 'Au plus 80 caractères.';

  @override
  String get listNameRequired => 'Entre un nom de liste.';

  @override
  String get listNameTooLong =>
      'Le nom de la liste doit avoir au plus 80 caractères.';

  @override
  String get listNameInvalidCharacters =>
      'Ce nom contient des caractères qui ne sont pas permis.';

  @override
  String get listCreated => 'Liste créée.';

  @override
  String get listRenamed => 'Liste renommée.';

  @override
  String get listLimitReached => 'Tu as déjà 50 listes.';

  @override
  String get listSaveFailed => 'La liste n\'a pas été enregistrée. Réessaie.';

  @override
  String get listRenameConflict =>
      'Cette liste a été modifiée ailleurs. Vérifie son nom et enregistre de nouveau.';

  @override
  String get listGone => 'Cette liste n\'est plus disponible.';

  @override
  String get listsLoadFailed => 'Impossible de charger tes listes. Réessaie.';

  @override
  String get listsOffline =>
      'Hors ligne : tes listes ne peuvent pas être modifiées.';

  @override
  String get addWishAction => 'Ajouter un souhait';

  @override
  String get addWishTitle => 'Nouveau souhait';

  @override
  String get addWishSubmit => 'Ajouter';

  @override
  String get editWishTitle => 'Modifier le souhait';

  @override
  String editWishTooltip(String name) {
    return 'Modifier « $name »';
  }

  @override
  String deleteWishTooltip(String name) {
    return 'Supprimer « $name »';
  }

  @override
  String get wishNameLabel => 'Nom du souhait';

  @override
  String get wishNameHint => 'Au plus 120 caractères.';

  @override
  String get wishNameRequired => 'Entre un nom de souhait.';

  @override
  String get wishNameTooLong =>
      'Le nom du souhait doit avoir au plus 120 caractères.';

  @override
  String get wishNameInvalidCharacters =>
      'Ce nom contient des caractères qui ne sont pas permis.';

  @override
  String get wishNotesLabel => 'Notes (facultatif)';

  @override
  String get wishNotesHint => 'Au plus 1 000 caractères.';

  @override
  String get wishNotesTooLong =>
      'Les notes doivent avoir au plus 1 000 caractères.';

  @override
  String get wishNotesInvalidCharacters =>
      'Les notes contiennent des caractères qui ne sont pas permis.';

  @override
  String get wishesEmpty => 'Cette liste n\'a pas encore de souhait.';

  @override
  String get wishAdded => 'Souhait ajouté.';

  @override
  String get wishUpdated => 'Souhait modifié.';

  @override
  String get wishDeleted => 'Souhait supprimé.';

  @override
  String get wishLimitReached => 'Cette liste a déjà 200 souhaits.';

  @override
  String get wishSaveFailed => 'Le souhait n\'a pas été enregistré. Réessaie.';

  @override
  String get wishDeleteFailed => 'Le souhait n\'a pas été supprimé. Réessaie.';

  @override
  String get wishEditConflict =>
      'Ce souhait a été modifié ailleurs. Vérifie-le et enregistre de nouveau.';

  @override
  String get wishDeleteConflict =>
      'Ce souhait a été modifié ailleurs. Vérifie-le avant de le supprimer.';

  @override
  String get wishGone => 'Ce souhait n\'est plus dans la liste.';

  @override
  String get deleteWishTitle => 'Supprimer ce souhait?';

  @override
  String deleteWishText(String name) {
    return '« $name » sera retiré de la liste.';
  }

  @override
  String get deleteAction => 'Supprimer';

  @override
  String get listDetailLoadFailed =>
      'Impossible de charger cette liste. Réessaie.';

  @override
  String get listDetailOffline =>
      'Hors ligne : les souhaits ne peuvent pas être modifiés.';

  @override
  String get deleteListTooltip => 'Supprimer la liste';

  @override
  String deleteListTitle(String name) {
    return 'Supprimer la liste « $name »?';
  }

  @override
  String get listDeleted => 'Liste supprimée.';

  @override
  String get listDeleteFailed => 'La liste n\'a pas été supprimée. Réessaie.';

  @override
  String get listDeleteConflict =>
      'Cette liste a été modifiée ailleurs. Vérifie-la avant de la supprimer.';

  @override
  String deleteListConfirmationText(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ses $countString souhaits seront aussi supprimés. Cette action est définitive.',
      one: 'Son souhait sera aussi supprimé. Cette action est définitive.',
      zero: 'Cette action est définitive.',
    );
    return '$_temp0';
  }

  @override
  String get eventsTitle => 'Événements';

  @override
  String get eventCreate => 'Créer un événement';

  @override
  String get eventBirthday => 'Anniversaire';

  @override
  String get eventUnnamedPerson => 'Personne sans nom';

  @override
  String get eventExchange => 'Échange de cadeaux';

  @override
  String get pollTitle => 'Sondage de dates';

  @override
  String get pollCreate => 'Proposer des dates à la place';

  @override
  String get pollAddDate => 'Ajouter une date proposée';

  @override
  String get pollVotes => 'votes';

  @override
  String get pollMost => 'Plus de disponibilités';

  @override
  String get pollSaveVotes => 'Enregistrer mes votes';

  @override
  String get pollChoose => 'Choisir cette date';

  @override
  String get pollConfirm => 'Choisir cette date ? Le vote sera clos.';

  @override
  String get eventBeneficiary => 'Personne fêtée';

  @override
  String get eventParticipants => 'Participants';

  @override
  String get eventYou => 'Toi';

  @override
  String get eventDate => 'Date';

  @override
  String get eventYearly => 'Se répète chaque année';

  @override
  String get eventDraw => 'Faire le tirage';

  @override
  String get eventDrawConfirm =>
      'Cette occurrence ne pourra pas être tirée de nouveau. Ajoute les exclusions avant le tirage.';

  @override
  String get eventExclusionHelp =>
      'Ajoute les paires à exclure, y compris une paire précédente que tu connais. Les anciens tirages ne sont pas révélés.';

  @override
  String get eventExclusionGiver => 'Personne qui donne';

  @override
  String get eventExclusionRecipient => 'Ne peut pas donner à';

  @override
  String get eventExclusionMutual => 'Exclure les deux sens (couple)';

  @override
  String get eventExclusionAdd => 'Ajouter une exclusion';

  @override
  String get eventExclusionRemove => 'Retirer l\'exclusion';

  @override
  String get eventExclusionLimit =>
      'Les exclusions acceptent au plus 128 participants et 4096 paires.';

  @override
  String get eventDrawImpossible =>
      'Aucun tirage complet ne respecte ces exclusions. Modifie-les et réessaie.';

  @override
  String get eventDrawn => 'Le tirage est terminé.';

  @override
  String get eventMyRecipient => 'Ma personne pigée';

  @override
  String get eventDrawUnavailable =>
      'La personne pigée n\'est pas encore disponible.';

  @override
  String get eventDrawConflict =>
      'Le tirage est indisponible ou a déjà été fait. Vérifie les participants et réessaie.';

  @override
  String get eventTarget => 'Montant cible';

  @override
  String get eventEmpty => 'Aucun événement pour le moment.';

  @override
  String get eventFailed =>
      'Impossible de charger ou d\'enregistrer les événements. Réessaie.';

  @override
  String get eventOffline => 'Connecte-toi pour voir ou créer des événements.';

  @override
  String get eventInvalid =>
      'Vérifie la date, la personne, le montant et la devise.';

  @override
  String get eventCreated => 'Événement créé.';

  @override
  String get purchaseTitle => 'Achat partagé';

  @override
  String get purchaseCreate => 'Créer un achat partagé';

  @override
  String get purchaseCurrencyHint =>
      'Code de devise facultatif à trois lettres. La devise du souhait prévaut; sinon, votre préférence est utilisée si le champ est vide.';

  @override
  String get purchaseInvitationHint =>
      'Les contacts ajoutés peuvent voir une invitation dans l\'application. Aucun courriel ni notification poussée n\'est envoyé.';

  @override
  String get purchaseInvitationsTitle => 'Invitations aux achats partagés';

  @override
  String get purchaseInvitationsEmpty =>
      'Aucune invitation à un achat partagé.';

  @override
  String get purchaseInvitationsHint =>
      'Demandez les détails du cadeau à la personne qui vous invite. Une invitation n\'est pas un paiement enregistré.';

  @override
  String get purchaseInvitationsOffline =>
      'Connectez-vous pour voir les invitations aux achats partagés.';

  @override
  String get purchaseInvitationsFailed =>
      'Impossible de charger les invitations aux achats partagés. Réessayez.';

  @override
  String get purchaseSelf => 'Vous';

  @override
  String get purchaseParticipant => 'Personne participante';

  @override
  String get purchaseAdd => 'Ajouter une personne';

  @override
  String get purchaseEdit => 'Modifier le montant';

  @override
  String get purchaseRemove => 'Retirer la personne';

  @override
  String get purchaseAmount => 'Montant';

  @override
  String get purchaseAmountInvalid =>
      'Entrez un montant positif ou nul avec au plus quatre décimales.';

  @override
  String get purchaseSettled =>
      'Un règlement a été enregistré. Les personnes participantes ne peuvent plus être modifiées.';

  @override
  String get purchaseOffline =>
      'Hors ligne : reconnectez-vous pour gérer cet achat.';

  @override
  String get purchaseSessionChanged =>
      'Votre session a changé. Fermez cette fenêtre et réessayez.';

  @override
  String get purchaseFailed =>
      'Impossible de charger ou modifier cet achat. Réessayez.';

  @override
  String get purchaseConflict =>
      'L\'achat ou la réservation a changé. Rechargez avant de réessayer.';

  @override
  String get purchaseInvalid =>
      'Choisissez une devise ou un montant valide et réessayez.';

  @override
  String get purchaseUnavailable =>
      'La réservation ou la personne n\'est plus disponible.';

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
