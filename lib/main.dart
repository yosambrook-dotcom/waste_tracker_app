// lib/main.dart
import 'package:flutter/material.dart';
// Add this import for shared_preferences
import 'package:shared_preferences/shared_preferences.dart';
// Add this import for dart:convert (used for jsonDecode)
import 'dart:convert';
// Add this import for your ReportWasteScreen widget
import 'report_waste_screen.dart'; // Make sure this path is correct

// The main() function is the entry point of your Flutter application.
void main() {
  runApp(const MyApp()); // This calls the root widget of your app.
}

// MyApp is the root widget of your application.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title:
          'Waste Tracker', // The title of your app (shown in the app switcher, etc.)
      theme: ThemeData(
        primarySwatch: Colors.green, // Sets the default color theme to green.
      ),
      home: const WasteHomePage(), // This specifies the first screen to show.
    );
  }
}

// The WasteHomePage widget definition starts here.
class WasteHomePage extends StatefulWidget {
  const WasteHomePage({super.key});

  @override
  State<WasteHomePage> createState() => _WasteHomePageState();
}

class _WasteHomePageState extends State<WasteHomePage> {
  List<Map<String, dynamic>> reports = [];
  Map<String, double> summary = {}; // For totals by type

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? raw = prefs.getStringList('reports');
    if (raw != null) {
      final List<Map<String, dynamic>> parsed = raw
          .map((r) => jsonDecode(r) as Map<String, dynamic>)
          .toList();
      setState(() {
        reports = parsed;
        summary = _calculateSummary(parsed);
      });
    } else {
      setState(() {
        reports = [];
        summary = {};
      });
    }
  }

  // Function to calculate totals by waste type
  Map<String, double> _calculateSummary(List<Map<String, dynamic>> reports) {
    Map<String, double> summary = {};
    for (var report in reports) {
      String type = report['type'];
      String quantityStr = report['quantity']; // e.g., "5 kg"

      // Extract number and unit (simplified - assumes format "number unit")
      List<String> parts = quantityStr.split(' ');
      if (parts.length >= 2) {
        double amount = double.tryParse(parts[0]) ?? 0.0;
        // We only sum by type, ignoring unit differences for now
        summary[type] = (summary[type] ?? 0.0) + amount;
      }
    }
    return summary;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Waste Tracker')),
      body: reports.isEmpty
          ? const Center(child: Text('No reports yet.\nTap + to add one!'))
          : Column(
              children: [
                // Summary Section
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.green.shade50,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Summary',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...summary.entries.map((entry) {
                        return Text(
                          '${entry.key}: ${entry.value} kg total',
                          style: const TextStyle(fontSize: 16),
                        );
                      }).toList(),
                      if (summary.isEmpty)
                        const Text('No data to summarize yet.'),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // All Reports List
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: reports.length,
                    itemBuilder: (context, index) {
                      final r = reports[index];
                      String date = r['timestamp'].split('T')[0];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          title: Text(r['type']),
                          subtitle: Text(
                            '${r['quantity']} • ${r['location']} • $date',
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ReportWasteScreen()),
          ).then((_) => _loadReports());
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
