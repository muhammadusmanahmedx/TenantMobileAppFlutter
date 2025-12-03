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
  final void Function(int?)? onSeatCountSelected;
  final void Function(String?)? onRoomSelected;
  final String? selectedHostelId;
  final int? selectedSeatCount;
  final String? selectedRoomId;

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
    this.onSeatCountSelected,
    this.onRoomSelected,
    this.selectedHostelId,
    this.selectedSeatCount,
    this.selectedRoomId,
  });

  @override
  State<RegisterStep1> createState() => _RegisterStep1State();
}

class _RegisterStep1State extends State<RegisterStep1> {
  int? _parseSeatCount(dynamic rawSeatValue) {
    if (rawSeatValue is int) return rawSeatValue;
    if (rawSeatValue is num) return rawSeatValue.toInt();
    if (rawSeatValue is String) {
      return int.tryParse(rawSeatValue.trim());
    }
    return null;
  }

  void _onHostelChanged(String? value) {
    if (widget.onHostelSelected != null) {
      widget.onHostelSelected!(value);
    }
    // Clear seat count and room selection when hostel changes
    if (widget.onSeatCountSelected != null) {
      widget.onSeatCountSelected!(null);
    }
    if (widget.onRoomSelected != null) {
      widget.onRoomSelected!(null);
    }
    setState(() {
      _rooms = [];
    });
  }

  void _onSeatCountChanged(int? value) {
    if (widget.onSeatCountSelected != null) {
      widget.onSeatCountSelected!(value);
    }
    // Clear room selection when seat count changes
    if (widget.onRoomSelected != null) {
      widget.onRoomSelected!(null);
    }
    // Fetch rooms based on new seat count
    if (value != null) {
      _fetchRooms(value);
    } else {
      setState(() {
        _rooms = [];
      });
    }
  }

  String selectedGender = 'Male';
  bool _isPasswordVisible = false;
  List<Hostel> _hostels = [];
  bool _loadingHostels = true;
  String? _fetchError;
  // Validation errors for fields (key -> error message)
  final Map<String, String?> _fieldErrors = {};
  final List<int> _seatCounts = [1, 2, 3, 4]; // Hardcoded seat options
  List<Map<String, dynamic>> _rooms = [];
  bool _loadingRooms = false;

  @override
  void initState() {
    super.initState();
    _fetchHostels();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // When this state is first created (or dependencies change), ensure rooms
    // are loaded for any pre-selected seat count so the dropdown isn't empty
    // when returning to this screen.
    if (widget.selectedSeatCount != null && _rooms.isEmpty) {
      _fetchRooms(widget.selectedSeatCount!);
    }
  }

  @override
  void didUpdateWidget(covariant RegisterStep1 oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If seat count was set previously (coming back from next step) but
    // local rooms list is empty, fetch rooms for the selected seat count.
    if (widget.selectedSeatCount != null &&
        widget.selectedSeatCount != oldWidget.selectedSeatCount) {
      _fetchRooms(widget.selectedSeatCount!);
    }
    // If hostel selection changed externally, refresh rooms accordingly
    if (widget.selectedHostelId != null &&
        widget.selectedHostelId != oldWidget.selectedHostelId) {
      if (widget.selectedSeatCount != null) {
        _fetchRooms(widget.selectedSeatCount!);
      } else {
        setState(() {
          _rooms = [];
        });
      }
    }
    // If we have a seat count but local rooms are empty (e.g., initial mount), ensure rooms are loaded
    if (widget.selectedSeatCount != null && _rooms.isEmpty) {
      _fetchRooms(widget.selectedSeatCount!);
    }
  }

  Future<void> _fetchHostels() async {
    setState(() {
      _loadingHostels = true;
      _fetchError = null;
    });

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('hostels')
          .get()
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw Exception('Firestore connection timeout.');
            },
          );

      if (!mounted) return;

      final List<Hostel> fetchedHostels = [];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (data.containsKey('name') && data['name'] != null) {
          fetchedHostels.add(Hostel.fromMap(data, doc.id));
        }
      }

      fetchedHostels.sort((a, b) => a.name.compareTo(b.name));

      setState(() {
        _hostels = fetchedHostels;
        _loadingHostels = false;
        _fetchError = _hostels.isEmpty ? 'No hostels available' : null;
      });
    } catch (e) {
      print('Error fetching hostels: $e');
      if (!mounted) return;
      setState(() {
        _loadingHostels = false;
        _fetchError = 'Cannot connect to database.';
      });
    }
  }

  Future<void> _fetchRooms(int seatCount) async {
    setState(() {
      _loadingRooms = true;
      _rooms = [];
    });

    try {
      // Fetch all rooms from Firestore
      final roomsSnapshot = await FirebaseFirestore.instance
          .collection('rooms')
          .get();

      if (!mounted) return;

      // Filter by seat count and extract roomid
      final List<String> matchingRoomIds = [];

      for (var doc in roomsSnapshot.docs) {
        final data = doc.data();
        final seats = _parseSeatCount(data['seats']);

        if (seats == seatCount) {
          final roomId = data['roomid']?.toString() ?? doc.id;
          matchingRoomIds.add(roomId);
        }
      }

      setState(() {
        _rooms = matchingRoomIds.map((roomId) => {'roomId': roomId}).toList();
        _loadingRooms = false;
      });
    } catch (e) {
      print('Error fetching rooms: $e');
      if (!mounted) return;
      setState(() {
        _loadingRooms = false;
        _rooms = [];
      });
    }
  }

  bool _validateFields() {
    _fieldErrors.clear();

    String name = widget.nameController.text.trim();
    String roll = widget.rollNoController.text.trim();
    String university = widget.universityController.text.trim();
    String field = widget.fieldOfStudyController.text.trim();
    String dob = widget.dobController.text.trim();
    String email = widget.emailController.text.trim();
    String password = widget.passwordController.text;

    if (name.isEmpty) _fieldErrors['name'] = 'Enter your full name';
    if (roll.isEmpty) _fieldErrors['roll'] = 'Enter roll number';
    if (university.isEmpty)
      _fieldErrors['university'] = 'Enter university name';
    if (field.isEmpty) _fieldErrors['fieldOfStudy'] = 'Enter field of study';

    // DOB validation (DD/MM/YYYY)
    if (dob.isEmpty) {
      _fieldErrors['dob'] = 'Select date of birth';
    } else {
      final parts = dob.split('/');
      if (parts.length != 3) {
        _fieldErrors['dob'] = 'Invalid date format';
      } else {
        final d = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final y = int.tryParse(parts[2]);
        if (d == null || m == null || y == null) {
          _fieldErrors['dob'] = 'Invalid date';
        } else {
          try {
            DateTime(y, m, d);
          } catch (_) {
            _fieldErrors['dob'] = 'Invalid date';
          }
        }
      }
    }

    // Email simple validation
    if (email.isEmpty) {
      _fieldErrors['email'] = 'Enter email';
    } else {
      final emailRegex = RegExp(r"^[\w\-.]+@([\w\-]+\.)+[a-zA-Z]{2,}");
      if (!emailRegex.hasMatch(email))
        _fieldErrors['email'] = 'Enter a valid email';
    }

    if (password.isEmpty || password.length < 6) {
      _fieldErrors['password'] = 'Password must be at least 6 characters';
    }

    // Hostel/seat/room selections
    if (widget.selectedHostelId == null) {
      _fieldErrors['hostel'] = 'Select a hostel';
    }
    if (widget.selectedHostelId != null && widget.selectedSeatCount == null) {
      _fieldErrors['seatCount'] = 'Select seat count';
    }
    if (widget.selectedSeatCount != null && widget.selectedRoomId == null) {
      _fieldErrors['room'] = 'Select a room';
    }

    setState(() {});
    return _fieldErrors.isEmpty;
  }

  void _validateAndProceed() {
    if (_validateFields()) {
      widget.onNext();
    } else {
      // Focus first error field (optional)
    }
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
            fieldKey: 'name',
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
            fieldKey: 'roll',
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
            fieldKey: 'university',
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
            fieldKey: 'fieldOfStudy',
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
                fieldKey: 'dob',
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
            fieldKey: 'email',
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
            fieldKey: 'password',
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
          const SizedBox(height: 20),

          // Hostel Selection
          const Text(
            'Select Hostel',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
              border: _fieldErrors['hostel'] != null
                  ? Border.all(color: Colors.red, width: 1.5)
                  : null,
            ),
            child: DropdownButtonFormField<String>(
              value: widget.selectedHostelId,
              decoration: InputDecoration(
                hintText: 'Select a hostel',
                hintStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
              dropdownColor: Colors.white,
              items: _hostels.map((hostel) {
                return DropdownMenuItem<String>(
                  value: hostel.id,
                  child: Text(
                    hostel.name,
                    style: const TextStyle(color: Colors.black87),
                  ),
                );
              }).toList(),
              onChanged: _onHostelChanged,
            ),
          ),
          const SizedBox(height: 20),

          // Seat Count Selection
          if (widget.selectedHostelId != null) ...[
            const Text(
              'Select Seat Count',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
                border: _fieldErrors['seatCount'] != null
                    ? Border.all(color: Colors.red, width: 1.5)
                    : null,
              ),
              child: DropdownButtonFormField<int>(
                value: widget.selectedSeatCount,
                decoration: InputDecoration(
                  hintText: 'Select seat count',
                  hintStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                dropdownColor: Colors.white,
                items: _seatCounts.map((count) {
                  return DropdownMenuItem<int>(
                    value: count,
                    child: Text(
                      '${count} Seater',
                      style: const TextStyle(color: Colors.black87),
                    ),
                  );
                }).toList(),
                onChanged: _onSeatCountChanged,
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Room Selection
          if (widget.selectedSeatCount != null) ...[
            const Text(
              'Select Room',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            _loadingRooms
                ? Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(child: CircularProgressIndicator()),
                  )
                : Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                      border: _fieldErrors['room'] != null
                          ? Border.all(color: Colors.red, width: 1.5)
                          : null,
                    ),
                    child: DropdownButtonFormField<String>(
                      value:
                          _rooms.any(
                            (r) => r['roomId'] == widget.selectedRoomId,
                          )
                          ? widget.selectedRoomId
                          : null,
                      decoration: InputDecoration(
                        hintText: _rooms.isEmpty
                            ? 'No rooms available for ${widget.selectedSeatCount} seater'
                            : 'Select a room',
                        hintStyle: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                      dropdownColor: Colors.white,
                      items: _rooms.isEmpty
                          ? null
                          : _rooms.map((room) {
                              final roomId = room['roomId'] as String;
                              return DropdownMenuItem<String>(
                                value: roomId,
                                child: Text(
                                  roomId,
                                  style: const TextStyle(color: Colors.black87),
                                ),
                              );
                            }).toList(),
                      onChanged: (value) {
                        if (widget.onRoomSelected != null) {
                          widget.onRoomSelected!(value);
                        }
                      },
                    ),
                  ),
            const SizedBox(height: 20),
          ],
          const SizedBox(height: 12),

          // Next Button (styled like Register in step 2) with validation
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _validateAndProceed,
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
    String? fieldKey,
  }) {
    final hasError = fieldKey != null && _fieldErrors[fieldKey] != null;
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
        errorText: fieldKey != null ? _fieldErrors[fieldKey] : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: hasError
              ? const BorderSide(color: Colors.red, width: 1.5)
              : BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: hasError
              ? const BorderSide(color: Colors.red, width: 1.5)
              : BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: hasError
              ? const BorderSide(color: Colors.red, width: 1.5)
              : BorderSide(color: Color(0xff5a7a8f), width: 1.5),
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
