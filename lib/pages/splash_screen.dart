import 'package:flutter/material.dart';
import 'package:hnhs_emergency_response/pages/admin_page_chrome/admin_page.dart';
import 'package:hnhs_emergency_response/pages/bfp_personnel_screen/bfp_personnel_screen.dart';
import 'package:hnhs_emergency_response/pages/dashboard.dart';
import 'package:hnhs_emergency_response/pages/login_screen.dart';
import 'package:lottie/lottie.dart';

import '../app_theme/app_colors.dart';
import '../custom/storage_data.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..forward();

    initializeScreen();
  }

  void initializeScreen() async {
    final userData = await StorageData.getData("userData");

    Future.delayed(const Duration(seconds: 3), () {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => userData == null
              ? LoginScreen()
              : userData[0]["user_type"] == "SA"
              ? BFPAdminDashboard()
              : userData[0]["is_bfp"] == "Y"
              ? BfpIdleScreen(
                  bfpId: userData[0]["id"],
                  stationCode: userData[0]["station_code"],
                )
              : const HomePage(),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 600),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Heart Animation
            Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryRed.withOpacity(0.1),
              ),
              child: Center(
                child: Lottie.asset(
                  'assets/heartbeat.json',
                  width: 160,
                  height: 160,
                  fit: BoxFit.contain,
                ),
              ),
            ),

            const SizedBox(height: 40),

            // App Name
            Text(
              'HNHS',
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w900,
                color: AppColors.primaryRed,
                letterSpacing: 2,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'EMERGENCY APP',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                letterSpacing: 4,
              ),
            ),

            const SizedBox(height: 80),

            // Loading Indicator
            SizedBox(
              width: 50,
              height: 50,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation(AppColors.primaryRed),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
