class StripeConfig {
  StripeConfig._();

  static const String publishableKey = String.fromEnvironment(
    'STRIPE_PUBLISHABLE_KEY',
    defaultValue:
        'pk_test_51SYAh0PuWvERJeFKhiGD4IMhzdtku49FqR83UuBSeDWqDiv2PX91erMf6DDndUxVm9Kpw5F78C3xaD5bvHRlHqRU00hVwuT0n9',
  );

  static const String merchantIdentifier = String.fromEnvironment(
    'STRIPE_MERCHANT_IDENTIFIER',
    defaultValue: 'merchant.com.tenantapp',
  );

  static const String backendBaseUrl = String.fromEnvironment(
    'STRIPE_BACKEND_URL',
    defaultValue: 'http://10.0.2.2:4242',
  );

  static const String defaultCurrency = 'usd';

  static bool get hasPublishableKey => publishableKey.isNotEmpty;
  static bool get hasBackend => backendBaseUrl.isNotEmpty;

  static String get normalizedBackendUrl {
    if (backendBaseUrl.endsWith('/')) {
      return backendBaseUrl.substring(0, backendBaseUrl.length - 1);
    }
    return backendBaseUrl;
  }

  static Uri paymentIntentUri([String path = '/create-payment-intent']) {
    if (path.startsWith('/')) {
      return Uri.parse('${normalizedBackendUrl + path}');
    }
    return Uri.parse('$normalizedBackendUrl/$path');
  }
}
