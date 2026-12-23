import 'dart:async';

import 'package:sajilyatra/model/community_entry.dart';
import 'package:sajilyatra/repository/community_repo.dart';

/// A pretend server that several phones share.
class FakeServer {
  final docs = <String, Map<String, CommunityEntry>>{}; // per collection
  final _changed = StreamController<void>.broadcast(sync: true);
  bool refuses = false;
  Map<String, CommunityEntry> of(String collection) => docs[collection] ??= {};
}

/// One user's phone, connected to [server].
class FakePhone implements CommunityRepo {
  FakePhone(this.server, this.id);
  final FakeServer server;
  final String id;
  @override
  Future<String> myId() async => id;
  @override
  Stream<({List<CommunityEntry> entries, bool fromServer})> watch(
          String collection, int limit) =>
      Stream.multi((out) {
        void send(void _) => out.add(
            (entries: server.of(collection).values.toList(), fromServer: true));
        final sub = server._changed.stream.listen(send);
        out.onCancel = sub.cancel;
        send(null);
      });

  @override
  Future<CommunityEntry?> get(String collection, String id) async =>
      server.of(collection)[id];

  @override
  Future<void> put(String collection, CommunityEntry entry) async {
    if (server.refuses) throw Exception('permission-denied');
    server.of(collection)[entry.id] = entry;
    server._changed.add(null);
  }
}
