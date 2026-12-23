import 'package:flutter/material.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/view/authentication/role_select.dart';

/// True when the user has an account. A guest is asked to sign up instead:
/// what is shared with everybody needs a person behind it.
Future<bool> hasAccountOrAsk(BuildContext context) async {
  if (AccountStore.instance.loggedIn) return true;
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.tr('You need an account')),
      content: Text(context.tr(
          'Sign up to share with other passengers. Your name and number are not shown.')),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Not now'))),
        TextButton(
            key: const Key('prompt-sign-up'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Sign up'))),
      ],
    ),
  );
  if (yes == true && context.mounted) {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => const RoleSelectScreen()));
  }
  return false;
}
