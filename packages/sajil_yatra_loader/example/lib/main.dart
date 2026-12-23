import 'package:flutter/material.dart';
import 'package:sajil_yatra_loader/sajil_yatra_loader.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SajilYatraSplash(
        // Pretend the app needs 4 seconds to start (replace with real work).
        load: () => Future<void>.delayed(const Duration(seconds: 4)),
        child: const HomePage(),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFF3EEE2),
      body: Center(child: Text('App is ready')),
    );
  }
}
