import 'package:flutter/material.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/google_auth.dart';
import 'package:sajilyatra/repository/trip_share_service.dart';
import 'package:sajilyatra/view/authentication/language_select.dart';

/// Asks "Log out?", and if the user agrees, ends the session and goes to the
/// language selection screen with nothing to go back to.
Future<void> confirmLogOut(BuildContext context) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.tr('Log out?')),
      content: Text(context.tr('You will need to log in again to use your account.')),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Cancel'))),
        TextButton(
            key: const Key('confirm-logout'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Log out'))),
      ],
    ),
  );
  if (yes != true || !context.mounted) return;
  final nav = Navigator.of(context);
  await TripShareService.instance.leave(); // a ride ends with the session
  await AccountStore.instance.logOut();
  await GoogleAuth().signOut();
  nav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LanguageSelectScreen()), (_) => false);
}

/// A log-out button for an app bar; shows nothing for a guest.
class LogOutButton extends StatelessWidget {
  const LogOutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AccountStore.instance,
      builder: (context, _) => AccountStore.instance.loggedIn
          ? IconButton(
              key: const Key('logout'),
              tooltip: context.tr('Log out'),
              icon: const Icon(Icons.logout),
              onPressed: () => confirmLogOut(context),
            )
          : const SizedBox.shrink(),
    );
  }
}
