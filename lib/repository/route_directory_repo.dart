import 'package:sajilyatra/model/route_directory_model.dart';
import 'package:sajilyatra/repository/route_directory_repo_impl.dart';

/// Where the latest route directory comes from (US 6.2). Returns null when it
/// cannot be reached (no internet), and the copy on the phone stays in use.
abstract class RouteDirectorySource {
  Future<List<DirectoryRoute>?> fetch();

  static RouteDirectorySource current() => BundledRouteSource();
}
