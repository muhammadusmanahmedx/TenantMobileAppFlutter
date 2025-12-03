import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/due.dart';
import '../models/mess_menu.dart';

class DataCacheService {
  static final DataCacheService _instance = DataCacheService._internal();
  factory DataCacheService() => _instance;
  DataCacheService._internal();

  // Cache storage
  Map<String, dynamic>? _userData;
  String? _hostelName;
  List<Due> _dues = [];
  List<MessMenu> _weeklyMenu = [];
  MessMenu? _todayMenu;
  bool _hasUnreadNotifications = false;
  final ValueNotifier<bool> _unreadNotificationsNotifier = ValueNotifier<bool>(
    false,
  );
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _notificationsSubscription;
  Future<void>? _preloadFuture;

  // Loading states
  bool _userDataLoaded = false;
  bool _messMenuLoaded = false;
  bool _notificationsChecked = false;

  // Getters
  Map<String, dynamic>? get userData => _userData;
  String? get hostelName => _hostelName;
  List<Due> get dues => _dues;
  List<MessMenu> get weeklyMenu => _weeklyMenu;
  MessMenu? get todayMenu => _todayMenu;
  bool get hasUnreadNotifications => _hasUnreadNotifications;
  ValueNotifier<bool> get unreadNotificationsNotifier =>
      _unreadNotificationsNotifier;

  bool get isUserDataLoaded => _userDataLoaded;
  bool get isMessMenuLoaded => _messMenuLoaded;

  // Fetch user data (home screen data)
  Future<void> fetchUserData({bool force = false}) async {
    if (_userDataLoaded && !force) return; // Already loaded

    try {
      final user = FirebaseAuth.instance.currentUser;
      debugPrint('fetchUserData: user=${user?.uid}');

      if (user != null) {
        final results = await Future.wait([
          FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
          FirebaseFirestore.instance
              .collection('dues')
              .where('userId', isEqualTo: user.uid)
              .get(),
        ]);

        final userDoc = results[0] as DocumentSnapshot;
        final duesSnapshot = results[1] as QuerySnapshot;

        debugPrint('fetchUserData: userDoc.exists=${userDoc.exists}');
        debugPrint('fetchUserData: dues count=${duesSnapshot.docs.length}');

        if (userDoc.exists) {
          _userData = userDoc.data() as Map<String, dynamic>?;
          debugPrint('fetchUserData: userData=$_userData');

          if (_userData?['hostelId'] != null) {
            final hostelDoc = await FirebaseFirestore.instance
                .collection('hostels')
                .doc(_userData!['hostelId'])
                .get();
            if (hostelDoc.exists) {
              _hostelName = hostelDoc.data()?['name'];
              debugPrint('fetchUserData: hostelName=$_hostelName');
            } else {
              debugPrint('fetchUserData: hostel document not found');
            }
          } else {
            debugPrint('fetchUserData: no hostelId in user data');
          }

          _dues = duesSnapshot.docs
              .map(
                (doc) =>
                    Due.fromMap(doc.data() as Map<String, dynamic>, doc.id),
              )
              .toList();
          _dues.sort((a, b) => a.dueDate.compareTo(b.dueDate));
          _userDataLoaded = true;
          debugPrint('fetchUserData: Successfully loaded user data');
        } else {
          debugPrint(
            'fetchUserData: user document does not exist in Firestore',
          );
          _userDataLoaded = false;
        }
      } else {
        debugPrint('fetchUserData: no authenticated user');
      }
    } catch (e, stackTrace) {
      debugPrint('Error fetching user data: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  // Fetch mess menu (today's and weekly)
  Future<void> fetchMessMenu() async {
    if (_messMenuLoaded) return; // Already loaded

    try {
      debugPrint('fetchMessMenu: starting');
      final now = DateTime.now();
      final dayOfWeek = now.weekday;

      final results = await Future.wait([
        FirebaseFirestore.instance
            .collection('mess')
            .where('dayOrder', isEqualTo: dayOfWeek)
            .limit(1)
            .get(),
        FirebaseFirestore.instance.collection('mess').orderBy('dayOrder').get(),
      ]);

      final todaySnapshot = results[0] as QuerySnapshot;
      final weeklySnapshot = results[1] as QuerySnapshot;

      if (todaySnapshot.docs.isNotEmpty) {
        _todayMenu = MessMenu.fromMap(
          todaySnapshot.docs.first.data() as Map<String, dynamic>,
          todaySnapshot.docs.first.id,
        );
      }

      _weeklyMenu = weeklySnapshot.docs
          .map(
            (doc) =>
                MessMenu.fromMap(doc.data() as Map<String, dynamic>, doc.id),
          )
          .toList();

      _messMenuLoaded = true;
    } catch (e) {
      print('Error fetching mess menu: $e');
    }
  }

  // Check unread notifications
  Future<void> checkUnreadNotifications() async {
    if (_notificationsChecked) return;

    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    final completer = Completer<void>();

    _notificationsSubscription?.cancel();
    _notificationsSubscription = FirebaseFirestore.instance
        .collection('notifications')
        .snapshots()
        .listen(
          (snapshot) {
            bool hasUnread = false;
            for (var doc in snapshot.docs) {
              final data = doc.data();
              final seenByMap = data['seenBy'] as Map<String, dynamic>?;
              final isSeen = seenByMap?[userId] ?? data['seen'] ?? false;
              if (!isSeen) {
                hasUnread = true;
                break;
              }
            }

            _hasUnreadNotifications = hasUnread;
            _unreadNotificationsNotifier.value = hasUnread;

            if (!completer.isCompleted) {
              completer.complete();
            }
          },
          onError: (error) {
            if (!completer.isCompleted) {
              completer.complete();
            }
            print('Error checking unread notifications: $error');
          },
        );

    _notificationsChecked = true;
    return completer.future;
  }

  // Refresh specific data
  Future<void> refreshUserData() async {
    _userDataLoaded = false;
    await fetchUserData(force: true);
  }

  Future<void> refreshMessMenu() async {
    _messMenuLoaded = false;
    await fetchMessMenu();
  }

  Future<void> refreshNotifications() async {
    await _notificationsSubscription?.cancel();
    _notificationsSubscription = null;
    _notificationsChecked = false;
    await checkUnreadNotifications();
  }

  Future<void> preloadAllData() {
    _preloadFuture ??=
        Future.wait([
              fetchUserData(),
              fetchMessMenu(),
              checkUnreadNotifications(),
            ])
            .catchError((error) {
              print('Error preloading data: $error');
              return <void>[];
            })
            .whenComplete(() {
              _preloadFuture = null;
            });

    return _preloadFuture!;
  }

  // Clear all cache
  void clearCache() {
    _userData = null;
    _hostelName = null;
    _dues = [];
    _weeklyMenu = [];
    _todayMenu = null;
    _hasUnreadNotifications = false;
    _unreadNotificationsNotifier.value = false;
    _notificationsSubscription?.cancel();
    _notificationsSubscription = null;
    _userDataLoaded = false;
    _messMenuLoaded = false;
    _notificationsChecked = false;
  }
}
