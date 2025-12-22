import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyD3Q855rXEBsoe57Wa9iCpyeKp73TZ9J1",
      authDomain: "kualitas-udara-9ad6e.firebaseapp.com",
      databaseURL:"https://kualitas-udara-9ad6e-default-rtdb.asia-southeast1.firebasedatabase.app/",
      projectId: "kualitas-udara-9ad6e",
      storageBucket: "kualitas-udara-9ad6e.firebasestorage.app",
      messagingSenderId: "42454326677",
      appId: "1:42454326677:web:b5c9dd74cff9ba55cf2a9c",
      measurementId: "G-4QSX4HN6WK",
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Monitoring Kualitas Udara',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const KualitasUdaraPage(),
    );
  }
}

class KualitasUdaraPage extends StatefulWidget {
  const KualitasUdaraPage({super.key});

  @override
  State<KualitasUdaraPage> createState() => _KualitasUdaraPageState();
}

class _KualitasUdaraPageState extends State<KualitasUdaraPage> {
  final DatabaseReference _dbRef =
      FirebaseDatabase.instance.ref('sensor/latest');

  double? temperature, humidity, mq135;
  DateTime? lastUpdated;
  bool isConnected = false;

  @override
  void initState() {
    super.initState();
    _listenData();
  }

  void _listenData() {
  _dbRef.onValue.listen((event) {
    final value = event.snapshot.value;

    if (value is Map) {
      setState(() {
        temperature = double.tryParse(value['temperature'].toString());
        humidity = double.tryParse(value['humidity'].toString());
        mq135 = double.tryParse(value['mq135'].toString());
        lastUpdated = DateFormat("yyyy-MM-dd_HH-mm-ss")
            .parse(value['timestamp']);
        isConnected = true;
      });
    }
  }, onError: (error) {
    setState(() => isConnected = false);
  });
}




  Color _getAirQualityColor(double? mq135Value) {
    if (mq135Value == null) return Colors.grey;
    if (mq135Value < 100) return Colors.green;
    if (mq135Value < 200) return Colors.yellow;
    if (mq135Value < 300) return Colors.orange;
    return Colors.red;
  }

  String _getAirQualityText(double? mq135Value) {
    if (mq135Value == null) return 'Unknown';
    if (mq135Value < 100) return 'Baik';
    if (mq135Value < 200) return 'Sedang';
    if (mq135Value < 300) return 'Tidak Sehat';
    return 'Berbahaya';
  }

  List<Color> _getAirQualityGradient(double? mq135Value) {
    if (mq135Value == null) return [Colors.grey, Colors.grey.shade600];
    
    if (mq135Value < 100) {
      // Baik - Green gradient (Fresh air)
      return const [
        Color(0xFF00FF7F), // Spring Green
        Color(0xFF32CD32), // Lime Green
        Color(0xFF228B22), // Forest Green
      ];
    } else if (mq135Value < 200) {
      // Sedang - Yellow gradient (Moderate)
      return const [
        Color(0xFFFFD700), // Gold
        Color(0xFFFFA500), // Orange
        Color(0xFFFF8C00), // Dark Orange
      ];
    } else if (mq135Value < 300) {
      // Tidak Sehat - Orange gradient (Unhealthy)
      return const [
        Color(0xFFFF6347), // Tomato
        Color(0xFFFF4500), // Orange Red
        Color(0xFFDC143C), // Crimson
      ];
    } else {
      // Berbahaya - Red gradient (Dangerous)
      return const [
        Color(0xFFFF1493), // Deep Pink
        Color(0xFFDC143C), // Crimson
        Color(0xFF8B0000), // Dark Red
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Monitoring Kualitas Udara',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.black.withOpacity(0.1),
        surfaceTintColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF00CED1), // Dark Turquoise
                const Color(0xFF20B2AA), // Light Sea Green
                const Color(0xFF008B8B), // Dark Cyan
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 20),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isConnected 
                  ? Colors.green.shade50 
                  : Colors.red.shade50,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isConnected 
                    ? Colors.green.shade200 
                    : Colors.red.shade200,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isConnected ? Colors.green : Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  isConnected ? 'Online' : 'Offline',
                  style: TextStyle(
                    color: isConnected 
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: temperature == null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        CircularProgressIndicator(
                          color: Colors.teal.shade600,
                          strokeWidth: 3,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Menghubungkan ke sensor...',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                children: [
                  // Header Section - Centered with max width
                  Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 600),
                      width: double.infinity,
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF00CED1), // Dark Turquoise
                            const Color(0xFF20B2AA), // Light Sea Green
                            const Color(0xFF008B8B), // Dark Cyan
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00CED1).withOpacity(0.4),
                            blurRadius: 25,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.25),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Icon(
                                  Icons.air,
                                  color: Colors.white,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(width: 18),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Status Kualitas Udara',
                                      style: TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white.withOpacity(0.95),
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _getAirQualityText(mq135),
                                      style: const TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: _getAirQualityColor(mq135).withOpacity(0.25),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: _getAirQualityColor(mq135).withOpacity(0.4),
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  '${mq135!.toStringAsFixed(0)} ppm',
                                  style: TextStyle(
                                    color: _getAirQualityColor(mq135),
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // Sensor Data Section - Centered with max width
                  Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              'Data Sensor',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E293B),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          
                          // Temperature Card - Fire/Heat Gradient
                          _ModernSensorCard(
                            icon: Icons.thermostat_rounded,
                            label: 'Suhu',
                            value: temperature!.toStringAsFixed(1),
                            unit: '°C',
                            color: const Color(0xFFFF4500),
                            gradient: const [
                              Color(0xFFFF6B00), // Bright Orange
                              Color(0xFFFF8C00), // Dark Orange
                              Color(0xFFFF4500), // Red Orange
                            ],
                          ),
                          
                          const SizedBox(height: 18),
                          
                          // Humidity Card - Water/Ocean Gradient
                          _ModernSensorCard(
                            icon: Icons.water_drop_rounded,
                            label: 'Kelembapan',
                            value: humidity!.toStringAsFixed(1),
                            unit: '%',
                            color: const Color(0xFF0066CC),
                            gradient: const [
                              Color(0xFF00BFFF), // Deep Sky Blue
                              Color(0xFF1E90FF), // Dodger Blue
                              Color(0xFF0066CC), // Deep Blue
                            ],
                          ),
                          
                          const SizedBox(height: 18),
                          
                          // Air Quality Card - Dynamic Air Quality Gradient
                          _ModernSensorCard(
                            icon: Icons.air,
                            label: 'Kualitas Udara',
                            value: mq135!.toStringAsFixed(0),
                            unit: 'ppm',
                            color: _getAirQualityColor(mq135),
                            gradient: _getAirQualityGradient(mq135),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 36),
                  
                  // Last Updated Info - Centered with max width
                  if (lastUpdated != null)
                    Center(
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 600),
                        width: double.infinity,
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF667EEA), // Indigo
                              const Color(0xFF764BA2), // Purple
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF667EEA).withOpacity(0.4),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.25),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.update,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Terakhir diperbarui: ${DateFormat('dd/MM/yyyy HH:mm:ss').format(lastUpdated!.toLocal())}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _ModernSensorCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Color color;
  final List<Color> gradient;

  const _ModernSensorCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.15),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(
          color: color.withOpacity(0.12),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1E293B),
                        height: 0.9,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      unit,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: color,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: color.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: color.withOpacity(0.5),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Live',
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
