import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hnhs_emergency_response/api/api_key.dart';
import 'package:hnhs_emergency_response/custom/storage_data.dart';
import 'package:hnhs_emergency_response/pages/admin_page_chrome/bfp_reg_page.dart';
import 'package:hnhs_emergency_response/pages/login_screen.dart';
import 'package:intl/intl.dart';

class BFPAdminDashboard extends StatefulWidget {
  const BFPAdminDashboard({super.key});

  @override
  State<BFPAdminDashboard> createState() => _BFPAdminDashboardState();
}

class _BFPAdminDashboardState extends State<BFPAdminDashboard> {
  final ScrollController _verticalController = ScrollController();
  final ScrollController _horizontalController = ScrollController();

  String selectedFilter = "All";
  final TextEditingController searchController = TextEditingController();
  List reports = [];
  List bfpPersonnelData = [];
  List reportsHistory = [];
  bool isLoading = true;
  int _currentTab = 0; // 0 = Incidents, 1 = BFP Personnel
  // Sidebar state variables
  bool _showSidebar = false;
  bool _isSidebarExpanded = true;
  List<DropdownMenuItem<String>> ddMenu = <DropdownMenuItem<String>>[];
  Timer? tmr;
  @override
  void initState() {
    super.initState();
    _fetchReports();
    _fetchBfpPersonnel();
    initializeTimer();
  }

  @override
  void dispose() {
    _verticalController.dispose();
    _horizontalController.dispose();
    tmr?.cancel();
    super.dispose();
  }

  Future<void> initializeTimer() async {
    tmr = Timer.periodic(const Duration(seconds: 20), (_) {
      _fetchReports();
    });
  }

  // Filter reports based on status
  List get filteredReports {
    if (selectedFilter == "All") return reports;
    return reports.where((r) => r["status"] == selectedFilter).toList();
  }

  Future<void> _fetchReports() async {
    final result = await ApiPhp(tableName: "reports").select();
    setState(() {
      isLoading = false;
    });

    reports = result["success"] ? result["data"] : [];
  }

  Future<void> _fetchBfpPersonnel() async {
    final userData = await StorageData.getData("userData");

    final result = await ApiPhp(
      tableName: "users",
      whereClause: {"station_code": userData[0]["station_code"]},
    ).select();
    List data = result["success"] ? result["data"] : [];
    setState(() {
      bfpPersonnelData = data
          .where((person) => person["is_bfp"] == "Y")
          .toList();
      isLoading = false;
    });
    print("bfpPersonnelData $bfpPersonnelData");
  }

  void _onChangeTab(int index) {
    setState(() {
      isLoading = true;
      _currentTab = index;
      if (_showSidebar) {
        _showSidebar = false;
      }
    });

    if (index == 0) {
      _fetchReports();
      return;
    }
    if (index == 1) {
      _fetchBfpPersonnel();
      return;
    }
    _fetchReportsHistory();
  }

  void _fetchReportsHistory() async {
    final result = await ApiPhp(tableName: "report_history").select();
    setState(() {
      isLoading = false;
    });

    reportsHistory = result["success"] ? result["data"] : [];
  }

  void assignPersonnel(Map<String, dynamic> report, String? bfpId) async {
    print("bfpId $bfpId");
    // Your backend submission logic here
    final userData = await StorageData.getData("userData");
    Map<String, dynamic> reportData = {
      "report_id": report["id"],
      "bfp_id": bfpId,
      "station_code": userData[0]["station_code"],
    };

    print("reportData $reportData");
    final result =
        await ApiPhp(
          tableName: "assigned_reports",
          parameters: reportData,
        ).insert(
          subUrl: "https://luvpark.ph/luvtest/bfp_admin_assign_personnel.php",
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result["message"]),
        backgroundColor: result["success"] ? Colors.green : Colors.red,
      ),
    );
    if (result["success"]) {
      Navigator.pop(context);
      _fetchReports();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;
    final isTablet = screenWidth >= 768 && screenWidth < 1024;

    if (isMobile) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFD),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.menu, color: Colors.black87),
            onPressed: () {
              setState(() {
                _showSidebar = true;
              });
            },
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [const Color(0xFFE31E24), Colors.red.shade700],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.local_fire_department,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                "BFP Admin",
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
        body: Stack(
          children: [
            _buildMainContent(isMobile: true),
            if (_showSidebar) _buildMobileSidebar(isMobile: true),
          ],
        ),
      );
    } else {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFD),
        body: Row(
          children: [
            // Desktop/Tablet Sidebar
            _buildDesktopSidebar(isTablet: isTablet),

            // Main Content
            Expanded(child: _buildMainContent(isMobile: false)),
          ],
        ),
      );
    }
  }

  Widget _buildDesktopSidebar({required bool isTablet}) {
    double sidebarWidth = isTablet ? 80 : (_isSidebarExpanded ? 280 : 80);

    return Container(
      width: sidebarWidth,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Colors.grey[200]!, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          // Logo/Header
          Container(
            padding: EdgeInsets.symmetric(
              vertical: isTablet ? 16 : 24,
              horizontal: isTablet ? 8 : 16,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.grey[200]!, width: 1),
              ),
            ),
            child: Row(
              mainAxisAlignment: isTablet || !_isSidebarExpanded
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [const Color(0xFFE31E24), Colors.red.shade700],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.local_fire_department,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                if (!isTablet && _isSidebarExpanded) ...[
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "BFP Admin",
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        "Dashboard",
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Menu Items
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(
                vertical: isTablet ? 16 : 24,
                horizontal: isTablet ? 4 : 8,
              ),
              children: [
                _buildSidebarMenuItem(
                  icon: Icons.local_fire_department,
                  label: "Incidents",
                  isSelected: _currentTab == 0,
                  isExpanded: !isTablet && _isSidebarExpanded,
                  onTap: () {
                    _onChangeTab(0);
                  },
                ),
                _buildSidebarMenuItem(
                  icon: Icons.people,
                  label: "BFP Personnel",
                  isSelected: _currentTab == 1,
                  isExpanded: !isTablet && _isSidebarExpanded,
                  onTap: () {
                    _onChangeTab(1);
                  },
                ),
                _buildSidebarMenuItem(
                  icon: Icons.file_open,
                  label: "Reports",
                  isSelected: _currentTab == 2,
                  isExpanded: !isTablet && _isSidebarExpanded,
                  onTap: () {
                    _onChangeTab(2);
                  },
                ),
                const SizedBox(height: 20),
                _buildSidebarMenuItem(
                  icon: Icons.logout,
                  label: "Logout",
                  isExpanded: !isTablet && _isSidebarExpanded,
                  onTap: () async {
                    await StorageData.clearData();
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Expand/Collapse Button
          if (!isTablet)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.grey[200]!, width: 1),
                ),
              ),
              child: IconButton(
                icon: Icon(
                  _isSidebarExpanded ? Icons.chevron_left : Icons.chevron_right,
                  color: Colors.grey[600],
                ),
                onPressed: () {
                  setState(() {
                    _isSidebarExpanded = !_isSidebarExpanded;
                  });
                },
              ),
            ),

          // User Profile
          Container(
            padding: EdgeInsets.symmetric(
              vertical: isTablet ? 8 : 16,
              horizontal: isTablet ? 8 : 16,
            ),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.grey[200]!, width: 1),
              ),
            ),
            child: Row(
              mainAxisAlignment: isTablet || !_isSidebarExpanded
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE31E24).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.person,
                    size: 20,
                    color: Color(0xFFE31E24),
                  ),
                ),
                if (!isTablet && _isSidebarExpanded) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Admin User",
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          "BFP Administrator",
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileSidebar({required bool isMobile}) {
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Container(
                color: Colors.white,
                child: Column(
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: Colors.grey[200]!,
                            width: 1,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFFE31E24),
                                  Colors.red.shade700,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.local_fire_department,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "BFP Admin",
                                  style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                  ),
                                ),
                                Text(
                                  "Dashboard",
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              setState(() {
                                _showSidebar = false;
                              });
                            },
                          ),
                        ],
                      ),
                    ),

                    // Menu Items
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        children: [
                          _buildSidebarMenuItem(
                            icon: Icons.local_fire_department,
                            label: "Incidents",
                            isSelected: _currentTab == 0,
                            isExpanded: true,
                            onTap: () {
                              setState(() {
                                _currentTab = 0;
                                _showSidebar = false;
                              });
                            },
                          ),
                          _buildSidebarMenuItem(
                            icon: Icons.people,
                            label: "BFP Personnel",
                            isSelected: _currentTab == 1,
                            isExpanded: true,
                            onTap: () {
                              setState(() {
                                _currentTab = 1;
                                _showSidebar = false;
                              });
                            },
                          ),
                          _buildSidebarMenuItem(
                            icon: Icons.file_open,
                            label: "Reports",
                            isSelected: _currentTab == 2,
                            isExpanded: true,
                            onTap: () {
                              setState(() {
                                _currentTab = 2;
                                _showSidebar = false;
                              });
                            },
                          ),

                          const SizedBox(height: 20),
                          _buildSidebarMenuItem(
                            icon: Icons.logout,
                            label: "Logout",
                            isExpanded: true,
                            onTap: () async {
                              await StorageData.clearData();
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const LoginScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // User Profile
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.grey[200]!, width: 1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE31E24).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.person,
                              size: 20,
                              color: Color(0xFFE31E24),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Admin User",
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  "BFP Administrator",
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 1,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _showSidebar = false;
                  });
                },
                child: Container(color: Colors.transparent),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarMenuItem({
    required IconData icon,
    required String label,
    bool isSelected = false,
    bool isExpanded = true,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Material(
        color: isSelected
            ? const Color(0xFFE31E24).withOpacity(0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              mainAxisAlignment: isExpanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isSelected
                      ? const Color(0xFFE31E24)
                      : Colors.grey[600],
                ),
                if (isExpanded) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: isSelected
                            ? const Color(0xFFE31E24)
                            : Colors.grey[700],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainContent({required bool isMobile}) {
    return SafeArea(
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 16 : 32,
              vertical: isMobile ? 16 : 24,
            ),
            color: Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currentTab == 0
                          ? "Fire Incident Reports"
                          : "BFP Personnel",
                      style: GoogleFonts.inter(
                        fontSize: isMobile ? 20 : 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _currentTab == 0
                          ? "Manage and assign fire emergency cases"
                          : "Manage BFP personnel and assignments",
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                if (_currentTab == 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE31E24),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "${reports.length} Active",
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Display content based on current tab
          _buildContentForCurrentTab(isMobile: isMobile),
        ],
      ),
    );
  }

  Widget _buildContentForCurrentTab({required bool isMobile}) {
    switch (_currentTab) {
      case 0: // Incidents Tab
        return Expanded(
          child: Column(
            children: [
              // Search and Filter
              Padding(
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  children: [
                    // Filter Chips
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _buildFilterChip("All", Icons.list),
                          _buildFilterChip("PENDING", Icons.access_time),
                          _buildFilterChip("ON_PROGRESS", Icons.fire_truck),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Reports List
              Expanded(
                child: isLoading
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0xFFE31E24),
                                    Colors.red.shade700,
                                  ],
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.local_fire_department,
                                color: Colors.white,
                                size: 40,
                              ),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: 200,
                              child: LinearProgressIndicator(
                                backgroundColor: Colors.grey[200],
                                valueColor: AlwaysStoppedAnimation(
                                  const Color(0xFFE31E24),
                                ),
                                minHeight: 6,
                              ),
                            ),
                          ],
                        ),
                      )
                    : filteredReports.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.report_off,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              "No reports found",
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 16 : 24,
                        ),
                        itemCount: filteredReports.length,
                        itemBuilder: (context, index) {
                          return _buildIncidentCard(filteredReports[index]);
                        },
                      ),
              ),
            ],
          ),
        );

      case 1: // BFP Personnel Tab
        return Expanded(
          child: Column(
            children: [
              SizedBox(height: 10),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24),
                child: Align(
                  alignment: AlignmentGeometry.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BfpRegistrationScreen(),
                        ),
                      );
                      print("result $result");
                      if (result != null) {
                        _onChangeTab(1);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE31E24),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.person_add, size: 20),
                    label: Text(
                      "Add Personnel",
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24),
                  itemCount: bfpPersonnelData.length,
                  itemBuilder: (context, index) {
                    final personnel = bfpPersonnelData[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            // Handle tap on card
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                // Avatar/Initial with gradient
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        const Color(0xFFE31E24),
                                        Colors.red.shade700,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(24),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(
                                          0xFFE31E24,
                                        ).withOpacity(0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Text(
                                      personnel["user_name"]?[0]
                                              ?.toUpperCase() ??
                                          "?",
                                      style: GoogleFonts.inter(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 20,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),

                                // Username and Phone with status
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              personnel["user_name"] ??
                                                  "Unknown User",
                                              style: GoogleFonts.inter(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.black87,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          // Active Status Indicator
                                          Container(
                                            width: 8,
                                            height: 8,
                                            margin: const EdgeInsets.only(
                                              left: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  personnel["is_active"]
                                                          ?.toString()
                                                          .toUpperCase() ==
                                                      "Y"
                                                  ? Colors.green
                                                  : Colors.grey,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.phone,
                                            size: 14,
                                            color: Colors.grey[500],
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              personnel["phone"] ??
                                                  "No phone number",
                                              style: GoogleFonts.inter(
                                                fontSize: 14,
                                                color: Colors.grey[600],
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      // User Type Badge
                                      if (personnel["user_type"] != null)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 6,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _getUserTypeColor(
                                                personnel["user_type"],
                                              ).withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              personnel["user_type"],
                                              style: GoogleFonts.inter(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: _getUserTypeColor(
                                                  personnel["user_type"],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 12),

                                // Action Buttons Column
                                Column(
                                  children: [
                                    // Delete Button
                                    Container(
                                      decoration: BoxDecoration(
                                        color: Colors.red.shade50,
                                        shape: BoxShape.circle,
                                      ),
                                      child: IconButton(
                                        onPressed: () {},
                                        icon: Icon(
                                          Icons.delete_outline,
                                          size: 20,
                                          color: Colors.red[700],
                                        ),
                                        padding: const EdgeInsets.all(8),
                                        tooltip: 'Delete Personnel',
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    // Edit Button
                                    Container(
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade50,
                                        shape: BoxShape.circle,
                                      ),
                                      child: IconButton(
                                        onPressed: () {},
                                        icon: Icon(
                                          Icons.edit_outlined,
                                          size: 20,
                                          color: Colors.blue[700],
                                        ),
                                        padding: const EdgeInsets.all(8),
                                        tooltip: 'Edit Personnel',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      case 2: // BFP Personnel Tab
        return Expanded(
          child: Column(
            children: [
              SizedBox(height: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Scrollbar(
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: MediaQuery.of(context).size.width,
                        ),
                        child: SizedBox(
                          height: MediaQuery.of(context).size.height - 200,
                          child: Scrollbar(
                            thumbVisibility: true,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.vertical,
                              child: DataTable(
                                columnSpacing: 12,
                                horizontalMargin: 12,
                                headingRowColor: WidgetStateProperty.all(
                                  Colors.grey.shade100,
                                ),
                                columns: const [
                                  DataColumn(label: _HeaderText('#')),
                                  DataColumn(label: _HeaderText('Address')),
                                  DataColumn(
                                    label: _HeaderText('Station Code'),
                                  ),

                                  DataColumn(label: _HeaderText('Status')),
                                  DataColumn(label: _HeaderText('Fire Type')),
                                  DataColumn(
                                    label: _HeaderText('Completed By'),
                                  ),
                                  DataColumn(
                                    label: _HeaderText('Date Inserted'),
                                  ),
                                  DataColumn(label: _HeaderText('Actions')),
                                ],
                                rows: List.generate(reportsHistory.length, (
                                  index,
                                ) {
                                  final history = reportsHistory[index];
                                  return DataRow(
                                    cells: [
                                      DataCell(Text('${index + 1}')),
                                      DataCell(
                                        SizedBox(
                                          width: 220,
                                          child: _CellText(
                                            history['address'] ?? 'N/A',
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        _CellText(
                                          history['station_code'] ?? 'N/A',
                                        ),
                                      ),

                                      DataCell(
                                        Chip(
                                          label: Text(
                                            history['status'] ?? 'N/A',
                                            style: const TextStyle(
                                              color: Colors.white,
                                            ),
                                          ),
                                          backgroundColor: Colors.green,
                                        ),
                                      ),
                                      DataCell(
                                        _CellText(
                                          history['fire_type'] ?? 'N/A',
                                        ),
                                      ),
                                      DataCell(
                                        _CellText(
                                          history['completed_by'] ?? 'N/A',
                                        ),
                                      ),
                                      DataCell(
                                        Text(
                                          _formatDateTime(
                                            history['date_inserted'],
                                          ),
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                      DataCell(
                                        IconButton(
                                          icon: const Icon(Icons.visibility),
                                          onPressed: () {},
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

      default:
        return const Expanded(child: Center(child: Text("Page not found")));
    }
  }

  // Helper function for user type colors
  Color _getUserTypeColor(String userType) {
    switch (userType.toUpperCase()) {
      case "SA":
        return Colors.purple;
      case "ADMIN":
        return Colors.blue;
      case "OFFICER":
        return Colors.green;
      case "FIREFIGHTER":
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  Widget _buildFilterChip(String label, IconData icon) {
    final isSelected = selectedFilter == label;
    Color chipColor;

    switch (label) {
      case "PENDING":
        chipColor = Colors.orange;
        break;
      case "ON_PROGRESS":
        chipColor = Colors.blue;
        break;
      case "RESOLVED":
        chipColor = Colors.green;
        break;
      default:
        chipColor = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: Material(
        color: isSelected ? chipColor : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () => setState(() => selectedFilter = label),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: 40, // Fixed height
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? chipColor : Colors.grey[300]!,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: isSelected ? Colors.white : chipColor,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isSelected ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIncidentCard(Map<String, dynamic> report) {
    final isMobile = MediaQuery.of(context).size.width < 768;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Status Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusColor(
                          report["status"],
                        ).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _getStatusColor(
                            report["status"],
                          ).withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getStatusIcon(report["status"]),
                            size: 12,
                            color: _getStatusColor(report["status"]),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            report["status"],
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _getStatusColor(report["status"]),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Incident ID
                    IconButton(
                      onPressed: () async {
                        final result = await ApiPhp(
                          tableName: "",
                        ).fetchReportImages(report["id"]);

                        showDialog(
                          context: context,
                          builder: (context) {
                            return StatefulBuilder(
                              builder: (context, setState) {
                                return AlertDialog(
                                  content: SizedBox(
                                    width: 300,
                                    height: 300,
                                    child: Stack(
                                      alignment: Alignment.topRight,
                                      children: [
                                        Image.network(
                                          result[0],
                                          fit: BoxFit.fill,
                                        ),
                                        Positioned(
                                          top: 0,
                                          right: 0,
                                          child: IconButton(
                                            icon: const Icon(Icons.close),
                                            onPressed: () {
                                              Navigator.of(context).pop();
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        );
                      },
                      icon: Icon(
                        Icons.image,
                        size: 25,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Location
                Row(
                  children: [
                    Icon(Icons.location_on, size: 16, color: Colors.grey[500]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        report["location"] ?? "No location",
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Address Details
                if (report["address_details"] != null &&
                    report["address_details"].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 24),
                    child: Text(
                      report["address_details"],
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Fire Details Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              border: Border.symmetric(
                horizontal: BorderSide(color: Colors.grey[200]!),
              ),
            ),
            child: isMobile
                ? _buildMobileFireDetails(report)
                : _buildDesktopFireDetails(report),
          ),

          // Footer with Assign Button
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Time Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 14,
                            color: Colors.grey[500],
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _formatDateTime(report["created_at"]),
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (report["phone"] != null &&
                          report["phone"].toString().isNotEmpty)
                        Row(
                          children: [
                            Icon(
                              Icons.phone,
                              size: 14,
                              color: Colors.grey[500],
                            ),
                            const SizedBox(width: 6),
                            Text(
                              report["phone"],
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),

                if (report["status"] != "FALSE_REPORT") ...[
                  ElevatedButton.icon(
                    onPressed: () => _handleFalseReport(context, report),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 244, 213, 9),
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    icon: const Icon(Icons.warning_amber, size: 18),
                    label: Text(
                      "False Report",
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: () => _showAssignDialog(report),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE31E24),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    icon: const Icon(Icons.person_add, size: 18),
                    label: Text(
                      "Assign",
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileFireDetails(Map<String, dynamic> report) {
    return Column(
      children: [
        _buildDetailRow("Fire Type", report["fire_type"]),
        const SizedBox(height: 8),
        _buildDetailRow("Fire Size", report["fire_size"]),
        const SizedBox(height: 8),
        _buildDetailRow("People in Danger", report["people_in_danger"]),
        const SizedBox(height: 8),
        _buildDetailRow("Caller Safe", report["caller_safe"]),
      ],
    );
  }

  Widget _buildDesktopFireDetails(Map<String, dynamic> report) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: _buildDetailRow("Fire Type", report["fire_type"])),
        Expanded(child: _buildDetailRow("Fire Size", report["fire_size"])),
        Expanded(
          child: _buildDetailRow(
            "People in Danger",
            report["people_in_danger"],
          ),
        ),
        Expanded(child: _buildDetailRow("Caller Safe", report["caller_safe"])),
      ],
    );
  }

  Widget _buildDetailRow(String label, dynamic value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[600]),
        ),
        const SizedBox(height: 4),
        Text(
          value?.toString() ?? "N/A",
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: _getValueColor(value),
          ),
        ),
      ],
    );
  }

  Color _getValueColor(dynamic value) {
    if (value == null) return Colors.grey;

    final strValue = value.toString().toUpperCase();
    if (strValue == "Y" || strValue == "YES") return Colors.green;
    if (strValue == "N" || strValue == "NO") return Colors.orange;
    if (strValue == "HIGH" || strValue == "LARGE") return Colors.red;
    if (strValue == "MEDIUM") return Colors.orange;
    if (strValue == "LOW" || strValue == "SMALL") return Colors.green;

    return Colors.black87;
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case "PENDING":
        return Colors.orange;
      case "ON_PROGRESS":
        return Colors.blue;
      case "RESOLVED":
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case "PENDING":
        return Icons.access_time;
      case "ON_PROGRESS":
        return Icons.fire_truck;
      case "RESOLVED":
        return Icons.check_circle;
      default:
        return Icons.info;
    }
  }

  String _formatDateTime(String dateTime) {
    try {
      final parsedDate = DateTime.parse(dateTime);
      return DateFormat('MMM dd, yyyy - hh:mm a').format(parsedDate);
    } catch (e) {
      return dateTime;
    }
  }

  void _showAssignDialog(Map<String, dynamic> report) async {
    showDialog(
      context: context,
      builder: (context) {
        String? bfpId;
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                padding: const EdgeInsets.all(24),
                width: MediaQuery.of(context).size.width > 600 ? 500 : 300,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Assign Personnel",
                          style: GoogleFonts.inter(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Incident #${report["id"]}",
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      report["location"] ?? "No location",
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Station Selection

                    // Personnel Selection
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Select Personnel",
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[300]!),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: bfpId,
                            hint: Text(
                              "Select firefighter...",
                              style: GoogleFonts.inter(color: Colors.grey[500]),
                            ),
                            underline: const SizedBox(),
                            items: bfpPersonnelData
                                .map<DropdownMenuItem<String>>((person) {
                                  return DropdownMenuItem<String>(
                                    value: person["id"]?.toString() ?? "",
                                    child: Text(
                                      person["user_name"] ?? "Unknown",
                                    ),
                                  );
                                })
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                bfpId = value!;
                              });

                              print("bfpId  $bfpId");
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(
                              "Cancel",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => assignPersonnel(report, bfpId),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE31E24),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(
                              "Assign",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _handleFalseReport(
    BuildContext context,
    Map<String, dynamic> report,
  ) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        final TextEditingController controller = TextEditingController();
        bool isEnabled = false;

        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return AlertDialog(
              title: const Text('Mark Report as False'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Report #${report["id"]}'),
                  if (report["location"] != null)
                    Text(
                      report["location"],
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: controller,
                    maxLines: 3,
                    onChanged: (value) {
                      dialogSetState(() {
                        isEnabled = value.trim().isNotEmpty;
                      });
                    },
                    decoration: const InputDecoration(
                      labelText: 'Reason',
                      hintText: 'Why is this report false?',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isEnabled
                      ? () => Navigator.pop(context, controller.text.trim())
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                  ),
                  child: const Text('Mark as False'),
                ),
              ],
            );
          },
        );
      },
    );

    // ===============================
    // HANDLE API CALL AFTER DIALOG
    // ===============================
    print("reason $reason");
    if (reason != null && reason.isNotEmpty) {
      try {
        final userData = await StorageData.getData("userData");

        final adminId = userData[0]["id"];

        final Map<String, dynamic> requestData = {
          "report_id": report["id"],
          "admin_id": adminId,
          "reason": reason,
        };

        final result =
            await ApiPhp(
              tableName: "false_reports",
              parameters: requestData,
            ).insert(
              subUrl: "https://luvpark.ph/luvtest/bfp_false_report.php",
              jsonParam: jsonEncode(requestData),
            );

        if (result["success"] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result["message"] ?? 'Report marked as false'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
          _fetchReports();
        } else {
          throw Exception(
            result["message"] ?? 'Failed to mark as false report',
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}

class _HeaderText extends StatelessWidget {
  final String text;
  const _HeaderText(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
    );
  }
}

class _CellText extends StatelessWidget {
  final String? text;
  const _CellText(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text ?? 'N/A',
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 13),
    );
  }
}
