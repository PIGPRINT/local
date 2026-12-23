import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/phone_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/otp_repo.dart';
import 'package:sajilyatra/view/authentication/widgets/otp_step.dart';

/// Change (or add) the account's phone number: type the new number, confirm it
/// with a code, and the account moves to it. The old number stops working.
class ChangePhoneScreen extends StatefulWidget {
  final OtpProvider? provider; // tests pass a fake one
  const ChangePhoneScreen({super.key, this.provider});

  @override
  State<ChangePhoneScreen> createState() => _ChangePhoneScreenState();
}

class _ChangePhoneScreenState extends State<ChangePhoneScreen> {
  final _phone = TextEditingController();
  bool _verifying = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final number = _phone.text.trim();
    final account = AccountStore.instance;
    String? error;
    if (!isNepaliMobile(number)) {
      error = 'Enter a valid 10-digit mobile number.';
    } else if (number == account.phone) {
      error = 'That is already your number.';
    } else if (await account.findAccount(number)) {
      error = 'That number belongs to another account.';
    }
    if (!mounted) return;
    setState(() {
      _error = error;
      _verifying = error == null;
    });
  }

  Future<void> _verified() async {
    await AccountStore.instance.changePhone(_phone.text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr('Phone number updated.'))));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final hasPhone = AccountStore.instance.phone != null;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr(hasPhone ? 'Change phone number' : 'Add phone number'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: _verifying
              ? SingleChildScrollView(
                  child: OtpStep(
                    phone: _phone.text.trim(),
                    provider: widget.provider,
                    onVerified: _verified,
                    onChangeNumber: () => setState(() => _verifying = false),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        context.tr(hasPhone
                            ? 'Your old number will stop working for login.'
                            : 'You will be able to log in with this number too.'),
                        style: const TextStyle(color: kMuted, height: 1.4)),
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('new-phone'),
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: InputDecoration(
                        hintText: context.tr('New mobile number'),
                        filled: true,
                        fillColor: kCard,
                        errorText: _error == null ? null : context.tr(_error!),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        key: const Key('send-code'),
                        onPressed: _next,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kAccent,
                          foregroundColor: kOnAccent,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28)),
                        ),
                        child: Text(context.tr('Send code'),
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
