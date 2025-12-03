# Direct Stripe Integration (Testing Only)

## ⚠️ CRITICAL SECURITY WARNING ⚠️

**THIS APPROACH IS FOR TESTING PURPOSES ONLY!**

### 🚨 Why This Is Insecure for Production:

1. **Secret Key Exposure**: Your Stripe SECRET KEY is stored in Firestore and fetched by the client app
2. **Easy to Extract**: Anyone can decompile your APK/IPA and extract the secret key
3. **Unauthorized Access**: With your secret key, attackers can:
   - Create unlimited charges
   - Refund transactions
   - Access customer data
   - Potentially bankrupt your business
4. **PCI Compliance Violation**: This violates PCI DSS requirements
5. **Stripe Terms Violation**: This likely violates Stripe's terms of service

### ✅ Safe Production Alternatives:

- **Option 1**: Use Firebase Cloud Functions (recommended for Firebase projects)
- **Option 2**: Build a secure backend server (Node.js, Python, etc.)
- **Option 3**: Use Stripe's server-side SDKs on your own infrastructure

---

## 📋 Setup Instructions (Testing Only)

### 1. Add Stripe Secret Key to Firestore

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your project: **tenant-d676c**
3. Navigate to **Firestore Database**
4. Create a new collection: `secret`
5. Create a new document with ID: `StripeSecret`
6. Add field:
   - **Field name**: `key`
   - **Type**: string
   - **Value**: Your Stripe test secret key (starts with `sk_test_`)

Example Firestore structure:
```
secret/
  └── StripeSecret
      └── key: "sk_test_51SYAh0PuWvERJeFKQZZ8Qf77LQI1zogs9gscjTx8duGuEZx4ivZHco56xJoJaZxZzkc8NOpU0kj8S45Dy7qiqgZq00XK8BzKHY"
```

### 2. Configure Firestore Security Rules

**⚠️ IMPORTANT**: Restrict access to the `secret` collection!

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Restrict secret collection - only allow authenticated users (testing only)
    match /secret/{document=**} {
      allow read: if request.auth != null;
      allow write: if false; // Never allow client writes
    }
    
    // Your other rules...
  }
}
```

**Note**: Even with authentication, this is still insecure because the app code can be reverse-engineered.

### 3. Add Required Dependencies

Check your `pubspec.yaml` includes:

```yaml
dependencies:
  flutter_stripe: ^12.1.1
  cloud_firestore: ^5.5.2
  firebase_auth: ^5.3.3
  http: ^1.2.2
```

### 4. Initialize Stripe in Your App

In `lib/main.dart`:

```dart
import 'package:flutter_stripe/flutter_stripe.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp();
  
  // Initialize Stripe with publishable key
  Stripe.publishableKey = 'pk_test_51QTpVuRqL2lWLN3vTPOJu0N7iyWq7vhY7kCv8HN7H3kWaNQrfkK6u4C5tgCUKiCTPKFEQQS3U4qQSWVNL47ywRWs00KPBt8rCJ';
  
  runApp(MyApp());
}
```

---

## 🧪 Testing the Payment Flow

### Navigate to the Screen

```dart
import 'package:tenantapp_flutter/screens/direct_stripe_payment_screen.dart';

// Navigate from anywhere in your app
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const DirectStripePaymentScreen(),
  ),
);
```

### Test Card Numbers

Use these Stripe test cards (with any future expiry date, any CVC, any ZIP):

| Card Number | Result | Description |
|-------------|--------|-------------|
| `4242 4242 4242 4242` | ✅ **Success** | Payment completes successfully |
| `4000 0000 0000 9995` | ❌ **Declined** | Card will be declined |
| `4000 0025 0000 3155` | 🔐 **Authentication** | Requires 3D Secure authentication |
| `4000 0000 0000 0002` | ❌ **Declined** | Card declined |
| `4000 0000 0000 9987` | ⏰ **Timeout** | Charge times out |

### Testing Steps:

1. **Open the app** and navigate to `DirectStripePaymentScreen`
2. **Read the security warning** at the top
3. **Enter test amount**: e.g., `10.00`
4. **Enter currency**: e.g., `usd`
5. **Tap "Pay with Stripe"**
6. **Read and accept** the security warning dialog
7. **Use a test card** from the table above
8. **Complete the payment** in the Stripe PaymentSheet
9. **View success message** with payment details

---

## 📁 File Structure

```
lib/
├── services/
│   └── direct_stripe_payment_service.dart    # Fetches key & creates PaymentIntent
├── screens/
│   └── direct_stripe_payment_screen.dart     # UI for payment
└── config/
    └── stripe_config.dart                     # Stripe configuration
```

---

## 🔧 How It Works

### Service Flow (`direct_stripe_payment_service.dart`)

```dart
// 1. Fetch secret key from Firestore
final secretKey = await _getStripeSecretKey();

// 2. Call Stripe API directly with secret key
final response = await http.post(
  Uri.parse('https://api.stripe.com/v1/payment_intents'),
  headers: {
    'Authorization': 'Bearer $secretKey',  // ⚠️ Secret key in client!
    'Content-Type': 'application/x-www-form-urlencoded',
  },
  body: {
    'amount': amount.toString(),
    'currency': currency,
    'automatic_payment_methods[enabled]': 'true',
  },
);

// 3. Return client secret for PaymentSheet
return {
  'clientSecret': paymentIntent['client_secret'],
  'paymentIntentId': paymentIntent['id'],
};
```

### UI Flow (`direct_stripe_payment_screen.dart`)

```dart
// 1. Show security warning
final proceed = await _showSecurityWarning();

// 2. Create PaymentIntent
final paymentData = await _paymentService.createPaymentIntent(
  amount: amountInCents,
  currency: currency,
);

// 3. Initialize Stripe PaymentSheet
await Stripe.instance.initPaymentSheet(
  paymentSheetParameters: SetupPaymentSheetParameters(
    paymentIntentClientSecret: paymentData['clientSecret'],
    merchantDisplayName: 'Tenant App (TEST MODE)',
  ),
);

// 4. Show PaymentSheet
await Stripe.instance.presentPaymentSheet();

// 5. Show success message
_showSuccessDialog(paymentData);
```

---

## 🐛 Troubleshooting

### Error: "Stripe secret not found in Firestore"

**Solution**: Add the secret key to Firestore:
- Collection: `secret`
- Document: `StripeSecret`
- Field: `key` = `sk_test_...`

### Error: "User must be authenticated"

**Solution**: Ensure user is signed in with Firebase Authentication:
```dart
if (FirebaseAuth.instance.currentUser == null) {
  // Sign in user first
  await FirebaseAuth.instance.signInAnonymously();
}
```

### Error: "Permission denied" when fetching secret

**Solution**: Update Firestore security rules to allow read access:
```javascript
match /secret/{document=**} {
  allow read: if request.auth != null;
}
```

### Payment succeeds but no confirmation

**Check**:
1. Look for success dialog in the app
2. Check Stripe Dashboard → Payments for the transaction
3. Check Flutter console logs for payment details

---

## 📊 Viewing Test Payments

1. Go to [Stripe Dashboard](https://dashboard.stripe.com/test/payments)
2. Ensure you're in **Test Mode** (toggle in top right)
3. View all test payments
4. Click on a payment to see details including metadata

---

## 🔄 Migration to Production-Safe Approach

When ready for production, migrate to Firebase Cloud Functions:

### 1. Create Cloud Function

```javascript
// functions/index.js
exports.createPaymentIntent = functions.https.onCall(async (data, context) => {
  // Secret key stays on server!
  const stripe = require('stripe')(functions.config().stripe.secret_key);
  
  const paymentIntent = await stripe.paymentIntents.create({
    amount: data.amount,
    currency: data.currency,
  });
  
  return {
    clientSecret: paymentIntent.client_secret,
  };
});
```

### 2. Update Flutter Code

```dart
// Call Cloud Function instead of direct API
final callable = FirebaseFunctions.instance.httpsCallable('createPaymentIntent');
final result = await callable.call({
  'amount': amountInCents,
  'currency': currency,
});

final clientSecret = result.data['clientSecret'];
```

### 3. Remove Direct Service

- Delete `direct_stripe_payment_service.dart`
- Delete secret key from Firestore
- Use `firebase_stripe_payment_service.dart` instead

---

## 📚 Additional Resources

- [Stripe API Documentation](https://stripe.com/docs/api)
- [Flutter Stripe Plugin](https://pub.dev/packages/flutter_stripe)
- [Firebase Cloud Functions](https://firebase.google.com/docs/functions)
- [PCI Compliance Guide](https://stripe.com/docs/security/guide)

---

## ⚖️ Legal & Compliance

**WARNING**: This implementation may violate:
- Stripe's Terms of Service
- PCI DSS compliance requirements
- Apple App Store guidelines
- Google Play Store policies

**Use at your own risk for testing only!**

---

## 🎯 Summary

✅ **Use This For**: Learning, local testing, development
❌ **Never Use For**: Production apps, real money, App Store/Play Store releases

**For production**: Always use Firebase Cloud Functions or a secure backend server!
