import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/model/route_directory_model.dart';
import 'package:sajilyatra/repository/route_directory_repo.dart';

/// shortcut: there is no route server yet, so "the latest directory" is the one
/// that ships inside the app. When a backend exists, write a source that
/// downloads the routes and return it from [RouteDirectorySource.current].
class BundledRouteSource implements RouteDirectorySource {
  @override
  Future<List<DirectoryRoute>?> fetch() async =>
      [for (final r in BusRoute.all) DirectoryRoute.fromRoute(r)];
}
