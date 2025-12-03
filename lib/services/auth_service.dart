import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'demo_data_service.dart';
import 'cloudinary_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CloudinaryService _cloudinary = CloudinaryService();

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign in with email and password
  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return {'success': true, 'user': result.user};
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'No user found with this email.';
          break;
        case 'wrong-password':
          message = 'Wrong password provided.';
          break;
        case 'invalid-email':
          message = 'The email address is not valid.';
          break;
        case 'user-disabled':
          message = 'This user account has been disabled.';
          break;
        default:
          message = 'An error occurred. Please try again.';
      }
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred.'};
    }
  }

  // Generate unique personal ID
  Future<String> _generatePersonalId() async {
    final counterDoc = await _firestore
        .collection('counters')
        .doc('userCounter')
        .get();

    int counter = 1;
    if (counterDoc.exists) {
      counter = (counterDoc.data()?['count'] ?? 0) + 1;
    }

    await _firestore.collection('counters').doc('userCounter').set({
      'count': counter,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Format: TEN-YYYYMMDD-XXXXX (e.g., TEN-20250127-00001)
    final dateStr = DateTime.now()
        .toIso8601String()
        .substring(0, 10)
        .replaceAll('-', '');
    final personalId = 'TEN-$dateStr-${counter.toString().padLeft(5, '0')}';
    return personalId;
  }

  // Register with email and password
  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String name,
    required String rollNo,
    required String university,
    required String fieldOfStudy,
    required String? hostelId,
    required String dob,
    required String contact,
    String? emergencyContact,
    String? emergencyName,
    String? emergencyRelationship,
    String? roomId,
    dynamic profileImage,
    dynamic cnicFrontImage,
    dynamic cnicBackImage,
  }) async {
    try {
      print('Starting registration for $email');
      // Create user in Firebase Auth
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? user = result.user;
      if (user != null) {
        print('User created: ${user.uid}');
        // Generate unique personal ID
        final personalId = await _generatePersonalId();
        print('Generated personalId: $personalId');
        // Update display name
        await user.updateDisplayName(name);

        // --- Upload images to Cloudinary and get URLs ---
        late String profileImageUrl;
        late String cnicFrontImageUrl;
        late String cnicBackImageUrl;

        // Profile Image
        if (profileImage == null) {
          print('❌ Profile image is null');
          throw Exception('Profile image is required.');
        }
        profileImageUrl =
            await _cloudinary.uploadProfileImage(profileImage, user.uid) ?? '';
        print('Profile URL: $profileImageUrl');
        if (profileImageUrl.isEmpty)
          throw Exception('Profile image upload failed.');

        // CNIC Front
        if (cnicFrontImage == null) {
          print('❌ CNIC front image is null');
          throw Exception('CNIC front image is required.');
        }
        cnicFrontImageUrl =
            await _cloudinary.uploadCnicFrontImage(cnicFrontImage, user.uid) ??
            '';
        print('Front CNIC URL: $cnicFrontImageUrl');
        if (cnicFrontImageUrl.isEmpty)
          throw Exception('CNIC front image upload failed.');

        // CNIC Back
        if (cnicBackImage == null) {
          print('❌ CNIC back image is null');
          throw Exception('CNIC back image is required.');
        }
        cnicBackImageUrl =
            await _cloudinary.uploadCnicBackImage(cnicBackImage, user.uid) ??
            '';
        print('Back CNIC URL: $cnicBackImageUrl');
        if (cnicBackImageUrl.isEmpty)
          throw Exception('CNIC back image upload failed.');

        // --- Only now write to Firestore ---
        print('Writing user document to Firestore...');
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'personalId': personalId,
          'name': name,
          'email': email,
          'rollNo': rollNo,
          'university': university,
          'fieldOfStudy': fieldOfStudy,
          'hostelId': hostelId,
          'roomId': roomId,
          'dob': dob,
          'contact': contact,
          'emergencyContact': emergencyContact,
          'emergencyName': emergencyName,
          'emergencyRelationship': emergencyRelationship,
          'profileImageUrl': profileImageUrl,
          'cnicFrontImageUrl': cnicFrontImageUrl,
          'cnicBackImageUrl': cnicBackImageUrl,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        print('✅ User document created successfully');

        // Generate initial dues from fee templates
        print('Generating initial dues...');
        final demoService = DemoDataService();
        await demoService.generateDuesForNewUser(user.uid, personalId);

        print('✅ Initial dues generated successfully');

        // Wait a moment to ensure Firestore has propagated the data
        await Future.delayed(const Duration(milliseconds: 500));

        return {'success': true, 'user': user, 'personalId': personalId};
      }

      print('Failed to create user: result.user is null');
      return {'success': false, 'message': 'Failed to create user.'};
    } on FirebaseAuthException catch (e) {
      print('FirebaseAuthException: ${e.code} - ${e.message}');
      String message;
      switch (e.code) {
        case 'weak-password':
          message = 'The password provided is too weak.';
          break;
        case 'email-already-in-use':
          message = 'An account already exists for this email.';
          break;
        case 'invalid-email':
          message = 'The email address is not valid.';
          break;
        default:
          message = 'An error occurred during registration.';
      }
      return {'success': false, 'message': message};
    } catch (e, stack) {
      print('❌ Registration error: $e');
      print(stack);
      return {'success': false, 'message': 'An unexpected error occurred.'};
    }
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Get user data from Firestore
  Future<Map<String, dynamic>?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(uid)
          .get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>?;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Update user data
  Future<bool> updateUserData(String uid, Map<String, dynamic> data) async {
    try {
      await _firestore.collection('users').doc(uid).update(data);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Send password reset email
  Future<Map<String, dynamic>> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return {
        'success': true,
        'message': 'Password reset email sent. Please check your inbox.',
      };
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'No user found with this email.';
          break;
        case 'invalid-email':
          message = 'The email address is not valid.';
          break;
        default:
          message = 'Failed to send password reset email.';
      }
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred.'};
    }
  }
}
