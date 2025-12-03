import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import '../services/direct_stripe_payment_service.dart';
import '../config/stripe_config.dart';

/// ⚠️ SECURITY WARNING - FOR TESTING ONLY ⚠️
///
/// This screen demonstrates direct Stripe integration by fetching
/// the SECRET KEY from Firestore and using it in the Flutter app.
///
/// 🚨 NEVER USE THIS APPROACH IN PRODUCTION! 🚨
///
/// This exposes your Stripe secret key and allows anyone to:
/// - Decompile your app and extract the key
/// - Create unauthorized charges
/// - Access sensitive payment data
///
/// ✅ For Production: Use Firebase Cloud Functions or a secure backend
class DirectStripePaymentScreen extends StatefulWidget {
  const DirectStripePaymentScreen({Key? key}) : super(key: key);

  @override
  State<DirectStripePaymentScreen> createState() =>
      _DirectStripePaymentScreenState();
}

class _DirectStripePaymentScreenState extends State<DirectStripePaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController(text: '10.00');
  final _currencyController = TextEditingController(text: 'usd');
  final _paymentService = DirectStripePaymentService();

  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _currencyController.dispose();
    super.dispose();
  }

  /// Process the payment using direct Stripe API calls
  Future<void> _processPayment() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Parse amount
      final amount = double.parse(_amountController.text);
      final amountInCents = (amount * 100).round();
      final currency = _currencyController.text.toLowerCase();

      // Show warning dialog before proceeding
      final proceed = await _showSecurityWarning();
      if (!proceed) {
        setState(() => _isLoading = false);
        return;
      }

      // Step 1: Create PaymentIntent using direct API call
      debugPrint('Creating PaymentIntent...');
      final paymentIntentData = await _paymentService.createPaymentIntent(
        amount: amountInCents,
        currency: currency,
        description: 'Test Payment',
        metadata: {'source': 'flutter_app', 'screen': 'direct_stripe_payment'},
      );

      final clientSecret = paymentIntentData['clientSecret'];
      debugPrint(
        'PaymentIntent created: ${paymentIntentData['paymentIntentId']}',
      );

      // Step 2: Initialize PaymentSheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Tenant App (TEST MODE)',
          style: ThemeMode.system,
          appearance: const PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(primary: Color(0xff003d5c)),
          ),
        ),
      );

      // Step 3: Present PaymentSheet
      await Stripe.instance.presentPaymentSheet();

      // Step 4: Payment succeeded
      if (mounted) {
        _showSuccessDialog(paymentIntentData);
      }
    } on StripeException catch (e) {
      debugPrint('Stripe error: ${e.error.message}');
      if (mounted) {
        _showErrorDialog(
          'Payment Failed',
          e.error.message ?? 'Unknown Stripe error',
        );
      }
    } catch (e) {
      debugPrint('Error: $e');
      if (mounted) {
        _showErrorDialog('Error', e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Show security warning before processing payment
  Future<bool> _showSecurityWarning() async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.warning, color: Colors.red, size: 28),
                SizedBox(width: 10),
                Text('Security Warning'),
              ],
            ),
            content: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '⚠️ TESTING MODE ONLY',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'This payment method fetches your Stripe SECRET KEY from Firestore and uses it directly in the app.',
                ),
                SizedBox(height: 8),
                Text(
                  '🚨 This is NOT SAFE for production because:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text('• Your secret key is exposed in the app'),
                Text('• Anyone can decompile and extract it'),
                Text('• Unauthorized charges can be made'),
                Text('• You violate PCI compliance'),
                SizedBox(height: 12),
                Text(
                  '✅ For production, use Firebase Cloud Functions or a secure backend server.',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                SizedBox(height: 12),
                Text('Continue with test payment?'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                child: const Text('I Understand - Test Only'),
              ),
            ],
          ),
        ) ??
        false;
  }

  /// Show success dialog
  void _showSuccessDialog(Map<String, dynamic> paymentData) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 10),
            Text('Payment Successful!'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your test payment was successful.',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              _buildInfoRow('Payment ID:', paymentData['paymentIntentId']),
              _buildInfoRow(
                'Amount:',
                '\$${(paymentData['amount'] / 100).toStringAsFixed(2)}',
              ),
              _buildInfoRow(
                'Currency:',
                paymentData['currency'].toString().toUpperCase(),
              ),
              const SizedBox(height: 16),
              const Text(
                '⚠️ Remember: This was a test transaction using an insecure method.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.orange,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff003d5c),
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Show error dialog
  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.error, color: Colors.red, size: 28),
            const SizedBox(width: 10),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Direct Stripe Payment (TEST)'),
        backgroundColor: const Color(0xff003d5c),
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Security Warning Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  border: Border.all(color: Colors.red, width: 2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.warning, color: Colors.red, size: 24),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '⚠️ TESTING ONLY - NOT PRODUCTION SAFE',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'This method exposes your Stripe secret key. Use only for testing!',
                      style: TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Amount Input
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '\$ ',
                  border: OutlineInputBorder(),
                  helperText: 'Enter amount in dollars (e.g., 10.00)',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) {
                    return 'Please enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Currency Input
              TextFormField(
                controller: _currencyController,
                decoration: const InputDecoration(
                  labelText: 'Currency',
                  border: OutlineInputBorder(),
                  helperText: 'e.g., usd, eur, gbp',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a currency';
                  }
                  if (value.length != 3) {
                    return 'Currency must be 3 letters (e.g., usd)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Pay Button
              ElevatedButton(
                onPressed: _isLoading ? null : _processPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff003d5c),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Text(
                        'Pay with Stripe',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              const SizedBox(height: 32),

              // Test Cards Info
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.credit_card, color: Colors.blue),
                        SizedBox(width: 10),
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
                    _buildTestCard(
                      '4242 4242 4242 4242',
                      'Success',
                      Colors.green,
                    ),
                    _buildTestCard(
                      '4000 0000 0000 9995',
                      'Declined',
                      Colors.red,
                    ),
                    _buildTestCard(
                      '4000 0025 0000 3155',
                      'Requires Authentication',
                      Colors.orange,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '• Use any future expiry date (e.g., 12/34)\n'
                      '• Use any 3-digit CVC\n'
                      '• Use any ZIP code',
                      style: TextStyle(fontSize: 13, color: Colors.black87),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Setup Instructions
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue),
                        SizedBox(width: 10),
                        Text(
                          'Setup Required',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Add your Stripe secret key to Firestore:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text('1. Go to Firebase Console → Firestore'),
                    const Text('2. Create collection: secret'),
                    const Text('3. Create document: StripeSecret'),
                    const Text('4. Add field: key = sk_test_...'),
                    const SizedBox(height: 12),
                    const Text(
                      '⚠️ Again: This is for testing only! Never expose your secret key in production.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.red,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTestCard(String number, String result, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              number,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: color),
            ),
            child: Text(
              result,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
