/// Application route paths.
abstract final class AppRoutes {
  static const home = '/';
  static const signIn = '/sign-in';
  static const signUpPrefix = '/sign-up/';
  static const signUpAge = '/sign-up/age';
  static const signUpTerms = '/sign-up/terms';
  static const signUpAccount = '/sign-up/account';
  static const signUpVerifyEmail = '/sign-up/verify-email';
  static const signUpFinish = '/sign-up/finish';
  static const profile = '/profile';
  static const displayName = '/profile/display-name';
  static const invitations = '/invitations';
  static const events = '/events';
  static const sharedLists = '/shared-lists';
  static const sharedList = '/shared-lists/:listId';
  static const sharing = '/lists/:listId/sharing';
  static String sharedListPath(String listId) => '/shared-lists/$listId';
  static String sharingPath(String listId) => '/lists/$listId/sharing';
  static const listsPrefix = '/lists/';
  static const newList = '/lists/new';
  static const listDetail = '/lists/:listId';
  static const renameList = '/lists/:listId/rename';
  static const newWish = '/lists/:listId/wishes/new';
  static const editWish = '/lists/:listId/wishes/:wishId/edit';

  static String listDetailPath(String listId) => '/lists/$listId';
  static String renameListPath(String listId) => '/lists/$listId/rename';
  static String newWishPath(String listId) => '/lists/$listId/wishes/new';
  static String editWishPath(String listId, String wishId) =>
      '/lists/$listId/wishes/$wishId/edit';
}
