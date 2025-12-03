import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import '../services/firebase_stripe_payment_service.dart';
import '../config/stripe_config.dart';

/// Payment screen using Firebase Cloud Functions for Stripe integration
///
/// This screen demonstrates how to:
/// 1. Create a PaymentIntent via Firebase Cloud Function
/// 2. Initialize Stripe PaymentSheet with the client secret
/// 3. Present the payment UI and handle the result
class FirebasePaymentScreen extends StatefulWidget {
  const FirebasePaymentScreen({super.key});

  @override
  State<FirebasePaymentScreen> createState() => _FirebasePaymentScreenState();
}

class _FirebasePaymentScreenState extends State<FirebasePaymentScreen> {
  final FirebaseStripePaymentService _paymentService =
      FirebaseStripePaymentService();

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _currencyController = TextEditingController(
    text: 'usd',
  );

  bool _isProcessing = false;
  String? _statusMessage;

  @override
  void dispose() {
    _amountController.dispose();
    _currencyController.dispose();
    super.dispose();
  }

  /// Process the payment end-to-end
  ///
  /// Steps:
  /// 1. Validate input
  /// 2. Create PaymentIntent via Cloud Function
  /// 3. Initialize PaymentSheet with returned client secret
  /// 4. Present PaymentSheet to user
  /// 5. Handle payment confirmation
  Future<void> _processPayment() async {
    // Validate amount
    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      setState(() {
        _statusMessage = 'Please enter a valid amount';
      });
      return;
    }

    final currency = _currencyController.text.trim();
    if (currency.isEmpty) {
      setState(() {
        _statusMessage = 'Please enter a currency code';
      });
      return;
    }

    setState(() {
      _isProcessing = true;
      _statusMessage = 'Creating payment intent...';
    });

    try {
      // Step 1: Create PaymentIntent via Firebase Cloud Function
      final result = await _paymentService.processPayment(
        amount: amount,
        currency: currency,
      );

      if (!result.success) {
        throw Exception(result.error ?? 'Payment intent creation failed');
      }

      setState(() {
        _statusMessage = 'Initializing payment sheet...';
      });

      // Step 2: Initialize PaymentSheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: result.clientSecret!,
          merchantDisplayName: 'Your App Name', // Change this
          style: ThemeMode.light,
          // Optional: Customize appearance
          appearance: const PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(primary: Color(0xff003d5c)),
          ),
        ),
      );

      setState(() {
        _statusMessage = 'Presenting payment sheet...';
      });

      // Step 3: Present PaymentSheet
      await Stripe.instance.presentPaymentSheet();

      // Step 4: Payment successful!
      setState(() {
        _isProcessing = false;
        _statusMessage = '✅ Payment successful!';
      });

      // Show success dialog
      if (mounted) {
        _showSuccessDialog();
      }
    } catch (e) {
      // Handle errors
      String errorMessage = 'Payment failed';

      if (e is StripeException) {
        // User cancelled or Stripe-specific error
        errorMessage = e.error.localizedMessage ?? 'Payment cancelled';
      } else {
        errorMessage = e.toString();
      }

      setState(() {
        _isProcessing = false;
        _statusMessage = '❌ $errorMessage';
      });

      // Show error dialog
      if (mounted) {
        _showErrorDialog(errorMessage);
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 32),
            SizedBox(width: 12),
            Text('Payment Successful'),
          ],
        ),
        content: const Text('Your payment has been processed successfully!'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Clear form
              _amountController.clear();
              setState(() {
                _statusMessage = null;
              });
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String error) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.error, color: Colors.red, size: 32),
            SizedBox(width: 12),
            Text('Payment Failed'),
          ],
        ),
        content: Text(error),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xff003d5c),
        foregroundColor: Colors.white,
        title: const Text('Firebase Stripe Payment'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Info card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        'Firebase Cloud Functions Payment',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'This payment is processed securely via Firebase Cloud '
                    'Functions. No backend server required!',
                    style: TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Amount input
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Amount',
                hintText: 'Enter amount (e.g., 10.00)',
                prefixIcon: const Icon(Icons.attach_money),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),

            const SizedBox(height: 16),

            // Currency input
            TextField(
              controller: _currencyController,
              decoration: InputDecoration(
                labelText: 'Currency',
                hintText: 'e.g., usd, eur, gbp',
                prefixIcon: const Icon(Icons.currency_exchange),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),

            const SizedBox(height: 24),

            // Pay button
            ElevatedButton(
              onPressed: _isProcessing ? null : _processPayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff003d5c),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
              child: _isProcessing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Pay with Stripe',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),

            const SizedBox(height: 16),

            // Status message
            if (_statusMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _statusMessage!.contains('✅')
                      ? Colors.green.shade50
                      : _statusMessage!.contains('❌')
                      ? Colors.red.shade50
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(
                    color: _statusMessage!.contains('✅')
                        ? Colors.green.shade900
                        : _statusMessage!.contains('❌')
                        ? Colors.red.shade900
                        : Colors.grey.shade900,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

            const SizedBox(height: 32),

            // Test card info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.credit_card, color: Colors.amber),
                      SizedBox(width: 8),
                      Text(
                        'Test Card Numbers',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildTestCardInfo('Success', '4242 4242 4242 4242'),
                  const SizedBox(height: 8),
                  _buildTestCardInfo('Decline', '4000 0000 0000 0002'),
                  const SizedBox(height: 8),
                  const Text(
                    'Use any future expiry date and any 3-digit CVC',
                    style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestCardInfo(String label, String cardNumber) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          cardNumber,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
        ),
      ],
    );
  }
}
