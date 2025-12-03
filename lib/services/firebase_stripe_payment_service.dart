import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Service for handling Stripe payments via Firebase Cloud Functions
///
/// This service replaces the need for a separate backend server by using
/// Firebase Cloud Functions to securely create PaymentIntents server-side.
class FirebaseStripePaymentService {
  static final FirebaseStripePaymentService _instance =
      FirebaseStripePaymentService._internal();

  factory FirebaseStripePaymentService() => _instance;

  FirebaseStripePaymentService._internal();

  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  /// Creates a PaymentIntent via Firebase Cloud Function
  ///
  /// [amount] - Amount in smallest currency unit (cents for USD)
  /// [currency] - Currency code (e.g., 'usd', 'eur')
  /// [customerId] - Optional: Existing Stripe customer ID
  ///
  /// Returns a Map containing:
  /// - clientSecret: String - Used to initialize PaymentSheet
  /// - paymentIntentId: String - The PaymentIntent ID for tracking
  ///
  /// Throws an exception if:
  /// - User is not authenticated
  /// - Invalid parameters provided
  /// - Cloud Function execution fails
  Future<Map<String, dynamic>> createPaymentIntent({
    required double amount,
    required String currency,
    String? customerId,
  }) async {
    try {
      // Verify user is authenticated
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User must be authenticated to create payment intent');
      }

      // Convert amount to integer (cents)
      final amountInCents = (amount * 100).round();

      // Call the Firebase Cloud Function
      final callable = _functions.httpsCallable('createPaymentIntent');

      final result = await callable.call({
        'amount': amountInCents,
        'currency': currency.toLowerCase(),
        if (customerId != null) 'customerId': customerId,
      });

      // Extract data from response
      final data = result.data as Map<String, dynamic>;

      if (data['clientSecret'] == null) {
        throw Exception('Failed to retrieve client secret from payment intent');
      }

      return {
        'clientSecret': data['clientSecret'] as String,
        'paymentIntentId': data['paymentIntentId'] as String,
      };
    } on FirebaseFunctionsException catch (e) {
      // Handle Firebase Functions specific errors
      throw Exception(
        'Payment intent creation failed: ${e.code} - ${e.message}',
      );
    } catch (e) {
      // Handle other errors
      throw Exception('Payment intent creation failed: $e');
    }
  }

  /// Creates or retrieves a Stripe Customer ID for the current user
  ///
  /// This is useful for:
  /// - Storing payment methods for future use
  /// - Tracking customer payment history
  /// - Implementing subscription features
  ///
  /// Returns the Stripe Customer ID as a String
  Future<String> getOrCreateCustomer() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User must be authenticated');
      }

      final callable = _functions.httpsCallable('createStripeCustomer');
      final result = await callable.call({'email': user.email});

      final data = result.data as Map<String, dynamic>;
      return data['customerId'] as String;
    } on FirebaseFunctionsException catch (e) {
      throw Exception('Failed to create customer: ${e.code} - ${e.message}');
    } catch (e) {
      throw Exception('Failed to create customer: $e');
    }
  }

  /// Example: Process a payment with amount and complete with PaymentSheet
  ///
  /// This is a helper method that combines payment intent creation
  /// with error handling for common use cases.
  ///
  /// Returns true if payment was successful, false otherwise
  Future<PaymentIntentResult> processPayment({
    required double amount,
    required String currency,
    String? customerId,
  }) async {
    try {
      // Step 1: Create PaymentIntent via Cloud Function
      final paymentData = await createPaymentIntent(
        amount: amount,
        currency: currency,
        customerId: customerId,
      );

      return PaymentIntentResult(
        success: true,
        clientSecret: paymentData['clientSecret']!,
        paymentIntentId: paymentData['paymentIntentId']!,
      );
    } catch (e) {
      return PaymentIntentResult(success: false, error: e.toString());
    }
  }
}

/// Result model for payment intent operations
class PaymentIntentResult {
  final bool success;
  final String? clientSecret;
  final String? paymentIntentId;
  final String? error;

  PaymentIntentResult({
    required this.success,
    this.clientSecret,
    this.paymentIntentId,
    this.error,
  });
}
