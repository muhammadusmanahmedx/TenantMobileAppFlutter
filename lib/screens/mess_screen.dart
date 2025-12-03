import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'weekly_menu_screen.dart';
import '../services/data_cache_service.dart';

class MessScreen extends StatefulWidget {
  const MessScreen({super.key});

  @override
  State<MessScreen> createState() => _MessScreenState();
}

class _MessScreenState extends State<MessScreen> {
  final TextEditingController _suggestionController = TextEditingController();
  final DataCacheService _cache = DataCacheService();
  bool _hasSubmittedThisMonth = false;
  bool _checkingSubmission = true;
  String? _userId;
  String? _userName;

  @override
  void initState() {
    super.initState();
    _userId = FirebaseAuth.instance.currentUser?.uid;
    _loadMenu();
    _checkMonthlySubmission();
    _loadUserName();
  }

  Future<void> _loadMenu() async {
    if (!_cache.isMessMenuLoaded) {
      await _cache.fetchMessMenu();
      setState(() {});
    }
  }

  Future<void> _loadUserName() async {
    if (_userId == null) return;
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_userId)
          .get();
      if (userDoc.exists) {
        final data = userDoc.data();
        setState(() {
          _userName = data?['fullName'] ?? 'Anonymous';
        });
      }
    } catch (e) {
      print('Error loading user name: $e');
    }
  }

  String _getCurrentMonthYear() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  Future<void> _checkMonthlySubmission() async {
    if (_userId == null) {
      setState(() {
        _checkingSubmission = false;
      });
      return;
    }

    try {
      final currentMonth = _getCurrentMonthYear();
      final snapshot = await FirebaseFirestore.instance
          .collection('mess_reviews')
          .where('userId', isEqualTo: _userId)
          .where('monthYear', isEqualTo: currentMonth)
          .limit(1)
          .get();

      setState(() {
        _hasSubmittedThisMonth = snapshot.docs.isNotEmpty;
        _checkingSubmission = false;
      });
    } catch (e) {
      print('Error checking monthly submission: $e');
      setState(() {
        _checkingSubmission = false;
      });
    }
  }

  Future<void> _submitReview() async {
    if (_userId == null || _userName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to submit a review'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_suggestionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your review'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_hasSubmittedThisMonth) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You have already submitted a review this month'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final currentMonth = _getCurrentMonthYear();
      await FirebaseFirestore.instance.collection('mess_reviews').add({
        'userId': _userId,
        'userName': _userName,
        'review': _suggestionController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'monthYear': currentMonth,
      });

      setState(() {
        _hasSubmittedThisMonth = true;
        _suggestionController.clear();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review submitted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Error submitting review: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to submit review'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              child: const Padding(
                padding: EdgeInsets.only(top: 8.0),
                child: Text(
                  'Todays Mess Menu',
                  style: TextStyle(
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
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 120.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        PageRouteBuilder(
                          pageBuilder:
                              (context, animation, secondaryAnimation) =>
                                  const WeeklyMenuScreen(),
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
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff003d5c),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Weekly Menu'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    'https://res.cloudinary.com/dshjm6hcx/image/upload/v1761963142/image-removebg-preview_7_1_ww2fxo.png',
                    height: 140,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              !_cache.isMessMenuLoaded
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xff003d5c),
                      ),
                    )
                  : _cache.todayMenu == null
                  ? const Center(
                      child: Text(
                        'No menu available for today',
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    )
                  : Table(
                      columnWidths: const {
                        0: FlexColumnWidth(3),
                        1: FlexColumnWidth(2),
                      },
                      children: [
                        const TableRow(
                          children: [
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Text(
                                'Meal',
                                style: TextStyle(
                                  color: Color(0xff003d5c),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Text(
                                'Timings',
                                style: TextStyle(
                                  color: Color(0xff003d5c),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Breakfast',
                                    style: TextStyle(
                                      color: Color(0xff003d5c),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _cache.todayMenu!.breakfast,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                _cache.todayMenu!.breakfastTime,
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Lunch',
                                    style: TextStyle(
                                      color: Color(0xff003d5c),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _cache.todayMenu!.lunch,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                _cache.todayMenu!.lunchTime,
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Dinner',
                                    style: TextStyle(
                                      color: Color(0xff003d5c),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _cache.todayMenu!.dinner,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                _cache.todayMenu!.dinnerTime,
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
              const SizedBox(height: 24),
              const Divider(thickness: 1, color: Color(0xff003d5c)),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    'Monthly Review',
                    style: TextStyle(
                      color: Color(0xff003d5c),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_checkingSubmission)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xff003d5c),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _hasSubmittedThisMonth
                    ? 'You have already submitted your review for this month. New reviews allowed on 1st of next month.'
                    : 'Share your feedback about the mess service (once per month)',
                style: TextStyle(
                  color: _hasSubmittedThisMonth
                      ? Colors.orange
                      : Colors.grey.shade700,
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _suggestionController,
                enabled: !_hasSubmittedThisMonth,
                decoration: InputDecoration(
                  hintText: _hasSubmittedThisMonth
                      ? 'Review already submitted for this month'
                      : 'Share your thoughts about food quality, service, cleanliness...',
                  filled: true,
                  fillColor: _hasSubmittedThisMonth
                      ? Colors.grey.shade200
                      : Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 16,
                  ),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _hasSubmittedThisMonth ? null : _submitReview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff003d5c),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    disabledForegroundColor: Colors.grey.shade600,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    _hasSubmittedThisMonth ? 'Submitted' : 'Submit Review',
                    style: const TextStyle(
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
