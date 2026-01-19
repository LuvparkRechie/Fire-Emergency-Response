import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:hnhs_emergency_response/api/api_key.dart';
import 'package:hnhs_emergency_response/pages/dashboard.dart';
import 'package:latlong2/latlong.dart';

class BfpMapPage extends StatefulWidget {
  final int userId;

  const BfpMapPage({super.key, required this.userId});

  @override
  State<BfpMapPage> createState() => _BfpMapPageState();
}

class _BfpMapPageState extends State<BfpMapPage> {
  late MapController _mapController;
  List<Map<String, dynamic>> _bfpData = [];
  bool _isLoading = true;
  Timer? _dataTimer;
  final Color _primaryColor = const Color(0xFFD32F2F);
  final Color _accentColor = const Color(0xFFFF6F00);
  final Color _fireColor = const Color(0xFFFF5252);
  final Color _stationColor = const Color(0xFF2196F3);

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _startDataFetching();
  }

  /// FETCH BFP DATA EVERY 1 SECOND
  void _startDataFetching() {
    _fetchBfpData();
    _dataTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _fetchBfpData();
    });
  }

  /// FETCH BFP DATA FROM API
  Future<void> _fetchBfpData() async {
    try {
      final reportRes = await ApiPhp(
        tableName: "bfp_latlng",
        whereClause: {"user_id": widget.userId},
      ).select();

      print('BFP Data Response: $reportRes');
      List<dynamic> dataList = reportRes["data"];

      if (mounted) {
        setState(() {
          _bfpData = List<Map<String, dynamic>>.from(dataList);
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching BFP data: $e');
    }
  }

  /// CONVERT STRING TO DOUBLE SAFELY
  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  @override
  void dispose() {
    _dataTimer?.cancel();
    super.dispose();
  }

  Widget _buildLoadingScreen() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _primaryColor.withOpacity(0.9),
            _primaryColor.withOpacity(0.7),
            Colors.white,
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated Fire Icon
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _primaryColor.withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    Icon(
                      Icons.local_fire_department,
                      size: 60,
                      color: _primaryColor,
                    ),
                    const SizedBox(height: 20),
                    CircularProgressIndicator(
                      strokeWidth: 4,
                      valueColor: AlwaysStoppedAnimation<Color>(_primaryColor),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 30),
            Text(
              'Loading Emergency Map',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Tracking active fire responses...',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoDataScreen() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _primaryColor.withOpacity(0.9),
            _primaryColor.withOpacity(0.7),
            Colors.white,
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _primaryColor.withOpacity(0.3),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, size: 70, color: Colors.green),
                const SizedBox(height: 10),
                Text(
                  'ALL SAFE',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.green,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          Center(
            child: Text(
              'NO ACTIVE FIRE INCIDENTS',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 1.5,
                shadows: [
                  Shadow(color: Colors.black.withOpacity(0.2), blurRadius: 10),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'There are currently no fire incidents in your area.\nAll BFP stations are on standby.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.9),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Find center point for map
    LatLng? mapCenter;
    if (_bfpData.isNotEmpty) {
      final first = _bfpData.first;
      final incidentLat = _parseDouble(first['incident_lat']);
      final incidentLng = _parseDouble(first['incident_lng']);
      if (incidentLat != 0 && incidentLng != 0) {
        mapCenter = LatLng(incidentLat, incidentLng);
      }
    }

    return Scaffold(
      backgroundColor: _primaryColor.withOpacity(0.05),
      appBar: AppBar(
        backgroundColor: _primaryColor,
        elevation: 4,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.local_fire_department,
                color: _primaryColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Text(
                'RESPONSE TRACKER',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
        centerTitle: false,
      ),
      body: _isLoading && _bfpData.isEmpty
          ? _buildLoadingScreen()
          : _bfpData.isEmpty
          ? _buildNoDataScreen()
          : Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: mapCenter ?? const LatLng(10.7043, 122.9635),
                    initialZoom: 14,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                  children: [
                    // Base Map Layer
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.hnhs.emergency',
                    ),

                    // Enhanced BFP STATION LOCATIONS
                    MarkerLayer(
                      markers: _bfpData.map((bfp) {
                        final lat = _parseDouble(bfp['latitude']);
                        final lng = _parseDouble(bfp['longitude']);

                        if (lat == 0 || lng == 0) {
                          return Marker(
                            point: LatLng(0, 0),
                            width: 0,
                            height: 0,
                            child: const SizedBox(),
                          );
                        }

                        return Marker(
                          point: LatLng(lat, lng),
                          width: 100,
                          height: 120,
                          child: Column(
                            children: [
                              Wrap(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _stationColor,
                                      borderRadius: BorderRadius.circular(15),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _stationColor.withOpacity(0.3),
                                          blurRadius: 6,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      bfp['station_code']
                                              ?.toString()
                                              .split('-')
                                              .last ??
                                          'BFP',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // Station badge
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.white,
                                      _stationColor.withOpacity(0.1),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: _stationColor.withOpacity(0.4),
                                      blurRadius: 12,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                  border: Border.all(
                                    color: _stationColor,
                                    width: 4,
                                  ),
                                ),
                                child: Icon(
                                  Icons.fire_truck,
                                  color: _stationColor,
                                  size: 15,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),

                    // Enhanced INCIDENT LOCATIONS
                    MarkerLayer(
                      markers: _bfpData.map((bfp) {
                        final lat = _parseDouble(bfp['incident_lat']);
                        final lng = _parseDouble(bfp['incident_lng']);

                        if (lat == 0 || lng == 0) {
                          return Marker(
                            point: LatLng(0, 0),
                            width: 0,
                            height: 0,
                            child: const SizedBox(),
                          );
                        }

                        return Marker(
                          point: LatLng(lat, lng),
                          width: 120,
                          height: 120,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Pulsing animation effect
                              ...List.generate(3, (index) {
                                return AnimatedContainer(
                                  duration: Duration(
                                    milliseconds: 2000 + index * 500,
                                  ),
                                  width: 40.0 + index * 15.0,
                                  height: 40.0 + index * 15.0,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _fireColor.withOpacity(
                                        0.4 - index * 0.1,
                                      ),
                                      width: 2,
                                    ),
                                  ),
                                );
                              }),
                              // Main fire marker
                              Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: [_fireColor, Colors.red],
                                    radius: 0.8,
                                  ),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: _fireColor.withOpacity(0.5),
                                      blurRadius: 20,
                                      spreadRadius: 8,
                                    ),
                                  ],
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 5,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.local_fire_department,
                                  color: Colors.white,
                                  size: 15,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),

                    // Enhanced CONNECTION LINES
                    PolylineLayer(
                      polylines: _bfpData.map((bfp) {
                        final bfpLat = _parseDouble(bfp['latitude']);
                        final bfpLng = _parseDouble(bfp['longitude']);
                        final incidentLat = _parseDouble(bfp['incident_lat']);
                        final incidentLng = _parseDouble(bfp['incident_lng']);

                        if (bfpLat == 0 ||
                            bfpLng == 0 ||
                            incidentLat == 0 ||
                            incidentLng == 0) {
                          return Polyline(
                            points: [],
                            color: Colors.transparent,
                          );
                        }

                        return Polyline(
                          points: [
                            LatLng(bfpLat, bfpLng),
                            LatLng(incidentLat, incidentLng),
                          ],
                          color: _accentColor,
                          strokeWidth: 3,
                          borderColor: Colors.white,
                          borderStrokeWidth: 1,
                        );
                      }).toList(),
                    ),
                  ],
                ),

                // Bottom Legend for Civilians
                Positioned(
                  top: 20,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Legend
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildLegendItem(_fireColor, 'Fire Location'),
                            _buildLegendItem(_stationColor, 'BFP Station'),
                            _buildLegendItem(
                              _accentColor,
                              'Route',
                              isRoute: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Safety Tips for Civilians
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.orange.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: Colors.orange,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Stay away from fire areas. Let BFP professionals handle emergencies.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.orange[800],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      floatingActionButton: Container(
        margin: const EdgeInsets.only(bottom: 20, right: 16),
        child: FloatingActionButton.extended(
          onPressed: _bfpData.isEmpty
              ? () async {
                  if (mounted) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => const HomePage()),
                    );
                  }
                }
              : () {
                  if (mapCenter != null) {
                    _mapController.move(mapCenter, 15);
                  }
                },
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: _bfpData.isEmpty
              ? Icon(Icons.check)
              : const Icon(Icons.center_focus_strong),
          label: const Text('Finish'),
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label, {bool isRoute = false}) {
    return Expanded(
      child: Row(
        children: [
          isRoute
              ? Container(
                  width: 25,
                  height: 4,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                )
              : Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
