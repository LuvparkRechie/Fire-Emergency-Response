import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/material.dart';
import 'package:hnhs_emergency_response/api/api_key.dart';
import 'package:hnhs_emergency_response/custom/storage_data.dart';
import 'package:hnhs_emergency_response/main.dart';
import 'package:hnhs_emergency_response/pages/admin_page_chrome/admin_page.dart';
import 'package:hnhs_emergency_response/pages/bfp_personnel_screen/bfp_personnel_screen.dart';
import 'package:hnhs_emergency_response/pages/dashboard.dart';
import 'package:hnhs_emergency_response/pages/registration.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  bool _isLoading = false;
  bool _isPinScreen = false;
  final _formKey = GlobalKey<FormState>();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _scaleAnimation;

  // Modern color scheme
  final Color _primaryColor = Color(0xFFE63946); // Emergency red
  final Color _accentColor = Color(0xFF1D3557); // Dark blue
  final Color _lightColor = Color(0xFFF8F9FA); // Light background
  final Color _successColor = Color(0xFF2E7D32); // Success green
  final Color _surfaceColor = Colors.white;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      duration: Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<double>(begin: 30, end: 0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _phoneController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_phoneController.text.isEmpty || _pinController.text.isEmpty) {
      _showErrorDialog('Please enter phone number and PIN');
      return;
    }

    if (_pinController.text.length != 4) {
      _showErrorDialog('PIN must be 4 digits');
      return;
    }

    setState(() => _isLoading = true);

    // Simulate loading animation
    await Future.delayed(Duration(milliseconds: 500));

    Map<String, dynamic> param = {
      "phone": _phoneController.text,
      "pin_code": _pinController.text,
    };

    final result = await ApiPhp(tableName: "users", whereClause: param)
        .selectColumns([
          "id",
          "phone",
          "role",
          "user_type",
          "is_bfp",
          "station_code",
        ]);

    setState(() => _isLoading = false);

    if (!result["success"]) {
      _showErrorDialog(result["message"]);
      return;
    }

    List userData = result["data"];

    if (userData.isEmpty) {
      _showErrorDialog("Invalid credentials");
      _pinController.clear();
      return;
    }
    print("asfdfa  userData: $userData");

    if (userData[0]["is_bfp"] == 'Y') {
      await AndroidAlarmManager.cancel(0);
      print("Starting background service...");
      startBackgroundService(userData[0]["id"].toString());
    }

    StorageData.saveData("userData", jsonEncode(userData));

    // Success animation before navigation
    await _playSuccessAnimation();

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => userData[0]["user_type"] == "SA"
            ? BFPAdminDashboard()
            : userData[0]["is_bfp"] == "Y"
            ? BfpIdleScreen(
                bfpId: userData[0]["id"],
                stationCode: userData[0]["station_code"],
              )
            : const HomePage(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.9, end: 1).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
              child: child,
            ),
          );
        },
        transitionDuration: Duration(milliseconds: 500),
      ),
    );
  }

  void startBackgroundService(String userId) async {
    if (Platform.isAndroid) {
      await AndroidAlarmManager.initialize();

      await AndroidAlarmManager.periodic(
        const Duration(seconds: 5),
        0, // alarm ID (must be unique)
        backgroundFunc,
        params: {'userId': userId},
        exact: true,
        wakeup: true,
      );
    }
  }

  Future<void> _playSuccessAnimation() async {
    // Simple success feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Text('Login successful!', style: TextStyle(color: Colors.white)),
          ],
        ),
        backgroundColor: _successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    await Future.delayed(Duration(milliseconds: 800));
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, color: _primaryColor, size: 48),
              SizedBox(height: 20),
              Text(
                'Login Failed',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: _accentColor,
                ),
              ),
              SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
              SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    'Try Again',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPinScreen() {
    if (_phoneController.text.isEmpty) {
      _showErrorDialog('Please enter phone number');
      return;
    }

    _animationController.reverse().then((_) {
      setState(() {
        _isPinScreen = true;
      });
      _animationController.forward();
    });
  }

  void _showPhoneScreen() {
    _animationController.reverse().then((_) {
      setState(() {
        _isPinScreen = false;
      });
      _animationController.forward();
    });
  }

  Widget _buildPhoneScreen() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: Transform.translate(
            offset: Offset(0, _slideAnimation.value),
            child: child,
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Welcome Back',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: _accentColor,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Enter your phone number to continue',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          SizedBox(height: 40),

          // Phone Input
          Container(
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: TextFormField(
              controller: _phoneController,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: _accentColor,
              ),
              decoration: InputDecoration(
                hintText: '09XX XXX XXXX',
                hintStyle: TextStyle(color: Colors.grey[400]),

                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
              ),
              keyboardType: TextInputType.phone,
              maxLength: 11,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _showPinScreen(),
            ),
          ),
          SizedBox(height: 30),

          // Continue Button
          _ContinueButton(
            onPressed: _showPinScreen,
            text: 'Continue to PIN',
            isLoading: false,
          ),
          SizedBox(height: 30),

          // Register Link
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('New user? ', style: TextStyle(color: Colors.grey[600])),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const RegistrationScreen(),
                    ),
                  );
                },
                child: Text(
                  'Create Account',
                  style: TextStyle(
                    color: _accentColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPinScreen() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: Transform.translate(
            offset: Offset(0, _slideAnimation.value),
            child: child,
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Back Button and Header
          Row(
            children: [
              GestureDetector(
                onTap: _showPhoneScreen,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _lightColor,
                  ),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: _accentColor,
                    size: 18,
                  ),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Verifying',
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                    Text(
                      _phoneController.text,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: _accentColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 40),

          // Security Icon
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _primaryColor.withOpacity(0.1),
            ),
            child: Icon(
              Icons.lock_person_rounded,
              color: _primaryColor,
              size: 40,
            ),
          ),
          SizedBox(height: 20),

          Text(
            'Enter 4-Digit PIN',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: _accentColor,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'For security verification',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          SizedBox(height: 40),

          // PIN Input Field
          _PinInputField(
            controller: _pinController,
            onCompleted: (pin) {
              if (pin.length == 4) {
                _handleLogin();
              }
            },
          ),
          SizedBox(height: 20),

          // PIN Length Indicator
          Text(
            '${_pinController.text.length}/6 digits',
            style: TextStyle(
              color: _pinController.text.length == 6
                  ? _successColor
                  : Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 30),

          // Login Button
          _ContinueButton(
            onPressed: _handleLogin,
            text: 'Verify & Sign In',
            isLoading: _isLoading,
          ),
          SizedBox(height: 20),

          // Forgot PIN
          TextButton(
            onPressed: () {
              _showErrorDialog('Contact administrator to reset your PIN');
            },
            child: Text(
              'Forgot PIN?',
              style: TextStyle(
                color: _primaryColor,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 768;

    return Scaffold(
      backgroundColor: _lightColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(isDesktop ? 40 : 24),
              child: AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _scaleAnimation.value,
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth: isDesktop ? 500 : double.infinity,
                      ),
                      child: Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        color: _surfaceColor,
                        child: Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Logo and Title
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [_primaryColor, _accentColor],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _primaryColor.withOpacity(0.3),
                                      blurRadius: 15,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Icon(
                                    Icons.security_rounded,
                                    color: Colors.white,
                                    size: 40,
                                  ),
                                ),
                              ),
                              SizedBox(height: 24),
                              Text(
                                'HNHS Emergency',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: _accentColor,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Response System',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 40),

                              // Main Content
                              AnimatedSwitcher(
                                duration: Duration(milliseconds: 300),
                                child: _isPinScreen
                                    ? _buildPinScreen()
                                    : _buildPhoneScreen(),
                              ),

                              SizedBox(height: 30),
                              Divider(color: Colors.grey[200]),
                              SizedBox(height: 20),

                              // Footer
                              Text(
                                'Emergency Contact: Call 911',
                                style: TextStyle(
                                  color: _primaryColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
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
          ),
        ),
      ),
    );
  }
}

class _ContinueButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String text;
  final bool isLoading;

  const _ContinueButton({
    required this.onPressed,
    required this.text,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Color(0xFFE63946),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          elevation: 0,
          padding: EdgeInsets.zero,
        ),
        child: isLoading
            ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    text,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(width: 10),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ],
              ),
      ),
    );
  }
}

class _PinInputField extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onCompleted;

  const _PinInputField({required this.controller, this.onCompleted});

  @override
  State<_PinInputField> createState() => _PinInputFieldState();
}

class _PinInputFieldState extends State<_PinInputField> {
  late List<FocusNode> _focusNodes;
  late List<TextEditingController> _digitControllers;

  @override
  void initState() {
    super.initState();
    _focusNodes = List.generate(4, (index) => FocusNode());
    _digitControllers = List.generate(4, (index) => TextEditingController());

    widget.controller.addListener(_updateFromMainController);
  }

  @override
  void dispose() {
    for (var node in _focusNodes) node.dispose();
    for (var controller in _digitControllers) controller.dispose();
    widget.controller.removeListener(_updateFromMainController);
    super.dispose();
  }

  void _updateFromMainController() {
    String value = widget.controller.text;
    for (int i = 0; i < 4; i++) {
      if (i < value.length) {
        _digitControllers[i].text = value[i];
      } else {
        _digitControllers[i].clear();
      }
    }
  }

  void _handleDigitInput(int index, String text) {
    if (text.isEmpty) {
      // Backspace
      if (index > 0) {
        _focusNodes[index - 1].requestFocus();
        String current = widget.controller.text;
        if (current.isNotEmpty) {
          widget.controller.text = current.substring(0, current.length - 1);
        }
      }
    } else {
      // Digit entered
      String current = widget.controller.text;
      if (current.length > index) {
        // Replace
        widget.controller.text =
            current.substring(0, index) + text + current.substring(index + 1);
      } else {
        // Add
        widget.controller.text = current + text;
      }

      if (index < 3) {
        _focusNodes[index + 1].requestFocus();
      }
    }

    if (widget.controller.text.length == 4) {
      widget.onCompleted?.call(widget.controller.text);
    }
  }

  Widget _buildPinBox(int index) {
    final hasValue = index < widget.controller.text.length;
    final isFocused = _focusNodes[index].hasFocus;

    return Expanded(
      child: Container(
        height: 60,
        margin: EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: hasValue
              ? Color(0xFF1D3557).withOpacity(0.1)
              : Colors.grey[100],
          border: Border.all(
            color: isFocused
                ? Color.fromARGB(255, 230, 57, 70)
                : Colors.grey.shade300,
            width: isFocused ? 2 : 1.5,
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: Color(0xFFE63946).withOpacity(0.2),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ]
              : [],
        ),
        child: Center(
          child: TextField(
            controller: _digitControllers[index],
            focusNode: _focusNodes[index],
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1D3557),
              letterSpacing: 0,
            ),
            keyboardType: TextInputType.number,
            maxLength: 1,
            decoration: InputDecoration(
              counterText: '',
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: '•',
              hintStyle: TextStyle(fontSize: 24, color: Colors.grey[400]),
            ),
            onChanged: (value) => _handleDigitInput(index, value),
            showCursor: false,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(4, (index) => _buildPinBox(index)),
        ),
        SizedBox(height: 10),
      ],
    );
  }
}
