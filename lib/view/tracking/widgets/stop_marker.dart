import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/model/stop_safety_model.dart';

/// A stop on the map. After 7 PM the safe ones stand out with a shield and
/// the others fade back, so a late-evening rider can pick where to wait.
class StopMarker extends StatelessWidget {
  final StopTags tags;
  final bool evening;
  const StopMarker({super.key, required this.tags, required this.evening});

  @override
  Widget build(BuildContext context) {
    if (evening && tags.isSafe) {
      return Container(
        decoration: BoxDecoration(
          color: kText,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
        ),
        child: const Icon(Icons.shield, size: 18, color: kAccent),
      );
    }
    return Center(
      child: Container(
        width: evening ? 12 : 16,
        height: evening ? 12 : 16,
        decoration: BoxDecoration(
          color: evening ? kBorder : kBg,
          shape: BoxShape.circle,
          border: Border.all(color: evening ? kMuted : kText, width: 2),
        ),
      ),
    );
  }
}
