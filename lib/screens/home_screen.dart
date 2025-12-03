import 'package:flutter/material.dart';
import 'package:tenantapp_flutter/screens/notification_screen.dart';
import 'package:flutter/services.dart';
import 'package:tenantapp_flutter/screens/hostel_card_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/data_cache_service.dart';
import 'auth/auth_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _cache = DataCacheService();
  bool _loading = false;
  VoidCallback? _unreadListener;

  @override
  void initState() {
    super.initState();
    // Set status bar style
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );
    _unreadListener = () {
      if (mounted) {
        setState(() {});
      }
    };
    _cache.unreadNotificationsNotifier.addListener(_unreadListener!);
    _loadData();
  }

  @override
  void dispose() {
    if (_unreadListener != null) {
      _cache.unreadNotificationsNotifier.removeListener(_unreadListener!);
    }
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
    });

    try {
      await Future.wait([
        _cache.fetchUserData(force: true),
        _cache.checkUnreadNotifications(),
      ]);

      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading home screen data: $e');
      if (mounted) {
        setState(() {
          _loading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load data: ${e.toString()}'),
            action: SnackBarAction(label: 'Retry', onPressed: _loadData),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Stack(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Image.network(
                'https://res.cloudinary.com/dshjm6hcx/image/upload/v1759626645/images-removebg-preview_1_diabat.png',
                height: 40,
              ),
            ),
            Align(
              alignment: Alignment.center,
              child: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  _cache.hostelName ?? 'Serene Hostel',
                  style: const TextStyle(
                    color: Color(0xff003d5c),
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
              ),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.notifications,
                  color: Color(0xff003d5c),
                  size: 28,
                ),
                onPressed: () async {
                  await Navigator.of(context).push(
                    PageRouteBuilder(
                      pageBuilder: (context, animation, secondaryAnimation) =>
                          NotificationScreen(),
                      transitionsBuilder:
                          (context, animation, secondaryAnimation, child) {
                            const begin = Offset(1.0, 0.0);
                            const end = Offset.zero;
                            const curve = Curves.ease;
                            var tween = Tween(
                              begin: begin,
                              end: end,
                            ).chain(CurveTween(curve: curve));
                            return SlideTransition(
                              position: animation.drive(tween),
                              child: child,
                            );
                          },
                    ),
                  );
                },
              ),
              if (_cache.hasUnreadNotifications)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Color(0xff003d5c), size: 24),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                  (route) => false,
                );
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 80.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Student Profile Section
              Row(
                children: [
                  Text(
                    'Hi, ${_cache.userData?['name'] ?? 'User'}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xff003d5c),
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () async {
                      // Refresh user data on tap
                      await _cache.refreshUserData();
                      if (mounted) setState(() {});
                    },
                    child: CircleAvatar(
                      radius: 28,
                      backgroundImage:
                          (_cache.userData?['profileImageUrl'] != null &&
                              (_cache.userData!['profileImageUrl'] as String)
                                  .isNotEmpty)
                          ? NetworkImage(
                              _cache.userData!['profileImageUrl'] as String,
                            )
                          : null,
                      backgroundColor: Colors.grey.shade300,
                      child:
                          (_cache.userData?['profileImageUrl'] == null ||
                              (_cache.userData!['profileImageUrl'] as String)
                                  .isEmpty)
                          ? const Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 32,
                            )
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Student Info Cards
              _buildInfoCard(
                icon: Icons.badge,
                title: 'Personal ID',
                value: _cache.userData?['personalId'] ?? 'N/A',
              ),
              const SizedBox(height: 8),
              _buildInfoCard(
                icon: Icons.school,
                title: 'Study Program',
                value: _cache.userData?['fieldOfStudy'] ?? 'N/A',
              ),
              const SizedBox(height: 8),
              _buildInfoCard(
                icon: Icons.format_list_numbered,
                title: 'Roll Number',
                value: _cache.userData?['rollNo'] ?? 'N/A',
              ),
              const SizedBox(height: 12),

              // Dues Section
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xff003d5c), Color(0xff005580)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xff003d5c).withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Dues',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Table Header
                      if (_cache.dues.isNotEmpty)
                        Row(
                          children: [
                            const Expanded(flex: 2, child: SizedBox()),
                            Expanded(
                              child: Text(
                                'Amount',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                'Discount',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ],
                        ),
                      if (_cache.dues.isNotEmpty) const SizedBox(height: 6),

                      // Fee Items (Dynamic from Firestore)
                      if (_cache.dues.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              'No dues generated yet',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      if (_cache.dues.isNotEmpty) ...[
                        ..._cache.dues.map(
                          (due) => _buildFeeRow(
                            due.description,
                            'Rs ${due.amount.toStringAsFixed(0)}',
                            'Rs ${due.discount.toStringAsFixed(0)}',
                            fine: due.fine > 0
                                ? 'Rs ${due.fine.toStringAsFixed(0)}'
                                : null,
                            isPaid: due.isPaid,
                          ),
                        ),
                        const Divider(
                          color: Colors.white38,
                          height: 16,
                          thickness: 1,
                        ),

                        // Total Amount
                        Row(
                          children: [
                            const Expanded(
                              flex: 2,
                              child: Text(
                                'Total Amount',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                'Rs ${_cache.dues.fold<double>(0, (sum, due) => sum + due.totalAmount).toStringAsFixed(0)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _cache.dues.every((due) => due.isPaid)
                                    ? Colors.green
                                    : Colors.red,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _cache.dues.every((due) => due.isPaid)
                                    ? 'PAID'
                                    : 'UNPAID',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Due Date and Pay Button in one row
                        Row(
                          children: [
                            const Text(
                              'Due:',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatDate(_cache.dues.first.dueDate),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (_cache.dues.any((due) => due.fine > 0))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade400,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: const Text(
                                  'Fine',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            const Spacer(),
                            ElevatedButton(
                              onPressed: () {},
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xff26a69a),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              child: const Text(
                                'Pay Now',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ], // Closes if (_dues.isNotEmpty) ...[
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Hostel Card Button
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    PageRouteBuilder(
                      pageBuilder: (context, animation, secondaryAnimation) =>
                          HostelCardScreen(
                            userData: _cache.userData,
                            hostelName: _cache.hostelName,
                          ),
                      transitionsBuilder:
                          (context, animation, secondaryAnimation, child) {
                            const begin = Offset(1.0, 0.0);
                            const end = Offset.zero;
                            const curve = Curves.ease;
                            var tween = Tween(
                              begin: begin,
                              end: end,
                            ).chain(CurveTween(curve: curve));
                            return SlideTransition(
                              position: animation.drive(tween),
                              child: child,
                            );
                          },
                      transitionDuration: const Duration(milliseconds: 700),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xff003d5c),
                  side: const BorderSide(color: Color(0xff003d5c), width: 2),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.credit_card, size: 24),
                    SizedBox(width: 12),
                    Text(
                      'Hostel Card',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xff003d5c), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Color(0xff003d5c),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeeRow(
    String title,
    String amount,
    String discount, {
    String? fine,
    bool isPaid = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    if (isPaid)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'PAID',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                if (fine != null)
                  Text(
                    'Fine: $fine',
                    style: TextStyle(color: Colors.red.shade200, fontSize: 10),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Text(
              amount,
              style: const TextStyle(color: Colors.white, fontSize: 12),
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            child: Text(
              discount,
              style: const TextStyle(color: Colors.white, fontSize: 12),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
