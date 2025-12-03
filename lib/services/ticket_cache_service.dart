import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class TicketCacheService {
  TicketCacheService._internal();
  static final TicketCacheService _instance = TicketCacheService._internal();
  factory TicketCacheService() => _instance;

  final ValueNotifier<List<Map<String, dynamic>>> ticketsNotifier =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  bool _initialized = false;

  final List<Map<String, dynamic>> _demoTickets = [
    {
      'service': 'Electrician',
      'details': 'Room light not working',
      'id': 'DEMO12345',
      'generatedOn': DateTime.now().subtract(const Duration(days: 2)),
      'expectedBy': DateTime.now().subtract(const Duration(days: 1)),
      'status': 'Completed',
      'responseDetails':
          'Fixed the issue with the wiring. Replaced the faulty switch.',
      'feedbackRating': 0,
      'feedback': '',
      'hasReviewed': false,
      'isDemo': true,
    },
    {
      'service': 'Plumber',
      'details': 'Bathroom tap leaking',
      'id': 'DEMO12346',
      'generatedOn': DateTime.now().subtract(const Duration(days: 3)),
      'expectedBy': DateTime.now().subtract(const Duration(days: 2)),
      'status': 'Completed',
      'responseDetails': 'Replaced the tap washer and fixed the leak.',
      'feedbackRating': 5,
      'feedback': 'Excellent service! Very professional and quick.',
      'hasReviewed': true,
      'isDemo': true,
    },
  ];

  List<Map<String, dynamic>> get tickets => ticketsNotifier.value;

  Future<void> initialize() async {
    if (_initialized) return;

    // Show demo tickets immediately
    ticketsNotifier.value = List.from(_demoTickets);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    _initialized = true;

    _subscription = FirebaseFirestore.instance
        .collection('tickets')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .listen(
          (snapshot) {
            final dbTickets = snapshot.docs.map((doc) {
              final data = doc.data();
              return {
                'service': data['service'] ?? '',
                'details': data['details'] ?? '',
                'id': data['id'] ?? doc.id,
                'generatedOn':
                    (data['generatedOn'] as Timestamp?)?.toDate() ??
                    DateTime.now(),
                'expectedBy':
                    (data['expectedBy'] as Timestamp?)?.toDate() ??
                    DateTime.now(),
                'status': data['status'] ?? 'Pending',
                'responseDetails': data['responseDetails'] ?? '',
                'feedbackRating': data['feedbackRating'] ?? 0,
                'feedback': data['feedback'] ?? '',
                'hasReviewed': data['hasReviewed'] ?? false,
                'docId': doc.id,
                'isDemo': false,
              };
            }).toList();

            dbTickets.sort((a, b) {
              final dateA = a['generatedOn'] as DateTime;
              final dateB = b['generatedOn'] as DateTime;
              return dateB.compareTo(dateA);
            });

            ticketsNotifier.value = [...dbTickets, ..._demoTickets];
          },
          onError: (error) {
            debugPrint('Error loading tickets: $error');
            ticketsNotifier.value = List.from(_demoTickets);
          },
        );
  }

  Future<void> refresh() async {
    await disposeListener();
    _initialized = false;
    await initialize();
  }

  Future<void> disposeListener() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
