import 'package:flutter/material.dart';
import 'package:sajilyatra/constants/app_colors.dart';
import 'package:sajilyatra/model/fare_calculator.dart';
import 'package:sajilyatra/model/fare_trip.dart';
import 'package:url_launcher/url_launcher.dart';

class FareCalculatorScreen extends StatefulWidget {
  const FareCalculatorScreen({super.key});

  @override
  State<FareCalculatorScreen> createState() => _FareCalculatorScreenState();
}

class _FareCalculatorScreenState extends State<FareCalculatorScreen> {
  FareTrip _trip = FareTrip.samples.first;
  FareUserType _userType = FareUserType.normal;

  InputDecoration _decoration(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: kMuted),
        filled: true,
        fillColor: kCard,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kViolet, width: 2),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final fare = FareCalculator.calculate(
      distanceKm: _trip.distanceKm,
      userType: _userType,
    );

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kText,
        elevation: 0,
        title: const Text('Calculate fare'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const Text(
              'Official fare estimate',
              style: TextStyle(
                color: kText,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Choose a route and passenger type to estimate the fare.',
              style: TextStyle(color: kMuted, height: 1.4),
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<FareTrip>(
              value: _trip,
              decoration: _decoration('Route'),
              items: [
                for (final trip in FareTrip.samples)
                  DropdownMenuItem(value: trip, child: Text(trip.label)),
              ],
              onChanged: (trip) {
                if (trip != null) setState(() => _trip = trip);
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<FareUserType>(
              value: _userType,
              decoration: _decoration('Passenger type'),
              items: [
                for (final type in FareUserType.values)
                  DropdownMenuItem(value: type, child: Text(type.label)),
              ],
              onChanged: (type) {
                if (type != null) setState(() => _userType = type);
              },
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: kCardActive,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_trip.label,
                      style: const TextStyle(
                          color: kText, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text('${_trip.distanceKm} km · ${_userType.label}',
                      style: const TextStyle(color: kMuted)),
                  const SizedBox(height: 4),
                  Text(
                    'Fare band: ${FareCalculator.distanceBand(_trip.distanceKm)}',
                    style: const TextStyle(color: kMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Rs. ${fare.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: kText,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Student fares use a 45% discount. Senior Citizen 60+ fares use a 50% discount.',
              style: TextStyle(color: kMuted, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 24),
            Container(
              decoration: BoxDecoration(
                color: kCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kBorder),
              ),
              child: ExpansionTile(
                leading: const Icon(Icons.account_balance_outlined, color: kViolet),
                title: const Text('Government transport fare notice',
                    style: TextStyle(color: kText, fontWeight: FontWeight.w700)),
                subtitle: const Text('View distance rates and concessions',
                    style: TextStyle(color: kMuted, fontSize: 12)),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor:
                          WidgetStatePropertyAll(kCardActive.withValues(alpha: .7)),
                      columns: const [
                        DataColumn(label: Text('Distance')),
                        DataColumn(label: Text('Normal')),
                        DataColumn(label: Text('Student')),
                        DataColumn(label: Text('Senior 60+')),
                      ],
                      rows: const [
                        DataRow(cells: [DataCell(Text('0–5 km')), DataCell(Text('Rs. 24')), DataCell(Text('Rs. 13.20 (≈15)')), DataCell(Text('Rs. 12'))]),
                        DataRow(cells: [DataCell(Text('5–10 km')), DataCell(Text('Rs. 33')), DataCell(Text('Rs. 18.15 (≈20)')), DataCell(Text('Rs. 16.50 (≈17)'))]),
                        DataRow(cells: [DataCell(Text('10–15 km')), DataCell(Text('Rs. 39')), DataCell(Text('Rs. 21.45 (≈22)')), DataCell(Text('Rs. 19.50 (≈20)'))]),
                        DataRow(cells: [DataCell(Text('15–20 km')), DataCell(Text('Rs. 44')), DataCell(Text('Rs. 24.20 (≈25)')), DataCell(Text('Rs. 22'))]),
                        DataRow(cells: [DataCell(Text('Above 20 km')), DataCell(Text('Rs. 50')), DataCell(Text('Rs. 27.50 (≈28–30)')), DataCell(Text('Rs. 25'))]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse('https://dotm.gov.np/content/68/fares-effective-from-20830116/'),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.open_in_new, size: 17),
                      label: const Text('Open Department of Transport Management notice'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
