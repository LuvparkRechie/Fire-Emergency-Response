import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hnhs_emergency_response/api/api_key.dart';
import 'package:hnhs_emergency_response/app_theme/app_colors.dart';
import 'package:hnhs_emergency_response/custom/animated_button.dart';
import 'package:hnhs_emergency_response/custom/storage_data.dart';
import 'package:hnhs_emergency_response/pages/login_screen.dart';
import 'package:latlong2/latlong.dart';
import 'package:sliding_up_panel2/sliding_up_panel2.dart';

class BfpIdleScreen extends StatefulWidget {
  final int bfpId;
  final String stationCode;

  const BfpIdleScreen({
    super.key,
    required this.bfpId,
    required this.stationCode,
  });

  @override
  State<BfpIdleScreen> createState() => _BfpIdleScreenState();
}

class _BfpIdleScreenState extends State<BfpIdleScreen>
    with TickerProviderStateMixin {
  // Timers and subscriptions
  Timer? _assignmentCheckTimer;
  Timer? _locationUpdateTimer;
  StreamSubscription<Position>? _positionStream;

  // State variables
  bool _dialogVisible = false;
  bool _isLoading = false;
  bool _showMap = false;
  int? _activeReportId;
  int? _activeAssignmentId;
  String _currentStatus = "IDLE";
  Position? _lastPosition;
  Map<String, dynamic>? _currentAssignment;
  LocationPermission? _locationPermission;

  // Map variables
  late MapController _mapController;
  late PanelController _panelController;
  LatLng? _currentLatLng;
  LatLng? _incidentLatLng;
  LatLng? _stationLatLng;
  List<LatLng> _polylinePoints = [];
  String stationCode = "";

  // Animation
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _idleAnimationController;
  late Animation<double> _breathingAnimation;
  late Animation<double> _scanLineAnimation;
  late AnimationController _rotationController;
  late Animation<double> _rotationAnimation;

  // Assignment details
  double _distance = 0.0;
  int _estimatedTimeSeconds = 0;
  String _bfpTruckNumber = "TRK-000";
  int _respondersCount = 3;

  // -------------------------
  // LIFECYCLE METHODS
  // -------------------------
  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _panelController = PanelController();
    _initializeAnimations();
    _initializeScreen();
  }

  void _initializeAnimations() {
    // Pulse animation for map markers
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Breathing animation for idle screen
    _idleAnimationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _breathingAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(
        parent: _idleAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    // Scanning line animation
    _scanLineAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _idleAnimationController, curve: Curves.linear),
    );

    // Rotation animation for sync icon
    _rotationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    _rotationAnimation = Tween<double>(begin: 0.0, end: 2 * 3.14159).animate(
      CurvedAnimation(parent: _rotationController, curve: Curves.linear),
    );
  }

  Future<void> _initializeScreen() async {
    await _loadUserData();
    await _checkAndRequestLocationPermission();
    await _loadExistingAssignment();
    _startAssignmentChecking();
  }

  Future<void> _loadUserData() async {
    final userData = await StorageData.getData("userData");
    if (userData != null && userData.isNotEmpty) {
      setState(() {
        stationCode = userData[0]["station_code"] ?? "";
      });
    }
  }

  @override
  void dispose() {
    _cleanupResources();
    super.dispose();
  }

  void _cleanupResources() {
    _assignmentCheckTimer?.cancel();
    _locationUpdateTimer?.cancel();
    _positionStream?.cancel();
    _pulseController.dispose();
    _idleAnimationController.dispose();
    _rotationController.dispose();
  }

  // -------------------------
  // ASSIGNMENT CHECKING
  // -------------------------
  void _startAssignmentChecking() {
    _assignmentCheckTimer?.cancel();

    _assignmentCheckTimer = Timer.periodic(const Duration(seconds: 10), (
      _,
    ) async {
      if (_activeAssignmentId == null) {
        await _checkForNewAssignments();
      }
    });
  }

  void _stopAssignmentChecking() {
    _assignmentCheckTimer?.cancel();
    _assignmentCheckTimer = null;
  }

  Future<void> _checkForNewAssignments() async {
    try {
      if (_activeAssignmentId != null) return;

      final userData = await StorageData.getData("userData");
      if (userData == null || userData.isEmpty) return;

      final assignmentRes = await ApiPhp(
        tableName: "bfp_latlng",
        whereClause: {"bfp_id": userData[0]["id"]},
      ).select();

      if (assignmentRes["data"].isNotEmpty) {
        final assignment = assignmentRes["data"][0];
        final reportId = assignment["report_id"];

        if (reportId != null) {
          await _fetchIncidentDetails(reportId, assignment);
        }
      }
    } catch (e) {
      print("Error checking for assignments: $e");
    }
  }

  Future<void> _fetchIncidentDetails(
    int reportId,
    Map<String, dynamic> assignment,
  ) async {
    try {
      final reportRes = await ApiPhp(
        tableName: "reports",
        whereClause: {"id": reportId},
      ).select();

      if (reportRes["data"][0].isNotEmpty) {
        final report = reportRes["data"][0];
        _handleNewAssignment(assignment, report);
      }
    } catch (e) {
      print("Error fetching incident details: $e");
    }
  }

  void _handleNewAssignment(
    Map<String, dynamic> assignment,
    Map<String, dynamic>? reportDetails,
  ) {
    if (!mounted || _activeAssignmentId != null) return;

    setState(() {
      _activeAssignmentId = assignment["id"];
      _activeReportId = assignment["report_id"];
      _currentStatus = "ASSIGNED";
      _currentAssignment = assignment;

      if (reportDetails != null) {
        _currentAssignment!["report_details"] = reportDetails;
      }

      _showMap = true;
    });

    _stopAssignmentChecking();
    _extractAssignmentDetails(assignment, reportDetails);

    if (_locationPermission == LocationPermission.whileInUse ||
        _locationPermission == LocationPermission.always) {
      _initializePositionStream();
      _startLocationUpdates();
    }
  }

  void _extractAssignmentDetails(
    Map<String, dynamic> assignment,
    Map<String, dynamic>? reportDetails,
  ) {
    try {
      if (reportDetails != null) {
        double? latitude;
        double? longitude;

        if (reportDetails["latitude"] != null &&
            reportDetails["longitude"] != null) {
          latitude = double.tryParse(reportDetails["latitude"].toString());
          longitude = double.tryParse(reportDetails["longitude"].toString());
        } else if (reportDetails["lat"] != null &&
            reportDetails["lng"] != null) {
          latitude = double.tryParse(reportDetails["lat"].toString());
          longitude = double.tryParse(reportDetails["lng"].toString());
        } else if (reportDetails["location_lat"] != null &&
            reportDetails["location_lng"] != null) {
          latitude = double.tryParse(reportDetails["location_lat"].toString());
          longitude = double.tryParse(reportDetails["location_lng"].toString());
        }

        if (latitude != null && longitude != null) {
          setState(() {
            _incidentLatLng = LatLng(latitude!, longitude!);
          });
        }

        _bfpTruckNumber = assignment["truck_number"] ?? "TRK-${widget.bfpId}";
        _respondersCount = assignment["responders_count"] ?? 3;
        _stationLatLng ??= LatLng(
          double.parse(assignment["station_lat"]),
          double.parse(assignment["station_lng"]),
        );

        if (_currentLatLng != null && _incidentLatLng != null) {
          final distance = const Distance();
          _distance = distance(_currentLatLng!, _incidentLatLng!) / 1000;
          _estimatedTimeSeconds = (_distance * 240).toInt();
        }
      }
    } catch (e) {
      print("Error extracting assignment details: $e");
    }
  }

  // -------------------------
  // LOCATION MANAGEMENT
  // -------------------------
  Future<void> _checkAndRequestLocationPermission() async {
    _locationPermission = await Geolocator.checkPermission();

    if (_locationPermission == LocationPermission.denied ||
        _locationPermission == LocationPermission.deniedForever) {
      _locationPermission = await Geolocator.requestPermission();

      if (_locationPermission != LocationPermission.whileInUse &&
          _locationPermission != LocationPermission.always) {
        _showPermissionDialog();
        return;
      }
    }

    if ((_locationPermission == LocationPermission.whileInUse ||
            _locationPermission == LocationPermission.always) &&
        _activeAssignmentId != null) {
      _initializePositionStream();
      _startLocationUpdates();
    }
  }

  void _initializePositionStream() {
    _positionStream?.cancel();
    _positionStream =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10,
          ),
        ).listen((Position position) {
          _handleNewPosition(position);
        });
  }

  void _handleNewPosition(Position position) {
    if (!mounted) return;

    final newLatLng = LatLng(position.latitude, position.longitude);

    setState(() {
      _lastPosition = position;
      _currentLatLng = newLatLng;
      _polylinePoints.add(newLatLng);

      if (_incidentLatLng != null) {
        final distance = const Distance();
        _distance = distance(newLatLng, _incidentLatLng!) / 1000;
        _estimatedTimeSeconds = (_distance * 240).toInt();
      }
    });

    if (_showMap && _currentLatLng != null) {
      _mapController.move(_currentLatLng!, _mapController.camera.zoom);
    }

    if (_activeReportId != null) {
      _updateLocation(position);
    }
  }

  void _startLocationUpdates() {
    _locationUpdateTimer?.cancel();

    _locationUpdateTimer = Timer.periodic(const Duration(seconds: 5), (
      _,
    ) async {
      if (_activeReportId != null && _lastPosition != null) {
        await _updateLocation(_lastPosition!);
      }
    });
  }

  void _showPermissionDialog() {
    if (!mounted || _dialogVisible) return;

    _dialogVisible = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Location Permission Required'),
        content: const Text(
          'This app requires location access to track your position '
          'and update assignment status. Please enable location services.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _dialogVisible = false;
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              _dialogVisible = false;
              await Geolocator.openAppSettings();
              await _checkAndRequestLocationPermission();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  // -------------------------
  // LOAD EXISTING ASSIGNMENT
  // -------------------------
  Future<void> _loadExistingAssignment() async {
    try {
      setState(() => _isLoading = true);

      final userData = await StorageData.getData("userData");
      if (userData == null || userData.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      final assignmentRes = await ApiPhp(
        tableName: "bfp_latlng",
        whereClause: {"bfp_id": userData[0]["id"]},
      ).select();
      List result = assignmentRes["success"] ? assignmentRes["data"] : [];
      if (result.isNotEmpty) {
        final assignment = assignmentRes["data"][0];
        final reportId = assignment["report_id"];

        if (reportId != null) {
          await _fetchIncidentDetails(reportId, assignment);
          _stopAssignmentChecking();
        }
      }
    } catch (e) {
      print("Error loading existing assignment: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // -------------------------
  // LOCATION UPDATES
  // -------------------------
  Future<void> _updateLocation(Position position) async {
    try {
      final res = await ApiPhp(
        tableName: "bfp_latlng",
        parameters: {
          "report_id": _activeReportId,
          "latitude": position.latitude,
          "longitude": position.longitude,
          "updated_at": DateTime.now().toIso8601String(),
        },
        whereClause: {"bfp_id": widget.bfpId},
      ).update();

      if (res["success"]) {
        print("Location updated: ${position.latitude}, ${position.longitude}");
      }
    } catch (e) {
      print("Location update error: $e");
    }
  }

  // -------------------------
  // MAP VIEW
  // -------------------------
  Widget _buildMapView() {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter:
                _currentLatLng ?? const LatLng(10.704303, 122.963778),
            initialZoom: 14.0,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.hnhs.emergencyresponse',
            ),
            if (_incidentLatLng != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _incidentLatLng!,
                    width: 80,
                    height: 80,
                    child: ScaleTransition(
                      scale: _pulseAnimation,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.red.withOpacity(0.5),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.local_fire_department,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            if (_currentLatLng != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _currentLatLng!,
                    width: 90,
                    height: 80,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: const Icon(
                            Icons.fire_truck,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            stationCode,
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

            if (_currentLatLng != null && _incidentLatLng != null)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [_currentLatLng!, _incidentLatLng!],
                    color: Colors.blue.withOpacity(0.6),
                    strokeWidth: 3,
                  ),
                ],
              ),
            if (_polylinePoints.length > 1)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _polylinePoints,
                    color: Colors.green.withOpacity(0.4),
                    strokeWidth: 2,
                  ),
                ],
              ),
          ],
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.red.withOpacity(0.95),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "ACTIVE ASSIGNMENT - $_currentStatus",
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        "You are assigned to an emergency response",
                        style: GoogleFonts.inter(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "LIVE",
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: 180,
          right: 20,
          child: Column(
            children: [
              FloatingActionButton.small(
                onPressed: () {
                  final currentZoom = _mapController.camera.zoom;
                  _mapController.move(
                    _currentLatLng ??
                        _incidentLatLng ??
                        const LatLng(10.704303, 122.963778),
                    currentZoom + 1,
                  );
                },
                backgroundColor: Colors.white,
                child: const Icon(Icons.add, color: Colors.black),
              ),
              const SizedBox(height: 10),
              FloatingActionButton.small(
                onPressed: () {
                  final currentZoom = _mapController.camera.zoom;
                  _mapController.move(
                    _currentLatLng ??
                        _incidentLatLng ??
                        const LatLng(10.704303, 122.963778),
                    currentZoom - 1,
                  );
                },
                backgroundColor: Colors.white,
                child: const Icon(Icons.remove, color: Colors.black),
              ),
              const SizedBox(height: 10),
              FloatingActionButton.small(
                onPressed: _centerOnCurrentLocation,
                backgroundColor: Colors.blue,
                child: const Icon(Icons.gps_fixed, color: Colors.white),
              ),
            ],
          ),
        ),
        Positioned(
          bottom: 80,
          left: 20,
          right: 20,
          child: GestureDetector(
            onTap: () => _panelController.open(),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "ETA: ${_estimatedTimeSeconds ~/ 60}:${(_estimatedTimeSeconds % 60).toString().padLeft(2, '0')}",
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.red,
                        ),
                      ),
                      Text(
                        "${_distance.toStringAsFixed(1)} km to incident",
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        "Drag up for details",
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_upward, color: Colors.grey),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _centerOnCurrentLocation() {
    if (_currentLatLng != null) {
      final currentZoom = _mapController.camera.zoom;
      _mapController.move(_currentLatLng!, currentZoom);
    }
  }

  // -------------------------
  // PANEL CONTENT
  // -------------------------
  Widget _buildPanelContent() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 30),
        child: Column(
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.timer, color: Colors.red, size: 24),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Estimated Arrival",
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                "${_estimatedTimeSeconds ~/ 60}:${(_estimatedTimeSeconds % 60).toString().padLeft(2, '0')}",
                                style: GoogleFonts.inter(
                                  fontSize: 24,
                                  color: Colors.red,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            "Distance",
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          Text(
                            "${_distance.toStringAsFixed(1)} km",
                            style: GoogleFonts.inter(
                              fontSize: 20,
                              color: Colors.blue,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  LinearProgressIndicator(
                    value: _estimatedTimeSeconds > 0
                        ? 1 - (_estimatedTimeSeconds / (_distance * 240))
                        : 0,
                    backgroundColor: Colors.grey[200],
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.red),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue[100]!),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.fire_truck,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "BFP Response Unit #$_bfpTruckNumber",
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.blue[900],
                                ),
                              ),
                              Text(
                                "$_respondersCount firefighters • Station: ${widget.stationCode}",
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.blue[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),
                  if (_currentAssignment != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Assignment Details:",
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on,
                                color: Colors.red,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _currentAssignment!["report_details"]?["location"] ??
                                      "Emergency Location",
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: Colors.grey[800],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.warning,
                                color: Colors.orange,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "Status: $_currentStatus",
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: Colors.grey[800],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.people,
                                color: Colors.green,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "BFP ID: ${widget.bfpId}",
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: Colors.grey[800],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 30),
                  AnimatedButton(
                    onPressed: () async {
                      final userData = await StorageData.getData("userData");
                      _showFinishReportDialog((data) {
                        Navigator.pushReplacement(
                          context,
                          PageRouteBuilder(
                            pageBuilder: (_, __, ___) => BfpIdleScreen(
                              bfpId: userData[0]["id"],
                              stationCode: userData[0]["station_code"],
                            ),
                            transitionsBuilder: (_, animation, __, child) {
                              return FadeTransition(
                                opacity: animation,
                                child: child,
                              );
                            },
                            transitionDuration: const Duration(
                              milliseconds: 600,
                            ),
                          ),
                        );
                      });
                    },
                    isLoading: _isLoading,
                    text: 'Finish Report',
                    backgroundColor: AppColors.primaryRed,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFinishReportDialog(Function? callback) {
    _dialogVisible = true;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.4),
      builder: (context) {
        bool confirmChecked = false;
        bool isLoadingBtn = false;

        return StatefulBuilder(
          builder: (context, setState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.65,
              minChildSize: 0.45,
              maxChildSize: 0.95,
              expand: false,
              builder: (context, scrollController) {
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 20,
                        offset: const Offset(0, -6),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Drag Handle
                          Center(
                            child: Container(
                              width: 42,
                              height: 5,
                              margin: const EdgeInsets.only(bottom: 20),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade300,
                                borderRadius: BorderRadius.circular(100),
                              ),
                            ),
                          ),

                          // Header
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.assignment_turned_in_rounded,
                                  color: Colors.green,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Complete Report',
                                      style: GoogleFonts.inter(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.grey.shade900,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Report #${_activeReportId ?? "?"}',
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 28),

                          // Assignment Summary Card
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Assignment Summary',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade800,
                                  ),
                                ),
                                const SizedBox(height: 12),

                                if (_currentAssignment?["report_details"]?["location"] !=
                                    null)
                                  _buildDetailRow(
                                    Icons.location_on_rounded,
                                    'Location',
                                    _currentAssignment!["report_details"]!["location"],
                                  ),

                                if (_currentAssignment?["report_details"]?["fire_type"] !=
                                    null)
                                  _buildDetailRow(
                                    Icons.local_fire_department_rounded,
                                    'Fire Type',
                                    _currentAssignment!["report_details"]!["fire_type"],
                                  ),

                                if (stationCode.isNotEmpty)
                                  _buildDetailRow(
                                    Icons.fire_truck_rounded,
                                    'Your Station',
                                    stationCode,
                                  ),

                                _buildDetailRow(
                                  Icons.badge_rounded,
                                  'BFP ID',
                                  widget.bfpId.toString(),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Warning Box
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.orange.shade200),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.orange,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Important Notice',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.orange.shade800,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'This action will archive the report and remove it from active assignments. This cannot be undone.',
                                        style: GoogleFonts.inter(
                                          fontSize: 12.5,
                                          color: Colors.orange.shade700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Confirmation Card
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: confirmChecked
                                  ? Colors.red.shade50
                                  : Colors.red.shade50,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: confirmChecked
                                    ? Colors.red
                                    : Colors.red.shade300,
                                width: 1.4,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Checkbox(
                                  value: confirmChecked,
                                  activeColor: Colors.red,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  onChanged: (v) => setState(
                                    () => confirmChecked = v ?? false,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Confirm Completion',
                                        style: GoogleFonts.inter(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey.shade800,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'I verify that the emergency response has been fully completed and all required actions have been taken.',
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 32),

                          // Actions
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _dialogVisible = false;
                                  },
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text(
                                    'Cancel',
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: SizedBox(
                                  child: ElevatedButton(
                                    onPressed: confirmChecked
                                        ? () async {
                                            setState(() => isLoadingBtn = true);
                                            _finishReport((data) {
                                              if (!data) return;
                                              Navigator.pop(context);
                                              callback != null
                                                  ? callback(true)
                                                  : null;
                                            });
                                          }
                                        : null,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                      disabledBackgroundColor: Colors.red
                                          // ignore: deprecated_member_use
                                          .withOpacity(0.4),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: isLoadingBtn
                                        ? const CircularProgressIndicator(
                                            color: Colors.white,
                                          )
                                        : Text(
                                            'Confirm',
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _finishReport(Function cb) async {
    try {
      // Get user data
      final userData = await StorageData.getData("userData");

      // Prepare data for PHP
      final Map<String, dynamic> finishData = {
        "report_id": _activeReportId,
        "address":
            _currentAssignment?["report_details"]?["location"] ??
            _currentAssignment?["report_details"]?["address"] ??
            "Unknown Location",
        "bfp_id": widget.bfpId,
        "station_code": stationCode.isNotEmpty
            ? stationCode
            : widget.stationCode,
        "fire_type":
            _currentAssignment?["report_details"]?["fire_type"] ?? "Unknown",
        "incident_details":
            _currentAssignment?["report_details"]?["incident_details"] ?? "",
        "completed_by":
            userData[0]["user_name"] ?? "BFP Responder #${widget.bfpId}",
      };

      final response = await ApiPhp(
        tableName: "", // Not needed but required by constructor
        parameters: finishData,
      ).finishReport(finishData);

      print('responsess: $response');

      if (response['success']) {
        _showCompletionSuccess();
        cb(true);
      } else {}
    } catch (e) {
      print("Error: $e");
    } finally {
      print("finally: finayy");
    }
  }

  // Success notification
  void _showCompletionSuccess() {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Reports completed!',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // Helper method for detail rows
  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.grey[900],
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------
  // UI HELPER METHODS
  // -------------------------
  Color _getStatusColor(String status) {
    final colors = {
      "IDLE": Colors.grey,
      "ASSIGNED": Colors.orange,
      "ON_THE_WAY": Colors.purple,
      "ARRIVED": Colors.green,
      "COMPLETED": Colors.green,
      "CANCELLED": Colors.red,
    };
    return colors[status] ?? Colors.grey;
  }

  IconData _getStatusIcon(String status) {
    final icons = {
      "IDLE": Icons.timer,
      "ASSIGNED": Icons.notifications,
      "ON_THE_WAY": Icons.directions_car,
      "ARRIVED": Icons.location_on,
      "COMPLETED": Icons.check_circle,
      "CANCELLED": Icons.cancel,
    };
    return icons[status] ?? Icons.info;
  }

  // -------------------------
  // ANIMATED IDLE SCREEN UI
  // -------------------------
  Widget _buildAnimatedIdleScreen() {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated background circles
            Stack(
              children: [
                // Outer pulse circle
                AnimatedBuilder(
                  animation: _breathingAnimation,
                  builder: (context, child) {
                    return Container(
                      width: 200 * _breathingAnimation.value,
                      height: 200 * _breathingAnimation.value,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.red.withOpacity(0.05),
                      ),
                    );
                  },
                ),

                // Middle pulse circle
                AnimatedBuilder(
                  animation: _breathingAnimation,
                  builder: (context, child) {
                    return Container(
                      width: 160 * _breathingAnimation.value,
                      height: 160 * _breathingAnimation.value,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.red.withOpacity(0.1),
                      ),
                    );
                  },
                ),

                // Main icon container
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Main fire truck icon
                      Icon(
                        Icons.fire_truck,
                        size: 80,
                        color: _getStatusColor(_currentStatus),
                      ),

                      // Animated rings around the icon
                      if (_currentStatus == "IDLE") ..._buildAnimatedRings(),

                      // Rotating sync icon
                      if (_currentStatus == "IDLE" &&
                          _assignmentCheckTimer != null)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: AnimatedBuilder(
                            animation: _rotationAnimation,
                            builder: (context, child) {
                              return Transform.rotate(
                                angle: _rotationAnimation.value,
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.blue,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.blue.withOpacity(0.5),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.sync,
                                    size: 20,
                                    color: Colors.white,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // Status text with animation
            AnimatedBuilder(
              animation: _breathingAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: 1 + (_breathingAnimation.value - 1) * 0.1,
                  child: Column(
                    children: [
                      Text(
                        _currentStatus.replaceAll('_', ' '),
                        style: GoogleFonts.inter(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: _getStatusColor(_currentStatus),
                          shadows: [
                            Shadow(
                              color: _getStatusColor(
                                _currentStatus,
                              ).withOpacity(0.3),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                      ),

                      // Scanning line effect
                      if (_currentStatus == "IDLE")
                        SizedBox(
                          height: 4,
                          width: 200,
                          child: AnimatedBuilder(
                            animation: _scanLineAnimation,
                            builder: (context, child) {
                              return Stack(
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.transparent,
                                          _getStatusColor(
                                            _currentStatus,
                                          ).withOpacity(0.3),
                                          _getStatusColor(_currentStatus),
                                          _getStatusColor(
                                            _currentStatus,
                                          ).withOpacity(0.3),
                                          Colors.transparent,
                                        ],
                                        stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: _scanLineAnimation.value * 200,
                                    child: Container(
                                      width: 40,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            _getStatusColor(
                                              _currentStatus,
                                            ).withOpacity(0.8),
                                            _getStatusColor(_currentStatus),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            // Animated "Checking for assignments" text
            if (_currentStatus == "IDLE" && _assignmentCheckTimer != null)
              Column(
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) {
                      return LinearGradient(
                        colors: [
                          Colors.blue.shade300,
                          Colors.blue.shade700,
                          Colors.blue.shade300,
                        ],
                        stops: const [0.0, 0.5, 1.0],
                        tileMode: TileMode.mirror,
                      ).createShader(bounds);
                    },
                    child: Text(
                      '⏱️ Checking for new assignments...',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Animated dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildPulsingDot(0),
                      _buildPulsingDot(1),
                      _buildPulsingDot(2),
                    ],
                  ),
                ],
              ),

            const SizedBox(height: 40),

            // Animated "Ready to Respond" card
            AnimatedBuilder(
              animation: _breathingAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, 5 * (1 - _breathingAnimation.value)),
                  child: Container(
                    width: MediaQuery.of(context).size.width * 0.9,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.red.shade50,
                          Colors.white,
                          Colors.red.shade50,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withOpacity(0.1),
                          blurRadius: 20,
                          spreadRadius: 5,
                          offset: const Offset(0, 5),
                        ),
                      ],
                      border: Border.all(
                        color: Colors.red.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Station: ${widget.stationCode}',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.red.shade800,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),

                        Text(
                          'Unit #${widget.bfpId}',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                        ),

                        const SizedBox(height: 15),

                        // Animated "Standby" indicator
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.red.shade100, Colors.red.shade50],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: Colors.red.shade200,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildStatusIndicatorDot(),
                              const SizedBox(width: 8),
                              Text(
                                'SYSTEM: STANDBY',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.red.shade700,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPulsingDot(int index) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: _getDotColor(index),
        shape: BoxShape.circle,
      ),
    );
  }

  Color _getDotColor(int index) {
    final time = DateTime.now().millisecondsSinceEpoch;
    final sequence = ((time / 600) + index * 0.3) % 1.0;
    return sequence > 0.5 ? Colors.blue.shade700 : Colors.blue.shade300;
  }

  Widget _buildStatusIndicatorDot() {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: Colors.green,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Colors.green.withOpacity(0.5), blurRadius: 8),
        ],
      ),
    );
  }

  List<Widget> _buildAnimatedRings() {
    return List.generate(3, (index) {
      return AnimatedBuilder(
        animation: _idleAnimationController,
        builder: (context, child) {
          final sequence = (_idleAnimationController.value + index * 0.3) % 1.0;
          final scale = 1.0 + sequence * 0.3;
          final opacity = 1.0 - sequence;

          return Transform.scale(
            scale: scale,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _getStatusColor(
                    _currentStatus,
                  ).withOpacity(opacity * 0.3),
                  width: 2,
                ),
              ),
            ),
          );
        },
      );
    });
  }

  // -------------------------
  // MODIFIED MAIN UI
  // -------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.red,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.red,
          statusBarBrightness: Brightness.dark,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "BFP Response Unit",
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              _currentStatus == "IDLE"
                  ? "Awaiting Assignment"
                  : "Active Assignment",
              style: GoogleFonts.inter(
                color: Colors.white.withOpacity(0.9),
                fontSize: 12,
              ),
            ),
          ],
        ),

        actions: [
          if (_activeAssignmentId != null && !_showMap) ...[
            IconButton(
              onPressed: () {
                setState(() {
                  _showMap = true;
                });
              },
              icon: const Icon(Icons.map, color: Colors.white),
            ),
          ] else
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () async {
                await StorageData.clearData();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                );
              },
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Colors.red,
                strokeWidth: 3,
              ),
            )
          : _showMap
          ? SlidingUpPanel(
              controller: _panelController,
              minHeight: 0,
              maxHeight: MediaQuery.of(context).size.height * 0.7,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
              parallaxEnabled: true,
              panelBuilder: () => _buildPanelContent(),
              body: _buildMapView(),
            )
          : _buildAnimatedIdleScreen(),
    );
  }
}
