import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// ⚠️ SECURITY WARNING - FOR TESTING ONLY ⚠️
///
/// This service fetches the Stripe SECRET KEY from Firestore and uses it
/// directly in the Flutter app to create PaymentIntents.
///
/// 🚨 NEVER USE THIS IN PRODUCTION! 🚨
///
/// Why this is insecure:
/// 1. The Stripe SECRET KEY is exposed in the client app
/// 2. Anyone can decompile your app and extract the key
/// 3. The key can be used to create unauthorized charges
/// 4. You could lose money and violate PCI compliance
///
/// ✅ For Production: Use Firebase Cloud Functions or a backend server
/// to keep your secret key safe on the server side.
///
/// This code is ONLY for testing and educational purposes.
class DirectStripePaymentService {
  static final DirectStripePaymentService _instance =
      DirectStripePaymentService._internal();

  factory DirectStripePaymentService() => _instance;

  DirectStripePaymentService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _cachedSecretKey;

  /// Fetches the Stripe secret key from Firestore
  ///
  /// ⚠️ WARNING: This exposes your secret key in the client app!
  /// Only use for testing purposes!
  Future<String> _getStripeSecretKey() async {
    // Return cached key if available
    if (_cachedSecretKey != null) {
      return _cachedSecretKey!;
    }

    try {
      // Fetch from Firestore: secret/cgqrg4Mf4vJqZ0y40ELO
      final doc = await _firestore
          .collection('secret')
          .doc('cgqrg4Mf4vJqZ0y40ELO')
          .get();

      if (!doc.exists) {
        throw Exception(
          'Stripe secret not found in Firestore.\n'
          'Please add it to: secret/cgqrg4Mf4vJqZ0y40ELO with field "StripeSecret"',
        );
      }

      // Get the StripeSecret field
      final data = doc.data()!;
      final secretKey = data['StripeSecret'];

      if (secretKey == null || secretKey.toString().isEmpty) {
        throw Exception('Stripe secret key field is empty in Firestore');
      }

      // Cache the key for subsequent requests
      _cachedSecretKey = secretKey.toString();
      return _cachedSecretKey!;
    } catch (e) {
      throw Exception('Failed to fetch Stripe secret key: $e');
    }
  }

  /// Creates a PaymentIntent directly using Stripe API
  ///
  /// ⚠️ WARNING: This uses the SECRET KEY from the client side!
  /// Only use for testing purposes!
  ///
  /// [amount] - Amount in the currency's smallest unit (e.g., cents for USD)
  /// [currency] - Currency code (e.g., 'usd', 'eur', 'gbp')
  /// [description] - Optional description for the payment
  /// [metadata] - Optional metadata to attach to the payment
  ///
  /// Returns a Map containing:
  /// - clientSecret: String - Used to initialize PaymentSheet
  /// - paymentIntentId: String - The PaymentIntent ID
  /// - amount: int - The payment amount
  /// - currency: String - The currency code
  Future<Map<String, dynamic>> createPaymentIntent({
    required int amount,
    required String currency,
    String? description,
    Map<String, String>? metadata,
  }) async {
    try {
      // Verify user is authenticated
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User must be authenticated to create payment');
      }

      // Validate parameters
      if (amount <= 0) {
        throw Exception('Amount must be greater than 0');
      }

      if (currency.isEmpty) {
        throw Exception('Currency is required');
      }

      // Get the Stripe secret key from Firestore
      final secretKey = await _getStripeSecretKey();

      // Prepare metadata with user info
      final paymentMetadata = {
        'userId': user.uid,
        'userEmail': user.email ?? 'N/A',
        ...?metadata,
      };

      // Prepare request body
      final requestBody = {
        'amount': amount.toString(),
        'currency': currency.toLowerCase(),
        'automatic_payment_methods[enabled]': 'true',
        if (description != null) 'description': description,
      };

      // Add metadata fields
      paymentMetadata.forEach((key, value) {
        requestBody['metadata[$key]'] = value;
      });

      // Make request to Stripe API
      final response = await http.post(
        Uri.parse('https://api.stripe.com/v1/payment_intents'),
        headers: {
          'Authorization': 'Bearer $secretKey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: requestBody,
      );

      if (response.statusCode != 200) {
        final error = json.decode(response.body);
        throw Exception(
          'Stripe API Error: ${error['error']?['message'] ?? 'Unknown error'}',
        );
      }

      final paymentIntent = json.decode(response.body);

      return {
        'clientSecret': paymentIntent['client_secret'],
        'paymentIntentId': paymentIntent['id'],
        'amount': paymentIntent['amount'],
        'currency': paymentIntent['currency'],
      };
    } catch (e) {
      throw Exception('Failed to create payment intent: $e');
    }
  }

  /// Creates or retrieves a Stripe Customer
  ///
  /// ⚠️ WARNING: Uses SECRET KEY from client side - testing only!
  ///
  /// Returns the Stripe customer ID
  Future<String> getOrCreateCustomer() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User must be authenticated');
      }

      // Check if customer ID exists in Firestore
      final userDoc = await _firestore.collection('users').doc(user.uid).get();

      if (userDoc.exists && userDoc.data()?['stripeCustomerId'] != null) {
        return userDoc.data()!['stripeCustomerId'];
      }

      // Create new customer
      final secretKey = await _getStripeSecretKey();

      final response = await http.post(
        Uri.parse('https://api.stripe.com/v1/customers'),
        headers: {
          'Authorization': 'Bearer $secretKey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {'email': user.email ?? '', 'metadata[firebaseUID]': user.uid},
      );

      if (response.statusCode != 200) {
        final error = json.decode(response.body);
        throw Exception(
          'Failed to create customer: ${error['error']?['message']}',
        );
      }

      final customer = json.decode(response.body);
      final customerId = customer['id'];

      // Save customer ID to Firestore
      await _firestore.collection('users').doc(user.uid).set({
        'stripeCustomerId': customerId,
      }, SetOptions(merge: true));

      return customerId;
    } catch (e) {
      throw Exception('Failed to get/create customer: $e');
    }
  }

  /// Clears the cached secret key
  /// Call this when testing different configurations
  void clearCache() {
    _cachedSecretKey = null;
  }
}
