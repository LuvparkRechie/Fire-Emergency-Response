import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hnhs_emergency_response/api/api_key.dart';
import 'package:hnhs_emergency_response/custom/functions.dart';
import 'package:hnhs_emergency_response/custom/storage_data.dart';
import 'package:hnhs_emergency_response/pages/map_picker_screen.dart'
    show MapLocationPickerScreen;
import 'package:hnhs_emergency_response/pages/report_field.dart';
import 'package:latlong2/latlong.dart';

import '../custom/loading_dialog.dart';
import 'login_screen.dart';
import 'users_map_screen/users_map_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<Map<String, String>> _fireTips = [
    {'tip': 'Stop, Drop, and Roll if clothes catch fire'},
    {'tip': 'Use stairs, not elevators during fire'},
    {'tip': 'Stay low to avoid smoke inhalation'},
    {'tip': 'Check doors for heat before opening'},
  ];
  bool isConfirmed = false;
  bool isLoading = false;
  bool _hasActiveReport = false;
  Timer? _reportCheckTimer;

  @override
  void initState() {
    _checkForActiveReports();
    super.initState();
  }

  @override
  void dispose() {
    _reportCheckTimer?.cancel();
    super.dispose();
  }

  /// Check for active reports and navigate if exists
  Future<void> _checkForActiveReports() async {
    setState(() {
      isLoading = true;
    });

    try {
      final userData = await StorageData.getData("userData");
      if (userData.isEmpty) {
        setState(() {
          isLoading = false;
        });
        return;
      }

      final reportRes = await ApiPhp(
        tableName: "bfp_latlng",
        whereClause: {"user_id": userData[0]["id"]},
      ).select();

      List<dynamic> dataList = reportRes["data"];

      if (dataList.isNotEmpty) {
        // Navigate to map page if there's an active report
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => BfpMapPage(userId: userData[0]["id"]),
            ),
          );
        }
        _hasActiveReport = true;

        // Start periodic checking if user comes back to home
        _startPeriodicReportCheck(userData[0]["id"]);
        return;
      }

      _hasActiveReport = false;
      // Start periodic checking for new reports
      _startPeriodicReportCheck(userData[0]["id"]);
    } catch (e) {
      print('Error checking reports: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  /// Start periodic checking for report status
  void _startPeriodicReportCheck(int userId) {
    _reportCheckTimer?.cancel(); // Cancel existing timer

    _reportCheckTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      if (!mounted) return;

      try {
        final reportRes = await ApiPhp(
          tableName: "bfp_latlng",
          whereClause: {"user_id": userId},
        ).select();

        List<dynamic> dataList = reportRes["data"];

        if (dataList.isNotEmpty && !_hasActiveReport) {
          // New report detected, navigate to map
          _hasActiveReport = true;
          if (mounted) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => BfpMapPage(userId: userId),
              ),
            );
          }
        } else if (dataList.isEmpty && _hasActiveReport) {
          // Report was resolved, stay on home page
          _hasActiveReport = false;
        }
      } catch (e) {
        print('Error in periodic report check: $e');
      }
    });
  }

  /// Optimized report fire function
  Future<void> _showReportFireBottomSheet(BuildContext context) async {
    // Check if already has active report
    if (_hasActiveReport) {
      final userData = await StorageData.getData("userData");
      if (userData.isNotEmpty) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => BfpMapPage(userId: userData[0]["id"]),
          ),
        );
      }
      return;
    }

    showLoadingDialog(context);

    try {
      LatLng location = await Functions().getLocation();

      if (location == LatLng(0, 0)) {
        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Unable to get your current location."),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      if (mounted) {
        Navigator.of(context).pop();
      }

      // Use a small delay to allow dialog to close
      await Future.delayed(const Duration(milliseconds: 300));

      final result = await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) =>
              MapLocationPickerScreen(initialLocation: location),
        ),
      );

      if (result != null && mounted) {
        try {
          dynamic data = await getAddressFromLatLngOSM(
            result.latitude,
            result.longitude,
          );

          if (mounted) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => FireReportScreen(
                  address: data["data"]["display_name"],
                  latLng: result,
                  city:
                      data["data"]["address"]["city"] ??
                      data["data"]["address"]["town"] ??
                      "Unknown City",
                ),
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("Failed to fetch address: $e"),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to process location: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        toolbarHeight: 0,
        backgroundColor: const Color(0xFFf6f6f6),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: const Color(0xFFf6f6f6),
          statusBarBrightness: Brightness.light,
          statusBarIconBrightness: Brightness.dark,
        ),
      ),
      body: SafeArea(
        child: Container(
          color: const Color(0xFFf6f6f6),
          child: isLoading
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: Color(0xFFe86d6d)),
                      SizedBox(height: 20),
                      Text(
                        "Checking for active reports...",
                        style: TextStyle(color: Colors.black54, fontSize: 14),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  child: SizedBox(
                    width: double.infinity,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          // Header with location and logout
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.pin_drop,
                                      color: Colors.red.withOpacity(0.7),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      "Bata City, Philippines",
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        color: Colors.black.withOpacity(0.5),
                                        fontWeight: FontWeight.w500,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                onPressed: () async {
                                  _reportCheckTimer?.cancel();
                                  await StorageData.clearData();
                                  if (mounted) {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const LoginScreen(),
                                      ),
                                    );
                                  }
                                },
                                icon: Icon(
                                  Icons.logout_outlined,
                                  size: 28,
                                  color: Colors.red.withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 50),

                          // Main title
                          Text(
                            "Are you in an\nemergency?",
                            style: GoogleFonts.inter(
                              fontSize: 24,
                              color: Colors.black.withOpacity(0.7),
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),

                          // Subtitle
                          Text(
                            "Press the button below and help will\nreach you shortly.",
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Colors.black.withOpacity(0.5),
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 40),

                          // SOS Button
                          GestureDetector(
                            onTap: () => _showReportFireBottomSheet(context),
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFFdd8882),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.red.withOpacity(0.3),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Container(
                                  width:
                                      MediaQuery.of(context).size.width * 0.6,
                                  height:
                                      MediaQuery.of(context).size.width * 0.6,
                                  decoration: const BoxDecoration(
                                    color: Color.fromARGB(255, 227, 64, 64),
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color.fromARGB(255, 227, 64, 64),
                                        Color.fromARGB(255, 200, 50, 50),
                                      ],
                                    ),
                                  ),
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.local_fire_department,
                                          size: 40,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          "Report Fire",
                                          style: GoogleFonts.inter(
                                            fontSize: 20,
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          "Tap to report",
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: Colors.white.withOpacity(
                                              0.8,
                                            ),
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 40),

                          // Safety Tips
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Fire Safety Tips",
                                style: GoogleFonts.inter(
                                  fontSize: 18,
                                  color: Colors.black,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 15),
                              ..._fireTips.map(
                                (tip) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        margin: const EdgeInsets.only(top: 8),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFe86d6d),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          tip['tip']!,
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            color: Colors.black.withOpacity(
                                              0.7,
                                            ),
                                            fontWeight: FontWeight.w400,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Status indicator (optional)
                          if (_hasActiveReport)
                            Padding(
                              padding: const EdgeInsets.only(top: 20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.orange.withOpacity(0.3),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.warning,
                                      color: Colors.orange,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      "You have an active report",
                                      style: TextStyle(
                                        color: Colors.orange[800],
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
