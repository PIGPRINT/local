import 'package:flutter/material.dart';
import 'package:sajil_ride_card/sajil_ride_card.dart';

void main() => runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(scaffoldBackgroundColor: const Color(0xFFF3EEE2)),
      darkTheme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: const Color(0xFF0B2F39)),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Builder(
              builder: (context) => SajilRideCard(
                onTap: () => ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Open the ride map'))),
              ),
            ),
          ),
        ),
      ),
    ));
