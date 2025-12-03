import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:typed_data';

class RegisterStep2 extends StatefulWidget {
  final TextEditingController contactController;
  final TextEditingController emergencyContactController;
  final TextEditingController emergencyNameController;
  final TextEditingController emergencyRelationshipController;
  final VoidCallback onBack;
  final Function(dynamic profileImage, dynamic cnicFront, dynamic cnicBack)
  onComplete;
  // Callbacks to notify parent immediately when images change so parent can persist them
  final void Function(dynamic profileImage)? onProfileImageChanged;
  final void Function(dynamic cnicFront)? onCnicFrontImageChanged;
  final void Function(dynamic cnicBack)? onCnicBackImageChanged;
  final dynamic profileImage;
  final dynamic cnicFrontImage;
  final dynamic cnicBackImage;
  final bool isLoading; // Add isLoading flag

  const RegisterStep2({
    super.key,
    required this.contactController,
    required this.emergencyContactController,
    required this.emergencyNameController,
    required this.emergencyRelationshipController,
    required this.onBack,
    required this.onComplete,
    this.onProfileImageChanged,
    this.onCnicFrontImageChanged,
    this.onCnicBackImageChanged,
    this.profileImage,
    this.cnicFrontImage,
    this.cnicBackImage,
    required this.isLoading, // Initialize isLoading
  });

  @override
  @override
  State<RegisterStep2> createState() => _RegisterStep2State();
}

class _RegisterStep2State extends State<RegisterStep2> {
  final ImagePicker _picker = ImagePicker();
  dynamic _profileImage;
  dynamic _cnicFrontImage;
  dynamic _cnicBackImage;
  // Image validation errors
  String? _profileError;
  String? _cnicFrontError;
  String? _cnicBackError;

  @override
  void initState() {
    super.initState();
    _profileImage = widget.profileImage;
    _cnicFrontImage = widget.cnicFrontImage;
    _cnicBackImage = widget.cnicBackImage;
  }

  Future<void> _pickImageFromCamera(String imageType) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: kIsWeb ? ImageSource.gallery : ImageSource.camera,
        imageQuality: 80,
      );

      if (image != null) {
        setState(() {
          switch (imageType) {
            case 'profile':
              _profileImage = kIsWeb ? image : File(image.path);
              _profileError = null;
              break;
            case 'cnicFront':
              _cnicFrontImage = kIsWeb ? image : File(image.path);
              _cnicFrontError = null;
              break;
            case 'cnicBack':
              _cnicBackImage = kIsWeb ? image : File(image.path);
              _cnicBackError = null;
              break;
          }
        });
        // Notify parent immediately so it can persist the picked image
        if (imageType == 'profile') {
          if (widget.onProfileImageChanged != null) {
            widget.onProfileImageChanged!(_profileImage);
          }
        } else if (imageType == 'cnicFront') {
          if (widget.onCnicFrontImageChanged != null) {
            widget.onCnicFrontImageChanged!(_cnicFrontImage);
          }
        } else if (imageType == 'cnicBack') {
          if (widget.onCnicBackImageChanged != null) {
            widget.onCnicBackImageChanged!(_cnicBackImage);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error capturing image: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- Identity Verification Section ---
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.07),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Identity Verification',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Profile Image',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => _pickImageFromCamera('profile'),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: _profileError != null
                                    ? Border.all(color: Colors.red, width: 2)
                                    : null,
                              ),
                              child: kIsWeb
                                  ? (_profileImage != null
                                        ? FutureBuilder<Uint8List>(
                                            future: _profileImage.readAsBytes(),
                                            builder: (context, snapshot) {
                                              if (snapshot.hasData &&
                                                  snapshot.data != null) {
                                                return CircleAvatar(
                                                  radius: 32,
                                                  backgroundColor:
                                                      Colors.grey[300],
                                                  backgroundImage: MemoryImage(
                                                    snapshot.data!,
                                                  ),
                                                );
                                              }
                                              return CircleAvatar(
                                                radius: 32,
                                                backgroundColor:
                                                    Colors.grey[300],
                                                child: const Icon(
                                                  Icons.camera_alt,
                                                  color: Color(0xff003d5c),
                                                  size: 28,
                                                ),
                                              );
                                            },
                                          )
                                        : CircleAvatar(
                                            radius: 32,
                                            backgroundColor: Colors.grey[300],
                                            child: const Icon(
                                              Icons.camera_alt,
                                              color: Color(0xff003d5c),
                                              size: 28,
                                            ),
                                          ))
                                  : CircleAvatar(
                                      radius: 32,
                                      backgroundColor: Colors.grey[300],
                                      backgroundImage: _profileImage != null
                                          ? FileImage(_profileImage)
                                          : null,
                                      child: _profileImage == null
                                          ? const Icon(
                                              Icons.camera_alt,
                                              color: Color(0xff003d5c),
                                              size: 28,
                                            )
                                          : null,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Upload CNIC Front',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _cnicFrontImage != null
                                  ? Colors.transparent
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: _cnicFrontError != null
                                  ? Border.all(color: Colors.red, width: 1.5)
                                  : null,
                            ),
                            child: _cnicFrontImage != null
                                ? const Padding(
                                    padding: EdgeInsets.only(top: 8),
                                    child: Icon(
                                      Icons.check_circle,
                                      color: Colors.green,
                                      size: 20,
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          if (_cnicFrontError != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                _cnicFrontError!,
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => _pickImageFromCamera('cnicFront'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff5a7a8f),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Capture'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Upload CNIC Back',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _cnicBackImage != null
                                  ? Colors.transparent
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: _cnicBackError != null
                                  ? Border.all(color: Colors.red, width: 1.5)
                                  : null,
                            ),
                            child: _cnicBackImage != null
                                ? const Padding(
                                    padding: EdgeInsets.only(top: 8),
                                    child: Icon(
                                      Icons.check_circle,
                                      color: Colors.green,
                                      size: 20,
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          if (_cnicBackError != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                _cnicBackError!,
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => _pickImageFromCamera('cnicBack'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff5a7a8f),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Capture'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff003d5c),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Verify Identity',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Contact Number (outside verification box)
          const Text(
            'Contact Number',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: widget.contactController,
            keyboardType: TextInputType.phone,
            style: const TextStyle(color: Colors.black87),
            decoration: InputDecoration(
              hintText: 'Enter your contact number',
              hintStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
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
          ),
          const SizedBox(height: 32),

          // --- Emergency Info Section ---
          const Text(
            'Add Emergency Info',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          // Emergency Contact Number
          const Text(
            'Emergency Contact Number',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _buildTextField(
            controller: widget.emergencyContactController,
            hintText: 'Enter emergency contact number',
          ),
          const SizedBox(height: 16),
          // Emergency Name
          const Text(
            'Emergency Contact Name',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _buildTextField(
            controller: widget.emergencyNameController,
            hintText: 'Name',
          ),
          const SizedBox(height: 16),
          // Emergency Relationship
          const Text(
            'Relationship',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _buildTextField(
            controller: widget.emergencyRelationshipController,
            hintText: 'Relationship',
          ),
          const SizedBox(height: 32),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (widget.isLoading)
                  ? null
                  : () {
                      // Validate images first
                      setState(() {
                        _profileError = _profileImage == null
                            ? 'Please upload profile image'
                            : null;
                        _cnicFrontError = _cnicFrontImage == null
                            ? 'Please upload CNIC front'
                            : null;
                        _cnicBackError = _cnicBackImage == null
                            ? 'Please upload CNIC back'
                            : null;
                      });

                      if (_profileError == null &&
                          _cnicFrontError == null &&
                          _cnicBackError == null) {
                        widget.onComplete(
                          _profileImage,
                          _cnicFrontImage,
                          _cnicBackImage,
                        );
                      } else {
                        // Show a SnackBar prompting the user
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Please upload missing images'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff5a7a8f),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: (widget.isLoading)
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Register',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),

          Center(
            child: TextButton(
              onPressed: widget.onBack,
              child: const Text(
                'Back',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
  }) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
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
    );
  }
}
