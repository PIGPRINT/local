import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/l10n/language_toggle.dart';
import 'package:sajilyatra/model/profile_model.dart';
import 'package:sajilyatra/repository/profile_store.dart';
import 'package:sajilyatra/view/staff/staff_role_screen.dart';

/// Choose a profile type and upload an ID photo (US 1.3).
class IdVerificationScreen extends StatelessWidget {
  /// True right after sign-up: once the ID is sent, the page closes and the
  /// user lands on Home (which sits underneath).
  final bool fromSignUp;
  const IdVerificationScreen({super.key, this.fromSignUp = false});

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final store = ProfileStore.instance;
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr('Could not open the photo picker.');
    try {
      final file = await ImagePicker()
          .pickImage(source: source, maxWidth: 1600, imageQuality: 80);
      if (file != null) {
        await store.submitId(file.path);
        if (fromSignUp && context.mounted) {
          messenger.showSnackBar(SnackBar(
              content: Text(context.tr('ID sent. We will let you know once it is verified.'))));
          Navigator.pop(context);
        }
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: Text(context.tr('My profile'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: const [LanguageToggle()],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: ProfileStore.instance,
          builder: (context, _) {
            final store = ProfileStore.instance;
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (store.isStaff) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                            '${context.tr('Role')}: ${context.tr(store.staffRole ?? 'Conductor / Driver')}',
                            style: const TextStyle(
                                color: kText,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    const StaffRoleScreen(fromProfile: true))),
                        child: Text(context.tr('Switch role')),
                      ),
                    ],
                  ),
                ] else if (store.needsId) ...[
                  // Student, senior or disability: the type was chosen at sign-up,
                  // so only the ID is left to do here.
                  Text(
                      '${context.tr('Profile type')}: ${context.tr(store.role)}',
                      key: const Key('profile-type-label'),
                      style: const TextStyle(
                          color: kText,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                ] else ...[
                Text(context.tr('Profile type'),
                      style: const TextStyle(
                          color: kText,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final r in profileRoles)
                        ChoiceChip(
                          label: Text(context.tr(r)),
                          selected: store.role == r,
                          onSelected: (_) => store.setRole(r),
                          selectedColor: kAccent,
                          backgroundColor: kCard,
                          labelStyle: const TextStyle(color: kText),
                          side: const BorderSide(color: kBorder),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                if (!store.needsId)
                  Text(
                      context.tr(
                          'Commuters do not need an ID. Everything is unlocked.'),
                      style: const TextStyle(color: kMuted))
                else ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(context.tr('ID photo'),
                            style: const TextStyle(
                                color: kText,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                      ),
                      _StatusChip(store.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(_message(context, store.status),
                      style: const TextStyle(color: kMuted)),
                  const SizedBox(height: 12),
                  Container(
                    height: 200,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: kCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: kBorder, width: 1.5),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: store.idPhotoPath == null
                        ? const Icon(Icons.badge_outlined,
                            size: 48, color: kMuted)
                        : Image.file(File(store.idPhotoPath!),
                            fit: BoxFit.cover,
                            width: double.infinity,
                            errorBuilder: (_, _, _) => const Icon(
                                Icons.broken_image_outlined,
                                size: 48,
                                color: kMuted)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pick(context, ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(context.tr('Take photo')),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: kText,
                              side: const BorderSide(color: kBorder, width: 1.5),
                              minimumSize: const Size.fromHeight(48)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pick(context, ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: Text(context.tr('Choose photo')),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: kText,
                              side: const BorderSide(color: kBorder, width: 1.5),
                              minimumSize: const Size.fromHeight(48)),
                        ),
                      ),
                    ],
                  ),
                  // No admin exists yet (story 8.4), so debug builds can play the reviewer.
                  if (kDebugMode &&
                      store.status == VerificationStatus.pending) ...[
                    const SizedBox(height: 24),
                    const Text('Demo only (debug build): act as the reviewer',
                        style: TextStyle(color: kMuted, fontSize: 12)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => store.review(approved: true),
                            child: const Text('Approve'),
                          ),
                        ),
                        Expanded(
                          child: TextButton(
                            onPressed: () => store.review(approved: false),
                            child: const Text('Reject'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  String _message(BuildContext context, VerificationStatus s) => switch (s) {
        VerificationStatus.notSubmitted => context.tr(
            'Upload a clear photo of your ID to unlock features for this profile.'),
        VerificationStatus.pending => context.tr(
            'Your ID is being reviewed. Features for this profile unlock once it is verified.'),
        VerificationStatus.verified =>
          context.tr('Your ID is verified. All features for this profile are unlocked.'),
        VerificationStatus.rejected =>
          context.tr('Your ID was rejected. Upload a clearer photo.'),
      };
}

class _StatusChip extends StatelessWidget {
  final VerificationStatus status;
  const _StatusChip(this.status);

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (status) {
      VerificationStatus.notSubmitted => (kCard, kMuted, Icons.upload_file),
      VerificationStatus.pending => (kAccent, kText, Icons.hourglass_top),
      VerificationStatus.verified => (kViolet, Colors.white, Icons.verified),
      VerificationStatus.rejected =>
        (Colors.red.shade700, Colors.white, Icons.error_outline),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(context.tr(status.label),
              style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
