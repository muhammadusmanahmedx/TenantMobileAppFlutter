import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DemoDataService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Create standard fee templates in Firestore (run once to set up)
  Future<void> createFeeTemplates() async {
    try {
      final templates = [
        {
          'name': 'Mess Fee',
          'amount': 4000.0,
          'description': 'Monthly mess fee',
          'type': 'monthly',
          'isActive': true,
        },
        {
          'name': 'Hostel Fee',
          'amount': 3000.0,
          'description': 'Monthly hostel accommodation fee',
          'type': 'monthly',
          'isActive': true,
        },
        {
          'name': 'Laundry Fee',
          'amount': 7000.0,
          'description': 'Monthly laundry service fee',
          'type': 'monthly',
          'isActive': true,
        },
        {
          'name': 'Service Charge',
          'amount': 5000.0,
          'description': 'Monthly service and maintenance charge',
          'type': 'monthly',
          'isActive': true,
        },
      ];

      for (var template in templates) {
        // Check if template already exists
        final existing = await _firestore
            .collection('fee_templates')
            .where('name', isEqualTo: template['name'])
            .get();

        if (existing.docs.isEmpty) {
          await _firestore.collection('fee_templates').add(template);
          print('Created fee template: ${template['name']}');
        }
      }

      print('✅ Fee templates setup complete!');
    } catch (e) {
      print('Error creating fee templates: $e');
    }
  }

  /// Generate dues for a new user from fee templates
  Future<void> generateDuesForNewUser(String userId, String personalId) async {
    try {
      // Fetch all active fee templates
      final templatesSnapshot = await _firestore
          .collection('fee_templates')
          .where('isActive', isEqualTo: true)
          .get();

      if (templatesSnapshot.docs.isEmpty) {
        print('No fee templates found. Creating default templates...');
        await createFeeTemplates();
        return generateDuesForNewUser(userId, personalId);
      }

      // Get the last day of next month for due date
      final now = DateTime.now();
      final nextMonth = DateTime(now.year, now.month + 1, 1);
      final dueDate = DateTime(nextMonth.year, nextMonth.month + 1, 0);

      // Create dues from templates
      for (var doc in templatesSnapshot.docs) {
        final template = doc.data();

        // Check if this due already exists for this user
        final existingDue = await _firestore
            .collection('dues')
            .where('userId', isEqualTo: userId)
            .where('description', isEqualTo: template['name'])
            .where('isPaid', isEqualTo: false)
            .get();

        if (existingDue.docs.isEmpty) {
          await _firestore.collection('dues').add({
            'userId': userId,
            'personalId': personalId,
            'amount': template['amount'],
            'dueDate': dueDate.toIso8601String(),
            'fine': 0.0,
            'discount': 0.0,
            'isPaid': false,
            'paidDate': null,
            'description': template['name'],
          });
          print('Generated due: ${template['name']} for user $personalId');
        }
      }

      print('✅ Successfully generated dues for new user!');
    } catch (e) {
      print('Error generating dues: $e');
    }
  }

  /// Remove duplicate dues (cleanup utility)
  Future<void> removeDuplicateDues() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        print('Error: No user logged in');
        return;
      }

      final snapshot = await _firestore
          .collection('dues')
          .where('userId', isEqualTo: user.uid)
          .where('isPaid', isEqualTo: false)
          .get();

      // Group by description
      Map<String, List<QueryDocumentSnapshot>> grouped = {};
      for (var doc in snapshot.docs) {
        final description = doc.data()['description'] as String;
        if (!grouped.containsKey(description)) {
          grouped[description] = [];
        }
        grouped[description]!.add(doc);
      }

      int deletedCount = 0;
      // Keep only the first occurrence of each description
      for (var entry in grouped.entries) {
        if (entry.value.length > 1) {
          // Delete all but the first one
          for (int i = 1; i < entry.value.length; i++) {
            await entry.value[i].reference.delete();
            deletedCount++;
          }
        }
      }

      print('✅ Removed $deletedCount duplicate dues');
    } catch (e) {
      print('Error removing duplicates: $e');
    }
  }

  /// Remove all unpaid dues for the current user (for testing)
  Future<void> clearUnpaidDues() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        print('Error: No user logged in');
        return;
      }

      final snapshot = await _firestore
          .collection('dues')
          .where('userId', isEqualTo: user.uid)
          .where('isPaid', isEqualTo: false)
          .get();

      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }

      print('✅ Cleared ${snapshot.docs.length} unpaid dues');
    } catch (e) {
      print('Error clearing dues: $e');
    }
  }

  /// Create demo notifications (displayed to all users)
  Future<void> createDemoNotifications() async {
    try {
      final notifications = [
        {
          'text':
              'Last Date to pay Hostel Fees is 20/9/2023 for the month of September.',
          'seenBy': <String>[],
          'createdAt': Timestamp.now(),
        },
        {
          'text':
              'Your service request was completed yesterday. Head to the ticket section to provide your feedback!',
          'seenBy': <String>[],
          'createdAt': Timestamp.fromDate(
            DateTime.now().subtract(const Duration(hours: 5)),
          ),
        },
        {
          'text': 'Your mess has been turned off from 29/08/2023 to 5/09/2023.',
          'seenBy': <String>[],
          'createdAt': Timestamp.fromDate(
            DateTime.now().subtract(const Duration(days: 1)),
          ),
        },
        {
          'text':
              'Your Service request for house keeping on 30/08/2023 could not be completed. Kindly reschedule.',
          'seenBy': <String>[],
          'createdAt': Timestamp.fromDate(
            DateTime.now().subtract(const Duration(days: 2)),
          ),
        },
      ];

      for (var notification in notifications) {
        await _firestore.collection('notifications').add(notification);
      }

      print('✅ Created ${notifications.length} demo notifications');
    } catch (e) {
      print('Error creating demo notifications: $e');
    }
  }

  /// Create demo mess menu for the week
  Future<void> createDemoMessMenu() async {
    try {
      final weeklyMenu = [
        {
          'day': 'Monday',
          'dayOrder': 1,
          'breakfast': 'Aloo Paratha, Aam ka achar, Chai and Dahi',
          'lunch': 'Rajma curry, Roti, Raita, Rice and Salad',
          'dinner': 'Dal, Mix veg, Halwa, Rice and Salad',
          'breakfastTime': '8:00 AM - 9:00 AM',
          'lunchTime': '12:30 PM - 2:00 PM',
          'dinnerTime': '7:30 PM - 9:00 PM',
        },
        {
          'day': 'Tuesday',
          'dayOrder': 2,
          'breakfast': 'Poha, Chai, Fruits',
          'lunch': 'Chole, Rice, Roti, Salad',
          'dinner': 'Paneer curry, Roti, Rice, Salad',
          'breakfastTime': '8:00 AM - 9:00 AM',
          'lunchTime': '12:30 PM - 2:00 PM',
          'dinnerTime': '7:30 PM - 9:00 PM',
        },
        {
          'day': 'Wednesday',
          'dayOrder': 3,
          'breakfast': 'Upma, Chutney, Chai',
          'lunch': 'Kadhi, Rice, Roti, Salad',
          'dinner': 'Aloo Gobi, Roti, Rice, Salad',
          'breakfastTime': '8:00 AM - 9:00 AM',
          'lunchTime': '12:30 PM - 2:00 PM',
          'dinnerTime': '7:30 PM - 9:00 PM',
        },
        {
          'day': 'Thursday',
          'dayOrder': 4,
          'breakfast': 'Idli, Sambar, Chutney',
          'lunch': 'Dal Makhani, Rice, Roti, Salad',
          'dinner': 'Bhindi, Roti, Rice, Salad',
          'breakfastTime': '8:00 AM - 9:00 AM',
          'lunchTime': '12:30 PM - 2:00 PM',
          'dinnerTime': '7:30 PM - 9:00 PM',
        },
        {
          'day': 'Friday',
          'dayOrder': 5,
          'breakfast': 'Paratha, Chai, Curd',
          'lunch': 'Sambar, Rice, Roti, Salad',
          'dinner': 'Chana Masala, Roti, Rice, Salad',
          'breakfastTime': '8:00 AM - 9:00 AM',
          'lunchTime': '12:30 PM - 2:00 PM',
          'dinnerTime': '7:30 PM - 9:00 PM',
        },
        {
          'day': 'Saturday',
          'dayOrder': 6,
          'breakfast': 'Dosa, Sambar, Chutney',
          'lunch': 'Baingan Bharta, Rice, Roti, Salad',
          'dinner': 'Matar Paneer, Roti, Rice, Salad',
          'breakfastTime': '8:00 AM - 9:00 AM',
          'lunchTime': '12:30 PM - 2:00 PM',
          'dinnerTime': '7:30 PM - 9:00 PM',
        },
        {
          'day': 'Sunday',
          'dayOrder': 7,
          'breakfast': 'Chole Bhature, Chai, Fruits',
          'lunch': 'Dal Fry, Rice, Roti, Salad',
          'dinner': 'Kofta curry, Roti, Rice, Salad',
          'breakfastTime': '8:00 AM - 9:00 AM',
          'lunchTime': '12:30 PM - 2:00 PM',
          'dinnerTime': '7:30 PM - 9:00 PM',
        },
      ];

      for (var menu in weeklyMenu) {
        // Check if menu for this day already exists
        final existing = await _firestore
            .collection('mess')
            .where('dayOrder', isEqualTo: menu['dayOrder'])
            .get();

        if (existing.docs.isEmpty) {
          await _firestore.collection('mess').add(menu);
          print('✅ Created mess menu for ${menu['day']}');
        }
      }

      print('✅ Demo mess menu setup complete');
    } catch (e) {
      print('Error creating demo mess menu: $e');
    }
  }

  /// Initialize mess_reviews collection (creates collection structure)
  Future<void> initializeMessReviewsCollection() async {
    try {
      // Check if collection already has documents
      final existing = await _firestore
          .collection('mess_reviews')
          .limit(1)
          .get();

      if (existing.docs.isEmpty) {
        // Create a sample review to initialize the collection
        // This can be deleted later if needed
        await _firestore.collection('mess_reviews').add({
          'userId': 'sample_user',
          'userName': 'Sample User',
          'review': 'This is a sample review to initialize the collection.',
          'createdAt': FieldValue.serverTimestamp(),
          'monthYear': DateTime.now().toString().substring(0, 7), // YYYY-MM
        });
        print('✅ Initialized mess_reviews collection');
      } else {
        print('ℹ️ mess_reviews collection already exists');
      }
    } catch (e) {
      print('Error initializing mess_reviews collection: $e');
    }
  }
}
