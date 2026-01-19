import 'package:flutter/material.dart';
import 'package:hnhs_emergency_response/api/api_key.dart';

import '../../custom/storage_data.dart';

class BfpRegistrationScreen extends StatefulWidget {
  const BfpRegistrationScreen({super.key});

  @override
  State<BfpRegistrationScreen> createState() => _BfpRegistrationScreenState();
}

class _BfpRegistrationScreenState extends State<BfpRegistrationScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _userName = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _pin = TextEditingController();

  bool _loading = false;
  bool _showSuccess = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  List<FocusNode> _pinFocusNodes = [];
  List<TextEditingController> _pinDigitControllers = [];

  // Modern color scheme
  final Color _primaryColor = Color(0xFFE31E24); // BFP Red
  final Color _secondaryColor = Color(0xFF1D3557); // Navy Blue
  final Color _accentColor = Color(0xFFF8B400); // Gold
  final Color _backgroundColor = Color(0xFFF8FAFD);
  final Color _surfaceColor = Colors.white;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    // Initialize PIN digit controllers and focus nodes
    for (int i = 0; i < 4; i++) {
      _pinFocusNodes.add(FocusNode());
      _pinDigitControllers.add(TextEditingController());
    }

    // Update main PIN controller when digits change
    for (int i = 0; i < 4; i++) {
      _pinDigitControllers[i].addListener(() {
        _updatePinFromDigits();
      });
    }

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _userName.dispose();
    _phone.dispose();
    _pin.dispose();
    for (var node in _pinFocusNodes) node.dispose();
    for (var controller in _pinDigitControllers) controller.dispose();
    super.dispose();
  }

  void _updatePinFromDigits() {
    String pin = '';
    for (int i = 0; i < 4; i++) {
      pin += _pinDigitControllers[i].text;
    }
    _pin.text = pin;
  }

  void _handlePinDigitInput(int index, String value) {
    if (value.isNotEmpty) {
      if (index < 3) {
        _pinFocusNodes[index + 1].requestFocus();
      } else {
        // Last digit entered, unfocus
        _pinFocusNodes[index].unfocus();
      }
    } else if (value.isEmpty && index > 0) {
      // Backspace pressed
      _pinFocusNodes[index - 1].requestFocus();
    }
  }

  Future<void> _registerPersonnel() async {
    if (!_formKey.currentState!.validate()) return;

    if (_pin.text.length != 4) {
      _showErrorDialog('PIN must be exactly 4 digits');
      return;
    }

    setState(() => _loading = true);

    final adminData = await StorageData.getData("userData");
    final Map<String, dynamic> reportData = {
      "user_name": _userName.text,
      "phone": _phone.text,
      "pin_code": _pin.text,
      "is_bfp": "Y",
      "user_type": "BP",
      "station_code": adminData[0]["station_code"],
    };

    final result = await ApiPhp(
      tableName: "users",
      parameters: reportData,
    ).insert();

    setState(() => _loading = false);

    if (result["success"] == false) {
      _showErrorDialog(
        result["message"] ?? "An error occurred during registration.",
      );
      return;
    }

    // Show success animation
    _showSuccessAnimation();
  }

  void _showSuccessAnimation() {
    setState(() => _showSuccess = true);

    Future.delayed(Duration(milliseconds: 1500), () {
      Navigator.pop(context, true);
    });
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: _surfaceColor,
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
                    colors: [_primaryColor, Colors.red.shade700],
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
                  color: _secondaryColor,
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
                    backgroundColor: _primaryColor,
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

  Widget _buildPinField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Security PIN (4 digits)',
              style: TextStyle(
                color: _secondaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            SizedBox(width: 8),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: _primaryColor.withOpacity(0.3)),
              ),
              child: Text(
                'For Login',
                style: TextStyle(
                  color: _primaryColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // PIN digit boxes
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(4, (index) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: _pinDigitControllers[index].text.isNotEmpty
                      ? _primaryColor.withOpacity(0.1)
                      : _backgroundColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _pinFocusNodes[index].hasFocus
                        ? _primaryColor
                        : Colors.grey.shade300,
                    width: _pinFocusNodes[index].hasFocus ? 2 : 1.5,
                  ),
                  boxShadow: _pinFocusNodes[index].hasFocus
                      ? [
                          BoxShadow(
                            color: _primaryColor.withOpacity(0.2),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ]
                      : [],
                ),
                child: Center(
                  child: TextField(
                    controller: _pinDigitControllers[index],
                    focusNode: _pinFocusNodes[index],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: _secondaryColor,
                      letterSpacing: 0,
                    ),
                    keyboardType: TextInputType.number,
                    maxLength: 1,
                    decoration: InputDecoration(
                      counterText: '',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintText: '•',
                      hintStyle: TextStyle(
                        fontSize: 28,
                        color: Colors.grey.shade400,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    onChanged: (value) => _handlePinDigitInput(index, value),
                    showCursor: false,
                  ),
                ),
              ),
            );
          }),
        ),
        SizedBox(height: 12),

        // PIN status
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: Colors.grey.shade600,
              size: 16,
            ),
            SizedBox(width: 6),
            Text(
              '4-digit numeric PIN for secure login',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFormField({
    required String label,
    required TextEditingController controller,
    String? Function(String?)? validator,
    required String hintText,
    TextInputType? keyboardType,
    required IconData prefixIcon,
    bool required = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: _secondaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            if (required) ...[
              SizedBox(width: 4),
              Text(
                '*',
                style: TextStyle(
                  color: _primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            style: TextStyle(
              color: _secondaryColor,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(color: Colors.grey.shade400),
              filled: true,
              fillColor: _surfaceColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: _primaryColor, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 18,
              ),
              prefixIcon: Container(
                width: 50,
                alignment: Alignment.center,
                child: Icon(prefixIcon, color: _primaryColor, size: 22),
              ),
            ),
            validator: validator,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 1024;
    final isTablet = MediaQuery.of(context).size.width >= 768;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: _showSuccess
          ? _buildSuccessScreen()
          : SafeArea(
              child: AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return Opacity(
                    opacity: _fadeAnimation.value,
                    child: Transform.scale(
                      scale: _scaleAnimation.value,
                      child: child,
                    ),
                  );
                },
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // Header
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [_primaryColor, Color(0xFFC62828)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: () => Navigator.pop(context),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.arrow_back_ios_new_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Register BFP Personnel',
                                        style: TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'Add new firefighter/officer to the system',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.white.withOpacity(0.9),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.local_fire_department,
                                    color: Colors.white,
                                    size: 30,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Main Content
                      Container(
                        constraints: BoxConstraints(
                          maxWidth: isDesktop ? 900 : 700,
                        ),
                        padding: EdgeInsets.all(isDesktop ? 40 : 24),
                        child: Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          color: _surfaceColor,
                          child: Padding(
                            padding: EdgeInsets.all(isDesktop ? 40 : 32),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Form Title
                                Container(
                                  padding: EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: _primaryColor.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _primaryColor.withOpacity(0.2),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: _primaryColor,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.person_add_alt_1_rounded,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ),
                                      SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'BFP Personnel Information',
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w700,
                                                color: _secondaryColor,
                                              ),
                                            ),
                                            SizedBox(height: 4),
                                            Text(
                                              'Fill in the details below to register new personnel',
                                              style: TextStyle(
                                                color: Colors.grey.shade600,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 32),

                                Form(
                                  key: _formKey,
                                  child: Column(
                                    children: [
                                      if (isTablet)
                                        // Grid layout for tablet+ screens
                                        GridView.count(
                                          shrinkWrap: true,
                                          physics:
                                              NeverScrollableScrollPhysics(),
                                          crossAxisCount: 2,
                                          crossAxisSpacing: 10,
                                          mainAxisSpacing: 24,
                                          childAspectRatio: 3.5,
                                          children: [
                                            _buildFormField(
                                              label: 'Username',
                                              controller: _userName,
                                              validator: (v) => v!.isEmpty
                                                  ? 'Required'
                                                  : null,
                                              hintText: 'Enter full name',
                                              prefixIcon:
                                                  Icons.person_outline_rounded,
                                            ),
                                            _buildFormField(
                                              label: 'Phone Number',
                                              controller: _phone,
                                              keyboardType: TextInputType.phone,
                                              validator: (v) {
                                                if (v!.isEmpty) {
                                                  return 'Required';
                                                }
                                                if (!RegExp(
                                                  r'^09\d{9}$',
                                                ).hasMatch(v)) {
                                                  return 'Invalid format (09XXXXXXXXX)';
                                                }
                                                return null;
                                              },
                                              hintText: '09XXXXXXXXX',
                                              prefixIcon:
                                                  Icons.phone_android_rounded,
                                            ),
                                          ],
                                        )
                                      else
                                        // Column layout for mobile
                                        Column(
                                          children: [
                                            _buildFormField(
                                              label: 'Username',
                                              controller: _userName,
                                              validator: (v) => v!.isEmpty
                                                  ? 'Required'
                                                  : null,
                                              hintText: 'Enter full name',
                                              prefixIcon:
                                                  Icons.person_outline_rounded,
                                            ),
                                            SizedBox(height: 24),
                                            _buildFormField(
                                              label: 'Phone Number',
                                              controller: _phone,
                                              keyboardType: TextInputType.phone,
                                              validator: (v) {
                                                if (v!.isEmpty)
                                                  return 'Required';
                                                if (!RegExp(
                                                  r'^09\d{9}$',
                                                ).hasMatch(v)) {
                                                  return 'Invalid format (09XXXXXXXXX)';
                                                }
                                                return null;
                                              },
                                              hintText: '09XXXXXXXXX',
                                              prefixIcon:
                                                  Icons.phone_android_rounded,
                                            ),
                                          ],
                                        ),

                                      SizedBox(height: 32),

                                      // PIN Field (full width)
                                      _buildPinField(),

                                      SizedBox(height: 40),

                                      // User Type Badge
                                      Container(
                                        padding: EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              _primaryColor.withOpacity(0.1),
                                              _secondaryColor.withOpacity(0.05),
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: _primaryColor.withOpacity(
                                              0.2,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: _primaryColor,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Icon(
                                                Icons
                                                    .local_fire_department_rounded,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                            ),
                                            SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'BFP Personnel Account',
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: _secondaryColor,
                                                    ),
                                                  ),
                                                  SizedBox(height: 2),
                                                  Text(
                                                    'Full system access with firefighting permissions',
                                                    style: TextStyle(
                                                      color:
                                                          Colors.grey.shade600,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: _primaryColor,
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                'FIREFIGHTER',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(height: 32),

                                      // Register Button
                                      SizedBox(
                                        width: double.infinity,
                                        height: 56,
                                        child: ElevatedButton(
                                          onPressed: _loading
                                              ? null
                                              : _registerPersonnel,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: _primaryColor,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            elevation: 4,
                                            shadowColor: _primaryColor
                                                .withOpacity(0.3),
                                          ),
                                          child: _loading
                                              ? Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    SizedBox(
                                                      width: 20,
                                                      height: 20,
                                                      child: CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        valueColor:
                                                            AlwaysStoppedAnimation(
                                                              Colors.white,
                                                            ),
                                                      ),
                                                    ),
                                                    SizedBox(width: 12),
                                                    Text(
                                                      'Registering...',
                                                      style: TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ],
                                                )
                                              : Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .person_add_alt_1_rounded,
                                                      color: Colors.white,
                                                      size: 24,
                                                    ),
                                                    SizedBox(width: 12),
                                                    Text(
                                                      'Register Personnel',
                                                      style: TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ],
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
                      ),
                    ],
                  ),
                ),
              ),
            ),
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
              'BFP personnel has been registered successfully.\nThey can now login using their PIN.',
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
}
