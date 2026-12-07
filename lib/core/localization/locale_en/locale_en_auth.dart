part of 'locale_en.dart';

final class GPLocaleEnAuth implements GPLocaleBaseAuth {
  const GPLocaleEnAuth();

  @override
  String get signInTitle => 'Sign in to sync';

  @override
  String get signInLead => 'Everything on this device stays as it is. Once you sign in, Pockit backs it up and keeps your other devices in sync.';

  @override
  String get signUpTitle => 'Create an account';

  @override
  String get signUpLead => 'What is already on this device moves into your new account. Nothing is lost.';

  @override
  String get email => 'Email';

  @override
  String get emailHint => 'you@example.com';

  @override
  String get password => 'Password';

  @override
  String passwordHelper(int minLength) => 'At least $minLength characters.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get signIn => 'Sign in';

  @override
  String get signUp => 'Create account';

  @override
  String get noAccount => 'No account yet?';

  @override
  String get haveAccount => 'Already have an account?';

  @override
  String get signInWithThisEmail => 'Sign in with this email';

  @override
  String get close => 'Close';

  @override
  String get signedIn => 'Signed in.';

  @override
  String get signedUp => 'Account created.';

  @override
  String get syncTitle => 'Sync across devices';

  @override
  String get syncSignedOutBody => 'Optional. Sign in to back up your data and use it on more than one device.';

  @override
  String syncSignedInBody(String email) => 'Signed in as $email';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncDone => 'Everything is synced.';

  @override
  String syncNeedsAttention(int count) => '${count == 1 ? '1 change' : '$count changes'} could not be synced and ${count == 1 ? 'needs' : 'need'} a look.';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutBlockedTitle => "You can't sign out yet";

  @override
  String signOutBlockedBody(int count) =>
      '${count == 1 ? '1 change is' : '$count changes are'} not backed up to your account yet. Signing out now would delete '
      "${count == 1 ? 'it' : 'them'} from this device. Sign out once syncing is done.";

  @override
  String get gotIt => 'Got it';

  @override
  String get signOutConfirmTitle => 'Sign out of Pockit?';

  @override
  String get signOutConfirmBody => 'Your data will be removed from this device. Everything synced stays in your account; sign in again to bring it back. Your language stays.';

  @override
  String get signedOut => 'Signed out.';
}
