import 'dart:convert';
import 'dart:typed_data';

import 'package:sajilyatra/model/lost_item_model.dart';
import 'package:sajilyatra/repository/community_store.dart';

/// The lost and found board (US 7.4). The photos are kept apart from the
/// list, so opening the list does not download all of them.
class LostFoundStore extends CommunityStore {
  LostFoundStore({super.customRepo, super.clock})
      : photos = CommunityStore('lost_photos',
            customRepo: customRepo, clock: clock),
        super('lost_items', limit: 300);
  static final instance = LostFoundStore();

  /// The free Firebase plan has no file storage, so a photo is a (small) text.
  static const maxPhotoBytes = 400 * 1024;
  final CommunityStore photos;

  @override
  Future<void> load() => Future.wait([super.load(), photos.load()]);

  Future<void> add({
    required bool found,
    required String what,
    required String vehicleName,
    required DateTime date,
    String contact = '',
    Uint8List? photo,
  }) async {
    final key = '${now().microsecondsSinceEpoch}';
    if (photo != null) await photos.post({'photo': base64Encode(photo)}, key: key);
    await post({
      'found': found,
      'what': what.trim(),
      'route': vehicleName,
      'date': date.millisecondsSinceEpoch,
      'contact': contact.trim(),
      'photo': photo != null,
      'returned': false,
    }, key: key);
  }

  Future<void> markReturned(LostItem i) => change(i.entry, {'returned': true});

  Future<Uint8List?> photoOf(LostItem i) async {
    if (!i.hasPhoto) return null;
    final text = (await photos.find(i.entry.id))?.data['photo'];
    if (text is! String) return null;
    try {
      return base64Decode(text);
    } catch (_) {
      return null;
    }
  }
}
