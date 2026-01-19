import 'package:flutter/material.dart';
import 'package:hnhs_emergency_response/api/api_key.dart';

import '../app_theme/app_colors.dart';
import '../custom/animated_button.dart';
import '../custom/custom_textfield.dart';
import 'login_screen.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _slideAnimation;

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();
  final Color _primaryColor = Color(0xFFE31E24); // BFP Red
  final Color _secondaryColor = Color(0xFF1D3557); // Navy Blue
  final Color _accentColor = Color(0xFFF8B400); // Gold
  final Color _backgroundColor = Color(0xFFF8FAFD);
  final Color _surfaceColor = Colors.white;
  bool _isLoading = false;
  bool _obscurePin = true;
  bool _obscureConfirmPin = true;
  bool _acceptTerms = false;
  bool _showSuccess = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeInOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.8, curve: Curves.easeOutBack),
      ),
    );

    _slideAnimation = Tween<double>(begin: 30.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    Future.delayed(const Duration(milliseconds: 300), () {
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _usernameController.dispose();
    _mobileController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _handleRegistration() async {
    // Validation
    if (_usernameController.text.isEmpty ||
        _mobileController.text.isEmpty ||
        _pinController.text.isEmpty ||
        _confirmPinController.text.isEmpty) {
      _showSnackBar('Please fill all fields');
      return;
    }

    if (_pinController.text != _confirmPinController.text) {
      _showSnackBar('PINs do not match');
      return;
    }

    if (!_acceptTerms) {
      _showSnackBar('Please accept terms & conditions');
      return;
    }

    if (_mobileController.text.length < 10) {
      _showSnackBar('Please enter valid mobile number');
      return;
    }

    // PIN validation (typically 4-6 digits)
    if (_pinController.text.length < 4) {
      _showSnackBar('PIN must be at least 4 digits');
      return;
    }

    if (!RegExp(r'^[0-9]+$').hasMatch(_pinController.text)) {
      _showSnackBar('PIN must contain only numbers');
      return;
    }

    setState(() => _isLoading = true);

    // // Navigate to login or home screen
    // Navigator.pushReplacement(
    //   context,
    //   MaterialPageRoute(builder: (context) => const LoginScreen()),
    // );

    final Map<String, dynamic> reportData = {
      "user_name": _usernameController.text,
      "phone": _mobileController.text,
      "pin_code": _pinController.text,
      "is_bfp": "N",
      "user_type": "CIV",
    };

    final result = await ApiPhp(
      tableName: "users",
      parameters: reportData,
    ).insert();

    setState(() => _isLoading = false);

    if (result["success"] == false) {
      _showErrorDialog(
        result["message"] ?? "An error occurred during registration.",
      );
      return;
    }

    // Show success animation
    _showSuccessAnimation();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.primaryRed,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      body: _showSuccess
          ? _buildSuccessScreen()
          : SafeArea(
              bottom: false,
              child: Stack(
                children: [
                  // Background Decoration
                  Positioned(
                    top: -100,
                    right: -100,
                    child: Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.primaryRed.withOpacity(0.05),
                            Colors.transparent,
                          ],
                          stops: const [0.1, 0.9],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -150,
                    left: -100,
                    child: Container(
                      width: 350,
                      height: 350,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.primaryRed.withOpacity(0.03),
                            Colors.transparent,
                          ],
                          stops: const [0.1, 0.9],
                        ),
                      ),
                    ),
                  ),

                  Column(
                    children: [
                      // Fixed Header Section
                      Container(
                        height: 180,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Back Button
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.pureWhite,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.08),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.arrow_back_rounded,
                                    color: AppColors.textPrimary,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 10),

                            // Title
                            AnimatedBuilder(
                              animation: _controller,
                              builder: (context, child) {
                                return Transform.translate(
                                  offset: Offset(0, _slideAnimation.value),
                                  child: Opacity(
                                    opacity: _opacityAnimation.value,
                                    child: Column(
                                      children: [
                                        Text(
                                          'Create Account',
                                          style: AppTextStyles.displaySmall
                                              .copyWith(
                                                color: AppColors.textPrimary,
                                                fontSize: 32,
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Join our safety community',
                                          style: AppTextStyles.bodyMedium
                                              .copyWith(
                                                color: AppColors.textSecondary,
                                                fontSize: 15,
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

                      // Scrollable Form Section
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: AnimatedBuilder(
                            animation: _controller,
                            builder: (context, child) {
                              return Transform.translate(
                                offset: Offset(0, _slideAnimation.value * 0.5),
                                child: Opacity(
                                  opacity: _opacityAnimation.value,
                                  child: Transform.scale(
                                    scale: _scaleAnimation.value,
                                    child: Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: AppColors.pureWhite,
                                        borderRadius: const BorderRadius.only(
                                          topLeft: Radius.circular(40),
                                          topRight: Radius.circular(40),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                              0.1,
                                            ),
                                            blurRadius: 40,
                                            spreadRadius: -10,
                                            offset: const Offset(0, -20),
                                          ),
                                        ],
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          left: 30,
                                          right: 30,
                                          top: 40,
                                          bottom: 30, // Reduced bottom padding
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            // Form Fields with Staggered Animation
                                            _buildAnimatedFormField(
                                              delay: 0,
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Username',
                                                    style: TextStyle(
                                                      color:
                                                          AppColors.textPrimary,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  CustomTextField(
                                                    controller:
                                                        _usernameController,
                                                    hintText:
                                                        'Enter your username',
                                                    prefixIcon:
                                                        Icons.person_rounded,
                                                    backgroundColor:
                                                        AppColors.surfaceWhite,
                                                  ),
                                                ],
                                              ),
                                            ),

                                            const SizedBox(height: 20),

                                            _buildAnimatedFormField(
                                              delay: 1,
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Mobile Number',
                                                    style: TextStyle(
                                                      color:
                                                          AppColors.textPrimary,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  CustomTextField(
                                                    maxLength: 11,
                                                    controller:
                                                        _mobileController,
                                                    hintText:
                                                        'Enter your mobile number',
                                                    prefixIcon:
                                                        Icons.phone_rounded,
                                                    keyboardType:
                                                        TextInputType.phone,
                                                    backgroundColor:
                                                        AppColors.surfaceWhite,
                                                  ),
                                                ],
                                              ),
                                            ),

                                            const SizedBox(height: 20),

                                            _buildAnimatedFormField(
                                              delay: 2,
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'PIN',
                                                    style: TextStyle(
                                                      color:
                                                          AppColors.textPrimary,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  CustomTextField(
                                                    controller: _pinController,
                                                    hintText:
                                                        'Create a 4-6 digit PIN',
                                                    prefixIcon:
                                                        Icons.lock_rounded,
                                                    obscureText: _obscurePin,
                                                    keyboardType:
                                                        TextInputType.number,
                                                    backgroundColor:
                                                        AppColors.surfaceWhite,
                                                    suffixIcon: IconButton(
                                                      onPressed: () {
                                                        setState(() {
                                                          _obscurePin =
                                                              !_obscurePin;
                                                        });
                                                      },
                                                      icon: Icon(
                                                        _obscurePin
                                                            ? Icons
                                                                  .visibility_off_rounded
                                                            : Icons
                                                                  .visibility_rounded,
                                                        color: AppColors
                                                            .textSecondary,
                                                        size: 20,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),

                                            const SizedBox(height: 20),

                                            _buildAnimatedFormField(
                                              delay: 3,
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Confirm PIN',
                                                    style: TextStyle(
                                                      color:
                                                          AppColors.textPrimary,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  CustomTextField(
                                                    controller:
                                                        _confirmPinController,
                                                    hintText:
                                                        'Re-enter your PIN',
                                                    prefixIcon: Icons
                                                        .lock_reset_rounded,
                                                    obscureText:
                                                        _obscureConfirmPin,
                                                    keyboardType:
                                                        TextInputType.number,
                                                    backgroundColor:
                                                        AppColors.surfaceWhite,
                                                    suffixIcon: IconButton(
                                                      onPressed: () {
                                                        setState(() {
                                                          _obscureConfirmPin =
                                                              !_obscureConfirmPin;
                                                        });
                                                      },
                                                      icon: Icon(
                                                        _obscureConfirmPin
                                                            ? Icons
                                                                  .visibility_off_rounded
                                                            : Icons
                                                                  .visibility_rounded,
                                                        color: AppColors
                                                            .textSecondary,
                                                        size: 20,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),

                                            const SizedBox(height: 24),

                                            // Terms & Conditions
                                            AnimatedBuilder(
                                              animation: _controller,
                                              builder: (context, child) {
                                                return FadeTransition(
                                                  opacity:
                                                      Tween<double>(
                                                        begin: 0.0,
                                                        end: 1.0,
                                                      ).animate(
                                                        CurvedAnimation(
                                                          parent: _controller,
                                                          curve: const Interval(
                                                            0.6,
                                                            1.0,
                                                            curve: Curves
                                                                .easeInOut,
                                                          ),
                                                        ),
                                                      ),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 12,
                                                          vertical: 14,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors
                                                          .surfaceWhite,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            16,
                                                          ),
                                                      border: Border.all(
                                                        color: AppColors
                                                            .borderColor,
                                                        width: 1,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      children: [
                                                        GestureDetector(
                                                          onTap: () {
                                                            setState(() {
                                                              _acceptTerms =
                                                                  !_acceptTerms;
                                                            });
                                                          },
                                                          child: Container(
                                                            width: 24,
                                                            height: 24,
                                                            decoration: BoxDecoration(
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    6,
                                                                  ),
                                                              border: Border.all(
                                                                color:
                                                                    _acceptTerms
                                                                    ? AppColors
                                                                          .primaryRed
                                                                    : AppColors
                                                                          .borderColor,
                                                                width: 2,
                                                              ),
                                                              color:
                                                                  _acceptTerms
                                                                  ? const Color.fromARGB(
                                                                      255,
                                                                      26,
                                                                      17,
                                                                      17,
                                                                    )
                                                                  : Colors
                                                                        .transparent,
                                                            ),
                                                            child: _acceptTerms
                                                                ? const Icon(
                                                                    Icons
                                                                        .check_rounded,
                                                                    color: Colors
                                                                        .white,
                                                                    size: 16,
                                                                  )
                                                                : null,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 16,
                                                        ),
                                                        Expanded(
                                                          child: GestureDetector(
                                                            onTap: () {
                                                              setState(() {
                                                                _acceptTerms =
                                                                    !_acceptTerms;
                                                              });
                                                            },
                                                            child: RichText(
                                                              text: TextSpan(
                                                                children: [
                                                                  TextSpan(
                                                                    text:
                                                                        'I agree to the ',
                                                                    style: TextStyle(
                                                                      color: AppColors
                                                                          .textSecondary,
                                                                      fontSize:
                                                                          14,
                                                                    ),
                                                                  ),
                                                                  TextSpan(
                                                                    text:
                                                                        'Terms & Conditions',
                                                                    style: TextStyle(
                                                                      color: AppColors
                                                                          .primaryRed,
                                                                      fontSize:
                                                                          14,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                    ),
                                                                  ),
                                                                  TextSpan(
                                                                    text:
                                                                        ' and ',
                                                                    style: TextStyle(
                                                                      color: AppColors
                                                                          .textSecondary,
                                                                      fontSize:
                                                                          14,
                                                                    ),
                                                                  ),
                                                                  TextSpan(
                                                                    text:
                                                                        'Privacy Policy',
                                                                    style: TextStyle(
                                                                      color: AppColors
                                                                          .primaryRed,
                                                                      fontSize:
                                                                          14,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),

                                            const SizedBox(height: 32),

                                            // Register Button
                                            AnimatedButton(
                                              onPressed: _handleRegistration,
                                              isLoading: _isLoading,
                                              text: 'CREATE ACCOUNT',
                                              backgroundColor:
                                                  AppColors.primaryRed,
                                            ),

                                            const SizedBox(height: 24),

                                            // Login Link
                                            Center(
                                              child: GestureDetector(
                                                onTap: () {
                                                  Navigator.pushReplacement(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (context) =>
                                                          const LoginScreen(),
                                                    ),
                                                  );
                                                },
                                                child: RichText(
                                                  text: TextSpan(
                                                    children: [
                                                      TextSpan(
                                                        text:
                                                            'Already have an account? ',
                                                        style: TextStyle(
                                                          color: AppColors
                                                              .textSecondary,
                                                          fontSize: 14,
                                                        ),
                                                      ),
                                                      TextSpan(
                                                        text: 'Sign In',
                                                        style: TextStyle(
                                                          color: AppColors
                                                              .primaryRed,
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildAnimatedFormField({required int delay, required Widget child}) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, childWidget) {
        final animationValue = _controller.value;
        final delayValue = delay * 0.1;
        final opacityValue = (animationValue - delayValue).clamp(0.0, 1.0);
        final translateValue =
            (1 - (animationValue - delayValue).clamp(0.0, 1.0)) * 20;

        return Opacity(
          opacity: opacityValue,
          child: Transform.translate(
            offset: Offset(0, translateValue),
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }

  Widget _buildSuccessScreen() {
    return Container(
      color: _backgroundColor,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green, Color(0xFF2E7D32)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withOpacity(0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Icon(Icons.check_rounded, color: Colors.white, size: 60),
            ),
            SizedBox(height: 32),
            Text(
              'Registration Successful!',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: _secondaryColor,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Registered successfully.\nYou can now login using your PIN.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
            SizedBox(height: 48),
            CircularProgressIndicator(color: _primaryColor),
          ],
        ),
      ),
    );
  }

  void _showSuccessAnimation() {
    Future.delayed(Duration(milliseconds: 1500), () {
      Navigator.pop(context, true);
    });
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        child: Container(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFE31E24), Colors.red.shade700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.error_outline, color: Colors.white, size: 40),
              ),
              const SizedBox(height: 24),
              Text(
                'Registration Failed',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1D3557),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFFE31E24),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Try Again',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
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
}
