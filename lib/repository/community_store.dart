import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/community_entry.dart';
import 'package:sajilyatra/repository/account_store.dart';
import 'package:sajilyatra/repository/community_repo.dart';
import 'package:sajilyatra/repository/panic_service.dart';

/// One kind of community entry: everybody's from the server, and the user's
/// own, which are also kept on the phone so they work without internet.
class CommunityStore extends ChangeNotifier {
  CommunityStore(this.collection,
      {this.customRepo, this.clock, this.limit = 500});
  final String collection;

  /// shortcut: only the newest [limit] are read, so averages cover those. Add
  /// totals kept by a server once there are more.
  final int limit;
  final CommunityRepo? customRepo; // tests pass their own
  final DateTime Function()? clock;

  // Looked up late: Firebase starts after this object is created.
  CommunityRepo get repo => customRepo ?? CommunityRepo.current();
  DateTime now() => (clock ?? DateTime.now)();

  // Per account: what one person shared is not the next one's.
  String get _key => 'community:$collection:${AccountStore.instance.scope}';
  static const _maxMine = 200;

  final _mine = <String, CommunityEntry>{};
  var _server = <String, CommunityEntry>{};
  StreamSubscription<Object>? _sub;
  bool _resent = false;

  /// Everybody's entries, newest first.
  List<CommunityEntry> get entries => {..._server, ..._mine}.values.toList()
    ..sort((a, b) => b.at.compareTo(a.at));

  /// The user's own entry called [id], if there is one.
  bool isMine(CommunityEntry e) => _mine.containsKey(e.id);
  Iterable<CommunityEntry> get mine => _mine.values;

  /// One entry, from the phone or the server; null when it is not there or
  /// cannot be reached.
  Future<CommunityEntry?> find(String id) async {
    final here = _mine[id] ?? _server[id];
    if (here != null) return here;
    try {
      return await repo.get(collection, id);
    } catch (e) {
      debugPrint('Could not read $id from $collection: $e');
      return null;
    }
  }

  /// Reads the phone's copy for whoever is logged in.
  Future<void> load() async {
    final key = _key;
    _mine.clear();
    try {
      final raw = (await SharedPreferences.getInstance()).getString(key);
      if (key != _key) return; // someone else logged in meanwhile
      if (raw != null) {
        for (final m in jsonDecode(raw) as List) {
          final e = CommunityEntry.fromJson(m as Map<String, dynamic>);
          _mine[e.id] = e;
        }
      }
    } catch (e) {
      debugPrint('Could not read $collection from the phone: $e');
    }
    _resent = false; // send this account's unsent ones too
    notifyListeners();
  }

  /// Starts following the server; safe to call every time a screen opens.
  void connect() {
    _sub ??= repo.watch(collection, limit).listen((s) {
      _server = {for (final e in s.entries) e.id: e};
      if (s.fromServer && !_resent) {
        _resent = true;
        _resend();
      }
      notifyListeners();
    }, onError: (Object e) {
      debugPrint('Could not read $collection: $e');
      _sub = null; // the next screen tries again
    });
  }

  /// Sends what the server never got, e.g. because it refused it back then.
  Future<void> _resend() async {
    final missing = [
      for (final e in _mine.values)
        if (!_server.containsKey(e.id)) e,
    ];
    // A full list may simply not reach back to the user's older entries.
    if (missing.isEmpty || _server.length >= limit) return;
    final me = await repo.myId();
    for (final e in missing) {
      if (e.by != me) continue; // from an earlier login
      try {
        await repo.put(collection, e);
      } catch (e) {
        debugPrint('Could not share in $collection: $e');
        return;
      }
    }
  }

  /// Shares [data]. [key] makes it one per user and thing: sharing again with
  /// the same key replaces the first.
  Future<CommunityEntry> post(Map<String, dynamic> data, {String? key}) async {
    final me = await repo.myId();
    final at = now();
    final id = '${me}_${key ?? at.microsecondsSinceEpoch}'.replaceAll('/', '_');
    final e = CommunityEntry(id, me, at, data);
    await _keep(e);
    return e;
  }

  /// Changes one of the user's own entries.
  Future<void> change(CommunityEntry e, Map<String, dynamic> data) async {
    if (!isMine(e)) return;
    await _keep(CommunityEntry(e.id, e.by, e.at, {...e.data, ...data}));
  }

  Future<void> _keep(CommunityEntry e) async {
    _mine[e.id] = e;
    if (_mine.length > _maxMine) _mine.remove(_mine.keys.first);
    notifyListeners();
    // Not awaited: without internet it only finishes once back online.
    unawaited(repo.put(collection, e).catchError((Object error) {
      debugPrint('Could not share in $collection: $error');
      rootMessengerKey.currentState?.showSnackBar(SnackBar(
          content: Text(trNow(
              'Saved on this phone, but it could not be shared with others.'))));
    }));
    try {
      await (await SharedPreferences.getInstance()).setString(
          _key, jsonEncode([for (final m in _mine.values) m.toJson()]));
    } catch (_) {} // not saving is fine: it holds for this session
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
