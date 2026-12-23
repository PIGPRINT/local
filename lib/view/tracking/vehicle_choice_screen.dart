import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/l10n/app_language.dart';
import 'package:sajilyatra/model/bus_route_model.dart';
import 'package:sajilyatra/view/tracking/live_tracking_screen.dart';
import 'package:sajilyatra/view/widgets/vehicle_banner.dart';

/// Shown after login or "Continue as guest": the rider picks the vehicle they
/// take, and the live map opens showing only that type.
class VehicleChoiceScreen extends StatelessWidget {
  const VehicleChoiceScreen({super.key});

  // Which watercolor vehicle goes with which type.
  static const _pictures = {
    VehicleType.bigBus: 'bus',
    VehicleType.microbus: 'microbus',
    VehicleType.safaTempo: 'tempo',
  };

  // Order shown: tempo, micro bus, bus.
  static const _order = [
    VehicleType.safaTempo,
    VehicleType.microbus,
    VehicleType.bigBus,
  ];

  void _open(BuildContext context, VehicleType type) {
    // push, not replace: the map's back button returns here to change vehicle.
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => LiveTrackingScreen(only: type)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('Choose your vehicle'),
                  style: const TextStyle(
                      color: kText,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5)),
              const SizedBox(height: 8),
              Text(
                  context.tr(
                      'The map will show only this type. You can change it later.'),
                  style: const TextStyle(color: kMuted, fontSize: 14, height: 1.4)),
              const SizedBox(height: 20),
              for (final t in _order)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _VehicleCard(
                      label: context.tr(t.label),
                      picture: 'assets/vehicles/${_pictures[t]}_frame_1.webp',
                      onTap: () => _open(context, t),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  final String label;
  final String picture;
  final VoidCallback onTap;
  const _VehicleCard(
      {required this.label, required this.picture, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: kBorder, width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        // The picture takes most of the card; the name sits on its left.
        child: LayoutBuilder(
          builder: (context, box) {
            final pictureWidth = box.maxWidth * 0.64;
            return Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Text(label,
                        style: const TextStyle(
                            color: kText,
                            fontSize: 20,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: SizedBox(
                      width: pictureWidth,
                      child: VehicleBanner(picture,
                          width: pictureWidth, idle: true),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
