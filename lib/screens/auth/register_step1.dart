import 'package:flutter/material.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/hostel.dart';

class RegisterStep1 extends StatefulWidget {
  final TextEditingController nameController;
  final TextEditingController rollNoController;
  final TextEditingController universityController;
  final TextEditingController fieldOfStudyController;
  final TextEditingController dobController;
  final TextEditingController emailController;
  final TextEditingController contactController;
  final TextEditingController otpController;
  final TextEditingController passwordController;
  final VoidCallback onNext;
  final void Function(String?)? onHostelSelected;

  const RegisterStep1({
    super.key,
    required this.nameController,
    required this.rollNoController,
    required this.universityController,
    required this.fieldOfStudyController,
    required this.dobController,
    required this.emailController,
    required this.contactController,
    required this.otpController,
    required this.passwordController,
    required this.onNext,
    this.onHostelSelected,
  });

  @override
  State<RegisterStep1> createState() => _RegisterStep1State();
}

class _RegisterStep1State extends State<RegisterStep1> {
  String selectedGender = 'Male';
  bool _isPasswordVisible = false;
  List<Hostel> _hostels = [];
  String? _selectedHostelId;
  bool _loadingHostels = true;

  @override
  void initState() {
    super.initState();
    _fetchHostels();
  }

  Future<void> _fetchHostels() async {
    final snapshot = await FirebaseFirestore.instance.collection('hostels').get();
    setState(() {
      _hostels = snapshot.docs.map((doc) => Hostel.fromMap(doc.data(), doc.id)).toList();
      _loadingHostels = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Name
          const Text(
            'Full Name',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _buildTextField(
            controller: widget.nameController,
            hintText: 'Enter name',
          ),
          const SizedBox(height: 20),

          // Roll No
          const Text(
            'Roll Number',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _buildTextField(
            controller: widget.rollNoController,
            hintText: 'Enter roll no.',
          ),
          const SizedBox(height: 20),


          // University Name
          const Text(
            'University Name',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _buildTextField(
            controller: widget.universityController,
            hintText: 'Enter university name',
          ),
          const SizedBox(height: 20),

          // Hostel Dropdown
          const Text(
            'Select Hostel',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _loadingHostels
              ? const CircularProgressIndicator()
              : DropdownButtonFormField<String>(
                  value: _selectedHostelId,
                  items: _hostels
                      .map((hostel) => DropdownMenuItem(
                            value: hostel.id,
                            child: Text(hostel.name),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedHostelId = value;
                    });
                    if (widget.onHostelSelected != null) {
                      widget.onHostelSelected!(value);
                    }
                  },
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                  hint: const Text('Select a hostel'),
                ),
          const SizedBox(height: 20),

          // Field of Study
          const Text(
            'Field of Study',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _buildTextField(
            controller: widget.fieldOfStudyController,
            hintText: 'e.g. BS Software Engineering',
          ),
          const SizedBox(height: 20),

          // Gender
          const Text(
            'Gender',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    _buildCompactGenderOption('Male', Icons.male),
                    const SizedBox(width: 16),
                    _buildCompactGenderOption('Female', Icons.female),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Date of Birth
          const Text(
            'Date of Birth',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () async {
              DateTime? picked = await showDatePicker(
                context: context,
                initialDate: DateTime.now().subtract(
                  const Duration(days: 365 * 18),
                ),
                firstDate: DateTime(1900),
                lastDate: DateTime.now(),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: ColorScheme.light(
                        primary: Color(0xff5a7a8f),
                        onPrimary: Colors.white,
                        onSurface: Colors.black,
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                widget.dobController.text =
                    "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
                setState(() {});
              }
            },
            child: AbsorbPointer(
              child: _buildTextField(
                controller: widget.dobController,
                hintText: 'DD/MM/YYYY',
                suffixIcon: Icon(Icons.calendar_month, color: Colors.grey[600]),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Email
          const Text(
            'Email',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _buildTextField(
            controller: widget.emailController,
            hintText: 'Enter email id',
          ),
          const SizedBox(height: 20),

          // Password
          const Text(
            'Password',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _buildTextField(
            controller: widget.passwordController,
            hintText: 'Enter Password',
            obscureText: !_isPasswordVisible,
            suffixIcon: IconButton(
              icon: Icon(
                _isPasswordVisible ? Icons.visibility_off : Icons.visibility,
                color: Colors.grey[600],
              ),
              onPressed: () {
                setState(() {
                  _isPasswordVisible = !_isPasswordVisible;
                });
              },
            ),
          ),
          const SizedBox(height: 32),

          // Next Button (styled like Register in step 2)
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: widget.onNext,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff5a7a8f),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Next',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
        filled: true,
        fillColor: Colors.grey[200],
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }

  Widget _buildCompactGenderOption(String gender, IconData icon) {
    bool isSelected = selectedGender == gender;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedGender = gender;
        });
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xff5a7a8f) : Colors.grey[300],
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? Colors.white : Colors.transparent,
                width: 2,
              ),
            ),
            child: Icon(
              icon,
              color: isSelected ? Colors.white : Colors.grey[600],
              size: 28,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            gender,
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
