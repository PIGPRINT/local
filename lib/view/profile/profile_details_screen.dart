import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/profile_model.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/view/profile/change_phone_screen.dart';

const genders = ['Male', 'Female', 'Other', 'Prefer not to say'];

/// Edit the name, full legal name, email, number and gender. Each has its own
/// section. Changing the legal name resets the ID verification.
class ProfileDetailsScreen extends StatefulWidget {
  const ProfileDetailsScreen({super.key});

  @override
  State<ProfileDetailsScreen> createState() => _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends State<ProfileDetailsScreen> {
  final _form = GlobalKey<FormState>();
  final _account = AccountStore.instance;
  late final _name = TextEditingController(text: _account.name ?? '');
  late final _legal = TextEditingController(text: _account.legalName ?? '');
  late final _email = TextEditingController(text: _account.email ?? '');
  String? _gender;

  @override
  void initState() {
    super.initState();
    _gender = genders.contains(_account.gender) ? _account.gender : null;
  }

  @override
  void dispose() {
    _name.dispose();
    _legal.dispose();
    _email.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: kCard,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kBorder, width: 1.5)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kBorder, width: 1.5)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kViolet, width: 2)),
      );

  Widget _section(String title, Widget field, {String? note}) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    color: kText, fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            field,
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(note,
                    style: const TextStyle(color: kMuted, fontSize: 12)),
              ),
          ],
        ),
      );

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final changedLegal = await _account.updateProfile(
      name: _name.text.trim(),
      legalName: _legal.text.trim(),
      email: _account.phone == null ? null : _email.text.trim(),
      gender: _gender,
    );
    var reset = false;
    if (changedLegal && ProfileStore.instance.needsId) {
      reset = ProfileStore.instance.status != VerificationStatus.notSubmitted;
      await ProfileStore.instance.clearVerification();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.tr(reset
            ? 'Saved. Your legal name changed, so upload your ID again.'
            : 'Saved.'))));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final hasPhone = _account.phone != null;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('Personal details'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _section(
                context.tr('Name'),
                TextFormField(
                  key: const Key('field-name'),
                  controller: _name,
                  decoration: _decoration(context.tr('Your name')),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? context.tr('Enter your name')
                      : null,
                ),
                note: context.tr('Used in the greeting on Home.'),
              ),
              _section(
                context.tr('Full legal name'),
                TextFormField(
                  key: const Key('field-legal'),
                  controller: _legal,
                  decoration: _decoration(context.tr('As on your ID')),
                ),
                note: context.tr('Changing it resets your ID verification.'),
              ),
              _section(
                context.tr('Email'),
                TextFormField(
                  key: const Key('field-email'),
                  controller: _email,
                  enabled: hasPhone, // for a Google account the email is the login
                  keyboardType: TextInputType.emailAddress,
                  decoration: _decoration('name@example.com'),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return null;
                    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)
                        ? null
                        : context.tr('Enter a valid email');
                  },
                ),
                note: hasPhone ? null : context.tr('This is your Google login email.'),
              ),
              _section(
                context.tr('Phone number'),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: kCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kBorder, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(_account.phone ?? context.tr('Not added'),
                            style: const TextStyle(color: kText, fontSize: 16)),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ChangePhoneScreen())),
                        child: Text(context.tr(hasPhone ? 'Change' : 'Add')),
                      ),
                    ],
                  ),
                ),
              ),
              _section(
                context.tr('Gender'),
                DropdownButtonFormField<String>(
                  key: const Key('field-gender'),
                  initialValue: _gender,
                  decoration: _decoration(context.tr('Select')),
                  items: [
                    for (final g in genders)
                      DropdownMenuItem(value: g, child: Text(context.tr(g))),
                  ],
                  onChanged: (g) => setState(() => _gender = g),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  key: const Key('save-details'),
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kAccent,
                    foregroundColor: kOnAccent,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28)),
                  ),
                  child: Text(context.tr('Save'),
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
