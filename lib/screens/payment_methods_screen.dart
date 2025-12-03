import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../config/stripe_config.dart';
import '../services/direct_stripe_payment_service.dart';
import '../services/data_cache_service.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  final TextEditingController _amountController = TextEditingController();
  double _totalDues = 0.0;

  Widget _buildStripeCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xff003d5c), width: 2),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xff635bff).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.payments_outlined,
            color: Color(0xff635bff),
            size: 32,
          ),
        ),
        title: const Text(
          'Stripe (Card)',
          style: TextStyle(
            color: Color(0xff003d5c),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        subtitle: const Text(
          'Secure card payments handled by Stripe.',
          style: TextStyle(fontSize: 14),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xff635bff).withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'Stripe',
            style: TextStyle(
              color: Color(0xff635bff),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  final GlobalKey<FormState> _stripeFormKey = GlobalKey<FormState>();
  String _currency = 'pkr';
  bool _isProcessing = false;
  String? _statusMessage;
  bool? _lastPaymentSuccess;

  bool get _stripeReady =>
      StripeConfig.hasPublishableKey && StripeConfig.hasBackend;

  @override
  void initState() {
    super.initState();
    _fetchAndSetTotalDues();
  }

  Future<void> _fetchAndSetTotalDues() async {
    await DataCacheService().fetchUserData();
    final dues = DataCacheService().dues;
    double total = 0.0;
    for (final due in dues) {
      total += due.totalAmount;
    }
    setState(() {
      _totalDues = total;
      _amountController.text = total > 0 ? total.toStringAsFixed(2) : '';
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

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
                  'Payment Methods',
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
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            _buildStripeCard(),
            const SizedBox(height: 16),
            _buildStripeForm(),
            if (_statusMessage != null) ...[
              const SizedBox(height: 16),
              _buildStatusBanner(),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _handleProceed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff003d5c),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isProcessing
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Text(
                        'Pay with Stripe',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleProceed() {
    if (kIsWeb) {
      _showInfoSnack(
        'Stripe payments are not supported on web. Please use the mobile app (iOS/Android).',
      );
      return;
    }

    if (!_stripeReady) {
      _showInfoSnack(
        'Stripe keys missing. Run with --dart-define STRIPE_PUBLISHABLE_KEY and configure STRIPE_BACKEND_URL.',
      );
      return;
    }
    _payWithStripe();
  }

  Future<void> _payWithStripe() async {
    if (!_stripeFormKey.currentState!.validate()) {
      return;
    }

    if (_totalDues <= 0) {
      _showInfoSnack('No dues to pay');
      return;
    }

    // Skip security warning, proceed directly
    FocusScope.of(context).unfocus();
    final amount = _totalDues;
    final amountInMinorUnits = (amount * 100).round();

    setState(() {
      _isProcessing = true;
      _statusMessage = null;
    });

    try {
      // Create payment intent using DirectStripePaymentService
      final paymentIntentData = await DirectStripePaymentService()
          .createPaymentIntent(amount: amountInMinorUnits, currency: _currency);

      // Initialize payment sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: paymentIntentData['clientSecret'],
          merchantDisplayName: 'Tenant Hostels',
          style: ThemeMode.light,
          appearance: const PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              background: Colors.white,
              primary: Color(0xff003d5c),
              componentBackground: Colors.white,
              componentBorder: Colors.grey,
              componentDivider: Colors.grey,
              primaryText: Colors.black,
              secondaryText: Colors.grey,
              componentText: Colors.black,
              placeholderText: Colors.grey,
            ),
          ),
          primaryButtonLabel:
              'Pay PKR ${(amountInMinorUnits / 100).toStringAsFixed(2)}',
        ),
      );

      // Present payment sheet
      await Stripe.instance.presentPaymentSheet();

      if (!mounted) return;

      // Show success dialog
      _showSuccessDialog({
        'paymentIntentId': paymentIntentData['id'],
        'amount': amountInMinorUnits,
        'currency': _currency,
      });

      setState(() {
        _statusMessage =
            'Payment successful. A receipt will be emailed shortly.';
        _lastPaymentSuccess = true;
        _amountController.text = '';
      });
    } on StripeException catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = e.error.message ?? 'Payment cancelled';
        _lastPaymentSuccess = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Payment error: $e';
        _lastPaymentSuccess = false;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  /// Show payment success dialog
  void _showSuccessDialog(Map<String, dynamic> paymentData) {
    _storeTransaction(paymentData);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Payment Successful!',
                style: TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.8,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your payment was successful.',
                  style: TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 16),
                _buildInfoRow(
                  'Payment ID:',
                  paymentData['paymentIntentId'] ?? '',
                ),
                _buildInfoRow(
                  'Amount:',
                  'PKR ${((paymentData['amount'] ?? 0) / 100).toStringAsFixed(2)}',
                ),
                _buildInfoRow(
                  'Currency:',
                  (paymentData['currency'] ?? '').toString().toUpperCase(),
                ),
                const SizedBox(height: 16),
                const Text(
                  '⚠️ This was a test transaction.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.orange,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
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

  Future<void> _storeTransaction(Map<String, dynamic> paymentData) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      final now = DateTime.now();
      final doc = {
        'userId': user.uid,
        'amount': paymentData['amount'],
        'currency': paymentData['currency'],
        'paymentIntentId': paymentData['paymentIntentId'],
        'date': now.toIso8601String(),
        'day': _weekdayString(now.weekday),
        'createdAt': FieldValue.serverTimestamp(),
      };
      await FirebaseFirestore.instance.collection('transactions').add(doc);

      // Mark all unpaid dues as paid
      final dues = DataCacheService().dues;
      final batch = FirebaseFirestore.instance.batch();
      for (final due in dues) {
        if (!due.isPaid) {
          final dueRef = FirebaseFirestore.instance
              .collection('dues')
              .doc(due.id);
          batch.update(dueRef, {
            'isPaid': true,
            'paidDate': now.toIso8601String(),
          });
        }
      }
      await batch.commit();

      // Clear cache to force refresh
      DataCacheService().clearCache();
    } catch (e) {
      debugPrint('Failed to store transaction: $e');
    }
  }

  String _weekdayString(int weekday) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[(weekday - 1) % 7];
  }

  /// Build info row widget
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(value, style: const TextStyle(fontSize: 14)),
          ),
        ],
      ),
    );
  }

  Widget _buildStripeForm() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Form(
        key: _stripeFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Payment details',
              style: TextStyle(
                color: Color(0xff003d5c),
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountController,
              enabled: false,
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: '${_currency.toUpperCase()} ',
                border: const OutlineInputBorder(),
                filled: true,
                fillColor: Colors.grey.shade100,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              enabled: false,
              initialValue: _currency.toUpperCase(),
              decoration: const InputDecoration(
                labelText: 'Currency',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (!_stripeReady)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: const Text(
                  'Add STRIPE_PUBLISHABLE_KEY and STRIPE_BACKEND_URL to enable live payments.',
                  style: TextStyle(color: Colors.orange),
                ),
              )
            else
              const Text(
                'Use Stripe test cards such as 4242 4242 4242 4242 with any future expiration/date.',
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBanner() {
    final isSuccess = _lastPaymentSuccess ?? false;
    final MaterialColor tone = isSuccess ? Colors.green : Colors.red;
    final icon = isSuccess ? Icons.check_circle : Icons.error_outline;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tone.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tone.withOpacity(0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tone),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _statusMessage ?? '',
              style: TextStyle(
                color: tone.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showInfoSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
