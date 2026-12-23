import 'package:flutter/material.dart';
import 'package:sajil_yatra_loader/sajil_yatra_loader.dart';
import 'package:sajilyatra/constants/app_colors.dart';

/// The स. logo with "sajilyatra" beside it, for the top-left of Home.
class SajilBrand extends StatelessWidget {
  final double size;
  const SajilBrand({super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SajilYatraLogo(size: size),
        const SizedBox(width: 8),
        Text('sajilyatra',
            style: TextStyle(
                color: kText,
                fontSize: size * 0.72,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
                height: 1.1)),
      ],
    );
  }
}
