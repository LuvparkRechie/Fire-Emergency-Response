import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:hnhs_emergency_response/api/api_key.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart' as path;

import '../custom/storage_data.dart';

class FireReportScreen extends StatefulWidget {
  final String address;
  final String city;
  final LatLng latLng;
  const FireReportScreen({
    super.key,
    required this.address,
    required this.latLng,
    required this.city,
  });

  @override
  // ignore: library_private_types_in_public_api
  _FireReportScreenState createState() => _FireReportScreenState();
}

class _FireReportScreenState extends State<FireReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker picker = ImagePicker();
  String? _fireType;
  String? _fireSize;
  bool _peopleInDanger = false;
  bool _isCallerSafe = true;

  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  XFile? imagePath;
  String filePath = "";

  @override
  void initState() {
    super.initState();
    _locationController.text = "Fetching your location...";

    Future.delayed(Duration(seconds: 1), () {
      _locationController.text = widget.address;
    });
  }

  Future<void> takePhoto() async {
    imagePath = await picker.pickImage(source: ImageSource.camera);

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text(
          'REPORT FIRE EMERGENCY',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.red[800],
        elevation: 4,
        iconTheme: IconThemeData(color: Colors.white),
      ),

      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // WARNING BANNER
                _buildWarningBanner(),
                SizedBox(height: 20),

                // LOCATION SECTION
                _buildSectionTitle("📍 LOCATION"),
                _buildTextField(
                  controller: _locationController,
                  label: "Current Location",
                  hint: "Fetching...",
                  icon: Icons.location_on,
                  readOnly: true,
                ),
                SizedBox(height: 12),
                _buildTextField(
                  controller: _addressController,
                  label: "Specific Address/Details",
                  hint: "Exact building, floor, apartment number",
                  icon: Icons.home,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please provide exact address details';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 25),

                // FIRE TYPE
                _buildSectionTitle("🔥 FIRE TYPE"),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildChoiceChip(
                      label: "🏠 Building",
                      selected: _fireType == 'building',
                      onSelected: (val) =>
                          setState(() => _fireType = 'building'),
                    ),
                    _buildChoiceChip(
                      label: "🌳 Wildfire",
                      selected: _fireType == 'wildfire',
                      onSelected: (val) =>
                          setState(() => _fireType = 'wildfire'),
                    ),
                    _buildChoiceChip(
                      label: "🚗 Vehicle",
                      selected: _fireType == 'vehicle',
                      onSelected: (val) =>
                          setState(() => _fireType = 'vehicle'),
                    ),
                    _buildChoiceChip(
                      label: "⚡ Electrical",
                      selected: _fireType == 'electrical',
                      onSelected: (val) =>
                          setState(() => _fireType = 'electrical'),
                    ),
                    _buildChoiceChip(
                      label: "⚠️ Unknown",
                      selected: _fireType == 'unknown',
                      onSelected: (val) =>
                          setState(() => _fireType = 'unknown'),
                    ),
                  ],
                ),
                SizedBox(height: 25),

                // FIRE SIZE
                _buildSectionTitle("📏 FIRE SIZE / SEVERITY"),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildSizeButton(
                      label: "SMALL",
                      subtext: "Just started\nSingle object",
                      color: Colors.orange[100]!,
                      textColor: Colors.brown[900]!,
                      isSelected: _fireSize == 'small',
                      onTap: () => setState(() => _fireSize = 'small'),
                    ),
                    SizedBox(width: 10),
                    _buildSizeButton(
                      label: "MEDIUM",
                      subtext: "Spreading\nRoom-sized",
                      color: Colors.orange[300]!,
                      textColor: Colors.brown[900]!,
                      isSelected: _fireSize == 'medium',
                      onTap: () => setState(() => _fireSize = 'medium'),
                    ),
                    SizedBox(width: 10),
                    _buildSizeButton(
                      label: "LARGE",
                      subtext: "Big flames\nFast spread",
                      color: const Color.fromARGB(255, 247, 169, 169),
                      textColor: Colors.brown[900]!,
                      isSelected: _fireSize == 'large',
                      onTap: () => setState(() => _fireSize = 'large'),
                    ),
                  ],
                ),
                SizedBox(height: 25),

                // SAFETY QUESTIONS
                _buildSectionTitle("🚨 SAFETY CHECK"),
                _buildToggleOption(
                  title: "Are people trapped/in immediate danger?",
                  value: _peopleInDanger,
                  onChanged: (val) => setState(() => _peopleInDanger = val!),
                ),
                SizedBox(height: 15),
                _buildToggleOption(
                  title: "Are you in a safe location right now?",
                  value: _isCallerSafe,
                  onChanged: (val) => setState(() => _isCallerSafe = val!),
                ),
                SizedBox(height: 25),

                // DESCRIPTION
                _buildSectionTitle("📝 ADDITIONAL DETAILS"),
                _buildTextField(
                  controller: _descriptionController,
                  label: "What do you see/smell/hear?",
                  hint: "Describe smoke color, flames, explosions, smells...",
                  icon: Icons.description,
                  maxLines: 3,
                ),

                SizedBox(height: 30),

                // PHOTO ATTACHMENT
                _buildPhotoAttachment(),
                SizedBox(height: 30),

                // SUBMIT BUTTON
                _buildSubmitButton(context),
                SizedBox(height: 20),

                // DISCLAIMER
                _buildDisclaimer(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWarningBanner() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red[200]!, width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.red[800]),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "ONLY SUBMIT IF THIS IS A REAL EMERGENCY. False reports are illegal.",
              style: TextStyle(
                color: Colors.red[800],
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
          color: Colors.grey[800],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool readOnly = false,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
        ),
        SizedBox(height: 6),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: Colors.grey[600]),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey[400]!),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildChoiceChip({
    required String label,
    required bool selected,
    required Function(bool) onSelected,
  }) {
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 13)),
      selected: selected,
      onSelected: onSelected,
      selectedColor: Colors.red[100],
      backgroundColor: Colors.grey[100],
      labelStyle: TextStyle(
        color: selected ? Colors.red[900] : Colors.grey[700],
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildSizeButton({
    required String label,
    required String subtext,
    required Color color,
    required Color textColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.grey[100],
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? textColor : Colors.grey[300]!,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 4),
              Text(
                subtext,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor.withOpacity(0.9),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleOption({
    required String title,
    required bool value,
    required Function(bool?) onChanged,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
          SizedBox(width: 10),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: value && title.contains("trapped")
                ? Colors.red
                : Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoAttachment() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "📸 ATTACH PHOTO/VIDEO",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: Colors.blue[50],
          ),
          child: Column(
            children: [
              if (imagePath != null) ...[
                Image.file(
                  File(imagePath!.path),
                  width: double.infinity,
                  height: 200,
                  fit: BoxFit.cover,
                ),
                SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: takePhoto, // change photo
                      icon: Icon(Icons.edit, size: 18),
                      label: Text("Change"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange[700],
                        foregroundColor: Colors.white,
                      ),
                    ),
                    SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          imagePath = null;
                          filePath = ""; // reset filePath
                        });
                      },
                      icon: Icon(Icons.delete, size: 18),
                      label: Text("Remove"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[700],
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Icon(Icons.camera_alt, size: 40, color: Colors.blue[700]),
                SizedBox(height: 10),
                Text(
                  "ADD MEDIA (IF SAFE TO DO SO)",
                  style: TextStyle(
                    color: Colors.blue[800],
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  "Photo/Video helps responders assess the situation",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.blue[700], fontSize: 12),
                ),
                SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: takePhoto,
                  icon: Icon(Icons.add_a_photo, size: 18),
                  label: Text("Take Photo / Select"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[700],
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: () {
          if (_formKey.currentState!.validate()) {
            if (_fireType == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Please select fire type")),
              );
              return;
            }
            if (_fireSize == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Please select fire size")),
              );
              return;
            }
            if (imagePath == null) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text("Please take a photo")));
              return;
            }
            // Show confirmation dialog
            _showConfirmationDialog(context);
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red[700],
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 5,
          padding: EdgeInsets.symmetric(vertical: 16),
        ),
        child: Text(
          "🚨 SEND FIRE REPORT TO EMERGENCY SERVICES",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildDisclaimer() {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: Colors.grey[700]),
              SizedBox(width: 8),
              Text(
                "Important Information",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            "• Your report will be sent to local fire department and emergency services.\n"
            "• Providing accurate information saves lives.\n"
            "• False reports may result in legal penalties.\n"
            "• Stay safe and follow evacuation instructions if given.",
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  void _showConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red),
            SizedBox(width: 10),
            Expanded(child: AutoSizeText("Confirm Emergency Report")),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Are you sure you want to submit this fire emergency report?"),
            SizedBox(height: 15),
            Text("Details:", style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 5),
            Text("• Location: ${_locationController.text}"),
            Text("• Fire Type: ${_fireType?.toUpperCase()}"),
            Text("• Size: ${_fireSize?.toUpperCase()}"),
            Text("• People in danger: ${_peopleInDanger ? 'YES' : 'NO'}"),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("CANCEL", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _submitReport();
            },
            child: Text("CONFIRM & SEND"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _submitReport() async {
    final userData = await StorageData.getData("userData");

    // Your backend submission logic here
    final reportData = {
      "user_id": userData[0]["id"],
      'lat': widget.latLng.latitude,
      'lng': widget.latLng.longitude,
      "city_name": widget.city.trim().toUpperCase(),
      'location': _locationController.text,
      'address_details': _addressController.text,
      'fire_type': _fireType,
      'fire_size': _fireSize,
      'people_in_danger': _peopleInDanger ? "Y" : "N",
      'caller_safe': _isCallerSafe ? "Y" : "N",
      'description': _descriptionController.text,
      'phone': userData[0]["phone"],
      'image_path': path.basename(filePath),
    };

    final result = await ApiPhp(
      tableName: "reports",
      parameters: reportData,
    ).submitReportWithImage(image: imagePath!);

    print("result $result");

    // // Submit report logic here
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result["message"]),
        backgroundColor: result["success"] ? Colors.green : Colors.red,
      ),
    );
    if (result["success"]) {
      Navigator.pop(context);
    }
  }
}
