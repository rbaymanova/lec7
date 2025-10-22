import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: CurrencyExchangeScreen(),
  ));
}

class CurrencyExchangeScreen extends StatefulWidget {
  const CurrencyExchangeScreen({super.key});

  @override
  State<CurrencyExchangeScreen> createState() => _CurrencyExchangeScreenState();
}

class _CurrencyExchangeScreenState extends State<CurrencyExchangeScreen> {
  final _dateController = TextEditingController();
  final _currencyController = TextEditingController();
  List<dynamic> _rates = [];
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> fetchRates() async {
    final date = _dateController.text.trim();
    final currency = _currencyController.text.trim().toUpperCase();

    if (date.isEmpty || currency.isEmpty) {
      setState(() {
        _errorMessage = 'Please fill in both date and currency fields';
      });
      return;
    }

    // Validate date format
    try {
      DateTime.parse(date);
    } catch (e) {
      setState(() {
        _errorMessage = 'Invalid date format. Use YYYY-MM-DD';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _rates = [];
    });

    try {
      String url;

      // Build the API endpoint based on currency input
      if (currency.toLowerCase() == 'all') {
        url = 'https://cbu.uz/ru/arkhiv-kursov-valyut/json/all/$date/';
      } else {
        url = 'https://cbu.uz/ru/arkhiv-kursov-valyut/json/$currency/$date/';
      }

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);

        // Handle both single currency and multiple currencies responses
        if (data is List) {
          setState(() {
            _rates = data;
            _isLoading = false;
          });
        } else if (data is Map) {
          setState(() {
            _rates = [data];
            _isLoading = false;
          });
        } else {
          throw Exception('Unexpected response format');
        }

        print('Fetched ${_rates.length} rate(s)');
      } else if (response.statusCode == 404) {
        throw Exception('No data found for the specified date and currency');
      } else {
        throw Exception('Failed to load rates. Status: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2010),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  @override
  void dispose() {
    _dateController.dispose();
    _currencyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CBU Exchange Rates'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Date Input Field
            TextField(
              controller: _dateController,
              readOnly: true,
              decoration: InputDecoration(
                labelText: 'Date (YYYY-MM-DD)',
                hintText: 'Select a date',
                border: OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: _selectDate,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Currency Code Input Field
            TextField(
              controller: _currencyController,
              decoration: InputDecoration(
                labelText: 'Currency Code',
                hintText: 'Enter currency code (e.g., USD, RUB, all)',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: 20),

            // Fetch Rates Button
            ElevatedButton(
              onPressed: _isLoading ? null : fetchRates,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Fetch Rates'),
            ),
            const SizedBox(height: 24),

            // Error Message
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade100,
                  border: Border.all(color: Colors.red),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error, color: Colors.red),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),

            // Exchange Rates List
            if (_rates.isNotEmpty)
              Expanded(
                child: ListView.builder(
                  itemCount: _rates.length,
                  itemBuilder: (context, index) {
                    final rate = _rates[index];
                    final code = rate['code'] ?? 'N/A';
                    final name = rate['nativeLanguageName'] ?? rate['name'] ?? 'Unknown';
                    final value = rate['value'] ?? 'N/A';

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      child: ListTile(
                        title: Text(
                          '$code - $name',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '1 $code = $value UZS',
                          style: const TextStyle(fontSize: 14),
                        ),
                        trailing: const Icon(Icons.attach_money),
                      ),
                    );
                  },
                ),
              ),
            if (_rates.isEmpty && !_isLoading && _errorMessage == null)
              const Expanded(
                child: Center(
                  child: Text(
                    'Enter date and currency to fetch rates',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}