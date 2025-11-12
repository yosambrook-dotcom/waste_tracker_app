// lib/report_waste_screen.dart
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class ReportWasteScreen extends StatefulWidget {
  const ReportWasteScreen({super.key});

  @override
  State<ReportWasteScreen> createState() => _ReportWasteScreenState();
}

class _ReportWasteScreenState extends State<ReportWasteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _wasteTypeController = TextEditingController();
  final _amountController = TextEditingController(); // Only number
  final _locationController = TextEditingController();

  String? _currentLocation = 'Detecting...';
  String _selectedUnit = 'kg'; // Default unit

  // Common units for construction/waste in Ethiopia
  final List<String> _units = [
    'kg',
    'tons',
    'bags',
    'cubic meters',
    'pieces',
    'liters',
  ];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _currentLocation = 'Location disabled');
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _currentLocation = 'Permission denied');
        return;
      }
    }

    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      try {
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
        );
        String coords =
            '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
        setState(() {
          _currentLocation = coords;
          _locationController.text = coords;
        });
      } catch (e) {
        setState(() => _currentLocation = 'Error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report Waste')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _wasteTypeController,
                decoration: const InputDecoration(
                  labelText: 'Waste Type',
                  hintText: 'e.g., Concrete, Plastic, Soil',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter waste type';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Amount + Unit Row
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        hintText: 'e.g., 5',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Enter amount';
                        }
                        if (double.tryParse(value) == null) {
                          return 'Enter a valid number';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedUnit,
                      decoration: const InputDecoration(
                        labelText: 'Unit',
                        border: OutlineInputBorder(),
                      ),
                      items: _units.map((unit) {
                        return DropdownMenuItem(value: unit, child: Text(unit));
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedUnit = value!;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Select unit';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (_currentLocation != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Text(
                    'Detected: $_currentLocation',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ),

              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Location / Address',
                  hintText: 'Auto-filled or edit manually',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter location';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    final quantity = '${_amountController.text} $_selectedUnit';
                    final report = {
                      'type': _wasteTypeController.text,
                      'quantity': quantity,
                      'location': _locationController.text,
                      'timestamp': DateTime.now().toIso8601String(),
                    };

                    final prefs = await SharedPreferences.getInstance();
                    final List<String>? existing = prefs.getStringList(
                      'reports',
                    );
                    final List<String> updated = [
                      ...?existing,
                      jsonEncode(report),
                    ];
                    await prefs.setStringList('reports', updated);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('✅ Saved: ${report['type']} ($quantity)'),
                        backgroundColor: Colors.green,
                      ),
                    );

                    _wasteTypeController.clear();
                    _amountController.clear();
                    Navigator.pop(context);
                  }
                },
                child: const Text(
                  'Submit Report',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
