import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:intl/intl.dart';
import 'dart:html' as html;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monitoring Kualitas Udara',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const SensorPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class SensorPage extends StatefulWidget {
  const SensorPage({super.key});

  @override
  State<SensorPage> createState() => _SensorPageState();
}

class _SensorPageState extends State<SensorPage> {
  double suhu = 0;
  double kelembapan = 0;
  int mq135 = 0;

  // Konfigurasi endpoint
  String baseIp = '10.248.7.55';
  final TextEditingController _ipController =
      TextEditingController(text: '10.248.7.55');

  bool _isLoading = false;
  DateTime? _lastUpdated;
  String? _errorMessage;
  Timer? _autoTimer;
  bool _isConnected = false;
  
  // Data history untuk CSV export
  List<Map<String, dynamic>> _dataHistory = [];

  Future<void> ambilData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final url = Uri.parse('http://$baseIp/data');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final now = DateTime.now();
        setState(() {
          suhu = (data['temperature'] ?? 0).toDouble();
          kelembapan = (data['humidity'] ?? 0).toDouble();
          mq135 = (data['mq135'] ?? 0).toInt();
          _lastUpdated = now;
          _isConnected = true;
          
          // Simpan data ke history untuk CSV export
          _dataHistory.add({
            'timestamp': now.toIso8601String(),
            'temperature': suhu,
            'humidity': kelembapan,
            'mq135': mq135,
          });
          
          // Batasi history maksimal 1000 data untuk menghindari memory issue
          if (_dataHistory.length > 1000) {
            _dataHistory.removeAt(0);
          }
        });
      } else {
        setState(() {
          _isConnected = false;
        });
        _errorMessage = 'Gagal ambil data: ${response.statusCode}';
      }
    } catch (e) {
      setState(() {
        _isConnected = false;
      });
      _errorMessage = 'Error: $e';
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      if (_errorMessage != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_errorMessage!)),
        );
      }
    }
  }

  // Fungsi untuk export data ke CSV
  Future<void> _exportToCSV() async {
    if (_dataHistory.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak ada data untuk di-export'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    try {
      // Buat header CSV
      String csvContent = 'Timestamp,Temperature (°C),Humidity (%),MQ135 (Air Quality)\n';
      
      // Tambahkan data
      for (var data in _dataHistory) {
        final timestamp = DateFormat('dd/MM/yyyy HH:mm:ss').format(
          DateTime.parse(data['timestamp']).toLocal()
        );
        csvContent += '${timestamp},${data['temperature']},${data['humidity']},${data['mq135']}\n';
      }
      
      // Buat nama file dengan timestamp
      final fileName = 'air_quality_data_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv';
      
      // Download file langsung ke PC/laptop
      final bytes = utf8.encode(csvContent);
      final blob = html.Blob([bytes], 'text/csv');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.document.createElement('a') as html.AnchorElement
        ..href = url
        ..style.display = 'none'
        ..download = fileName;
      html.document.body?.children.add(anchor);
      anchor.click();
      html.document.body?.children.remove(anchor);
      html.Url.revokeObjectUrl(url);
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('File CSV berhasil disimpan: $fileName'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error export CSV: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Fungsi untuk clear data history
  void _clearDataHistory() {
    setState(() {
      _dataHistory.clear();
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data history berhasil dihapus'),
          backgroundColor: Colors.blue,
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    ambilData();
    // Auto-refresh data setiap 5 detik
    _autoTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (mounted && !_isLoading) {
        ambilData();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitoring Kualitas Udara'),
        centerTitle: true,
        backgroundColor: Colors.teal.shade600,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isConnected ? Icons.wifi : Icons.wifi_off,
                  color: _isConnected ? Colors.green.shade300 : Colors.red.shade300,
                  size: 20,
                ),
                const SizedBox(width: 4),
                Text(
                  _isConnected ? 'Terhubung' : 'Terputus',
                  style: TextStyle(
                    color: _isConnected ? Colors.green.shade300 : Colors.red.shade300,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.teal.shade50, Colors.blue.shade50],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    elevation: 6,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          colors: [Colors.white, Colors.grey.shade50],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.router, color: Colors.teal.shade600, size: 24),
                                const SizedBox(width: 8),
                                const Text(
                                  'Konfigurasi ESP8266',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _ipController,
                                    decoration: InputDecoration(
                                      prefixText: 'http://',
                                      suffixText: '/data',
                                      labelText: 'IP Address atau Host',
                                      hintText: '192.168.x.x',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(color: Colors.teal.shade600, width: 2),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    gradient: LinearGradient(
                                      colors: _isLoading 
                                          ? [Colors.grey.shade400, Colors.grey.shade500]
                                          : [Colors.teal.shade600, Colors.teal.shade700],
                                    ),
                                  ),
                                  child: IconButton(
                                    onPressed: _isLoading
                                        ? null
                                        : () {
                                            setState(() {
                                              baseIp = _ipController.text.trim();
                                            });
                                            ambilData();
                                          },
                                    icon: _isLoading
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.update_rounded, color: Colors.white),
                                    tooltip: 'Update & Ambil Data',
                                  ),
                                ),
                              ],
                            ),
                            if (_lastUpdated != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.green.shade200),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.update, color: Colors.green.shade600, size: 16),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Terakhir diperbarui: ${DateFormat('dd/MM/yyyy HH:mm:ss').format(_lastUpdated!.toLocal())}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.green.shade700,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Header untuk data sensor
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.teal.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.sensors, color: Colors.teal.shade600, size: 24),
                        const SizedBox(width: 12),
                        const Text(
                          'Data Sensor Real-time',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _isConnected ? Colors.green.shade100 : Colors.red.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _isConnected ? Colors.green : Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _isConnected ? 'LIVE' : 'OFFLINE',
                                style: TextStyle(
                                  color: _isConnected ? Colors.green.shade700 : Colors.red.shade700,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _MetricCard(icon: Icons.thermostat_rounded, label: 'Suhu', value: '${suhu.toStringAsFixed(1)} °C', color: Colors.orange, isConnected: _isConnected)),
                      const SizedBox(width: 12),
                      Expanded(child: _MetricCard(icon: Icons.water_drop_rounded, label: 'Kelembapan', value: '${kelembapan.toStringAsFixed(1)} %', color: Colors.blue, isConnected: _isConnected)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _MetricCard(icon: Icons.air, label: 'Kualitas Udara (MQ135)', value: '$mq135', color: Colors.teal, isConnected: _isConnected),
                  const SizedBox(height: 24),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        colors: _dataHistory.isEmpty
                            ? [Colors.grey.shade400, Colors.grey.shade500]
                            : [Colors.green.shade600, Colors.green.shade700],
                      ),
                    ),
                    child: FilledButton.icon(
                      onPressed: _dataHistory.isEmpty ? null : _exportToCSV,
                      icon: const Icon(Icons.download_rounded),
                      label: Text('Export CSV (${_dataHistory.length})'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Data history info and clear button
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.autorenew, color: Colors.blue.shade600, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Auto refresh setiap 2 detik • Data tersimpan: ${_dataHistory.length}',
                            style: TextStyle(
                              color: Colors.blue.shade700,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (_dataHistory.isNotEmpty)
                          TextButton.icon(
                            onPressed: _clearDataHistory,
                            icon: Icon(Icons.clear_all, color: Colors.red.shade600, size: 16),
                            label: Text(
                              'Clear',
                              style: TextStyle(
                                color: Colors.red.shade600,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _ipController.dispose();
    super.dispose();
  }
}


class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isConnected;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.isConnected,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: isConnected ? 6 : 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: isConnected 
                ? [Colors.white, color.withOpacity(0.05)]
                : [Colors.grey.shade100, Colors.grey.shade200],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: isConnected ? color.withOpacity(0.3) : Colors.grey.shade300,
            width: 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: isConnected 
                        ? [color.withOpacity(0.2), color.withOpacity(0.1)]
                        : [Colors.grey.shade300, Colors.grey.shade400],
                  ),
                ),
                child: CircleAvatar(
                  backgroundColor: Colors.transparent,
                  foregroundColor: isConnected ? color : Colors.grey.shade600,
                  radius: 28,
                  child: Icon(icon, size: 30),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label, 
                      style: TextStyle(
                        fontSize: 14, 
                        color: isConnected ? Colors.black54 : Colors.grey.shade500,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      value, 
                      style: TextStyle(
                        fontSize: 24, 
                        fontWeight: FontWeight.w800,
                        color: isConnected ? Colors.black87 : Colors.grey.shade600,
                      ),
                    ),
                    if (!isConnected) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'OFFLINE',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
