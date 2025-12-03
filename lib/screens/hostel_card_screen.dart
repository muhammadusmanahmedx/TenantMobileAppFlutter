import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HostelCardScreen extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final String? hostelName;

  const HostelCardScreen({super.key, this.userData, this.hostelName});

  @override
  State<HostelCardScreen> createState() => _HostelCardScreenState();
}

class _HostelCardScreenState extends State<HostelCardScreen> {
  Map<String, dynamic>? _userData;
  String? _hostelName;
  String? _roomId;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    // Use passed data if available, otherwise fetch
    if (widget.userData != null) {
      _userData = widget.userData;
      _hostelName = widget.hostelName;
      _roomId = _userData?['roomId'];
    } else {
      _fetchUserData();
    }
  }

  Future<void> _fetchUserData() async {
    setState(() {
      _loading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Fetch user data
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          _userData = userDoc.data();
          _roomId = _userData?['roomId'];

          // Fetch hostel name in parallel if hostelId exists
          if (_userData?['hostelId'] != null) {
            final hostelDoc = await FirebaseFirestore.instance
                .collection('hostels')
                .doc(_userData!['hostelId'])
                .get();
            if (hostelDoc.exists) {
              _hostelName = hostelDoc.data()?['name'];
            }
          }
        }
      }
    } catch (e) {
      print('Error fetching user data: $e');
    }

    setState(() {
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xfff5f5f5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff003d5c)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Column(
          children: [
            Text(
              'Identity',
              style: TextStyle(
                color: Color(0xff003d5c),
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ],
        ),
        centerTitle: true,
        toolbarHeight: 70,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              // ID Card Container
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xff003d5c), Color(0xff005580)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xff003d5c).withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Header Section
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 20,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.school,
                              color: Color(0xff003d5c),
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Hostel ID Card',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xff26a69a),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'ACTIVE',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Profile Section
                    Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child:
                                FutureBuilder<
                                  DocumentSnapshot<Map<String, dynamic>>
                                >(
                                  future: FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(
                                        FirebaseAuth.instance.currentUser?.uid,
                                      )
                                      .get(),
                                  builder: (context, snapshot) {
                                    final profileImageUrl =
                                        snapshot.data!
                                            .data()?['profileImageUrl'] ??
                                        '';
                                    return CircleAvatar(
                                      radius: 52,
                                      backgroundImage:
                                          profileImageUrl.isNotEmpty
                                          ? NetworkImage(profileImageUrl)
                                          : null,
                                      backgroundColor: Colors.grey.shade300,
                                      child: profileImageUrl.isEmpty
                                          ? const Icon(
                                              Icons.person,
                                              color: Colors.white,
                                            )
                                          : null,
                                    );
                                  },
                                ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _userData?['name'] ?? 'User',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 26,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _userData?['university'] ?? 'University',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Info Grid
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: _loading
                                ? const Center(
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                    ),
                                  )
                                : Column(
                                    children: [
                                      _buildInfoRow(
                                        Icons.credit_card,
                                        'Personal ID',
                                        _userData?['personalId'] ?? 'N/A',
                                      ),
                                      const Divider(
                                        color: Colors.white24,
                                        height: 20,
                                      ),
                                      _buildInfoRow(
                                        Icons.home,
                                        'Hostel',
                                        _hostelName ?? 'N/A',
                                      ),
                                      const Divider(
                                        color: Colors.white24,
                                        height: 20,
                                      ),
                                      _buildInfoRow(
                                        Icons.door_front_door,
                                        'Room No.',
                                        _roomId ?? 'N/A',
                                      ),
                                      const Divider(
                                        color: Colors.white24,
                                        height: 20,
                                      ),
                                      _buildInfoRow(
                                        Icons.phone,
                                        'Contact',
                                        _userData?['contact'] ?? 'N/A',
                                      ),
                                      const Divider(
                                        color: Colors.white24,
                                        height: 20,
                                      ),
                                      _buildInfoRow(
                                        Icons.badge,
                                        'Roll No.',
                                        _userData?['rollNo'] ?? 'N/A',
                                      ),
                                      const Divider(
                                        color: Colors.white24,
                                        height: 20,
                                      ),
                                      _buildInfoRow(
                                        Icons.calendar_today,
                                        'Date of Birth',
                                        _userData?['dob'] ?? 'N/A',
                                      ),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: 24),

                          // // Barcode Section
                          // Container(
                          //   padding: const EdgeInsets.all(16),
                          //   decoration: BoxDecoration(
                          //     color: Colors.white,
                          //     borderRadius: BorderRadius.circular(12),
                          //   ),
                          //   child: Column(
                          //     children: [
                          //       Text(
                          //         '||||||||||||||||||||||||||||',
                          //         style: TextStyle(
                          //           fontSize: 32,
                          //           letterSpacing: 2,
                          //           color: Colors.black,
                          //           fontWeight: FontWeight.w300,
                          //         ),
                          //       ),
                          //       const SizedBox(height: 8),
                          //       Text(
                          //         'FAXX-XXX-XXX',
                          //         style: TextStyle(
                          //           fontSize: 12,
                          //           color: Colors.grey.shade700,
                          //           fontWeight: FontWeight.w600,
                          //           letterSpacing: 1,
                          //         ),
                          //       ),
                          //     ],
                          //   ),
                          // ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.dashboard, size: 20),
                  label: const Text(
                    'Back to Dashboard',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xff003d5c),
                    side: const BorderSide(color: Color(0xff003d5c), width: 2),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 18),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
