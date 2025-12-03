import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/stripe_config.dart';

class StripePaymentException implements Exception {
  StripePaymentException(this.message, [this.details]);

  final String message;
  final Object? details;

  @override
  String toString() => 'StripePaymentException: $message';
}

class StripePaymentSheetData {
  const StripePaymentSheetData({
    required this.clientSecret,
    required this.customerId,
    required this.ephemeralKey,
  });

  final String clientSecret;
  final String customerId;
  final String ephemeralKey;

  factory StripePaymentSheetData.fromJson(Map<String, dynamic> json) {
    final clientSecret =
        json['paymentIntent'] ?? json['client_secret'] ?? json['clientSecret'];
    final customerId = json['customer'] ?? json['customerId'];
    final ephemeralKey = json['ephemeralKey'] ?? json['ephemeral_key'];

    if (clientSecret == null || customerId == null || ephemeralKey == null) {
      throw StripePaymentException(
        'Stripe backend response missing required keys: $json',
      );
    }

    return StripePaymentSheetData(
      clientSecret: '$clientSecret',
      customerId: '$customerId',
      ephemeralKey: '$ephemeralKey',
    );
  }
}

// Wraps the backend endpoint that proxies Stripe secrets for the PaymentSheet.
class StripePaymentService {
  StripePaymentService._();

  static final StripePaymentService instance = StripePaymentService._();
  final http.Client _client = http.Client();

  Future<StripePaymentSheetData> createPaymentSheet({
    required int amount,
    String currency = StripeConfig.defaultCurrency,
    Map<String, dynamic>? metadata,
  }) async {
    if (!StripeConfig.hasBackend) {
      throw StripePaymentException(
        'Stripe backend URL missing. Provide --dart-define=STRIPE_BACKEND_URL.',
      );
    }

    final response = await _client.post(
      StripeConfig.paymentIntentUri(),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'amount': amount,
        'currency': currency,
        if (metadata != null) 'metadata': metadata,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StripePaymentException(
        'Failed to create payment intent. (${response.statusCode})',
        response.body,
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return StripePaymentSheetData.fromJson(decoded);
  }

  void dispose() {
    _client.close();
  }
}
