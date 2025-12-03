# Firebase Cloud Functions Stripe Integration Setup

This guide will walk you through setting up Stripe payments in your Flutter app using Firebase Cloud Functions, eliminating the need for a separate backend server.

## Prerequisites

- Firebase project already created and connected to your Flutter app
- Stripe account (test mode is fine for development)
- Node.js 18 or later installed
- Firebase CLI installed: `npm install -g firebase-tools`

## Step 1: Install Firebase CLI and Login

```bash
# Install Firebase CLI globally (if not already installed)
npm install -g firebase-tools

# Login to Firebase
firebase login

# Initialize Firebase in your project directory (if not done yet)
cd d:\downloadsD\projects\tenantapp_flutter
firebase init functions
```

When prompted:
- Select your existing Firebase project (tenant-d676c)
- Choose JavaScript or TypeScript (this guide uses JavaScript)
- Install dependencies with npm? **Yes**

## Step 2: Install Dependencies in Functions Directory

```bash
cd functions
npm install stripe firebase-functions firebase-admin
```

## Step 3: Configure Stripe Secret Key

**IMPORTANT:** Never commit your Stripe secret key to git!

### Option A: Using Firebase Environment Config (Recommended)

```bash
# Set the Stripe secret key
firebase functions:config:set stripe.secret_key="sk_test_51SYAh0PuWvERJeFKQZZ8Qf77LQI1zogs9gscjTx8duGuEZx4ivZHco56xJoJaZxZzkc8NOpU0kj8S45Dy7qiqgZq00XK8BzKHY"

# Optional: Set webhook secret (if using webhooks)
firebase functions:config:set stripe.webhook_secret="whsec_your_webhook_secret"

# View your config to verify
firebase functions:config:get
```

### Option B: For Local Testing

Create `functions/.runtimeconfig.json` (already in .gitignore):

```json
{
  "stripe": {
    "secret_key": "sk_test_51SYAh0PuWvERJeFKQZZ8Qf77LQI1zogs9gscjTx8duGuEZx4ivZHco56xJoJaZxZzkc8NOpU0kj8S45Dy7qiqgZq00XK8BzKHY"
  }
}
```

## Step 4: Verify Functions Code

The following files should already be created in your `functions/` directory:

- `index.js` - Contains the Cloud Functions
- `package.json` - Dependencies
- `.eslintrc.json` - Linting configuration
- `.gitignore` - Ignores node_modules and logs

## Step 5: Deploy Functions to Firebase

```bash
# Deploy all functions
firebase deploy --only functions

# Or deploy a specific function
firebase deploy --only functions:createPaymentIntent
```

Expected output:
```
✔  Deploy complete!

Functions:
  createPaymentIntent(us-central1) - https://us-central1-tenant-d676c.cloudfunctions.net/createPaymentIntent
  createStripeCustomer(us-central1) - https://us-central1-tenant-d676c.cloudfunctions.net/createStripeCustomer
```

## Step 6: Update Flutter Dependencies

```bash
# In your project root (not functions directory)
cd ..
flutter pub get
```

This will install the `cloud_functions: ^5.2.2` package already added to pubspec.yaml.

## Step 7: Configure Flutter App

### Update main.dart

Ensure Firebase is initialized before using Cloud Functions:

```dart
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp();
  
  // Configure Stripe
  Stripe.publishableKey = 'pk_test_51QTpVuRqL2lWLN3vTPOJu0N7iyWq7vhY7kCv8HN7H3kWaNQrfkK6u4C5tgCUKiCTPKFEQQS3U4qQSWVNL47ywRWs00KPBt8rCJ';
  
  runApp(MyApp());
}
```

### Use the Firebase Payment Screen

Navigate to the new payment screen in your app:

```dart
import 'package:tenantapp_flutter/screens/firebase_payment_screen.dart';

// In your navigation/button handler:
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => FirebasePaymentScreen(),
  ),
);
```

## Step 8: Test the Integration

### Testing Locally (Optional)

Before deploying, you can test functions locally:

```bash
cd functions
npm run serve
```

This starts the Firebase emulator. Update your Flutter app to use emulator:

```dart
// In your main.dart or initialization code (ONLY for local testing)
FirebaseFunctions.instance.useFunctionsEmulator('localhost', 5001);
```

**Remove this line before deploying to production!**

### Testing on Device

1. Ensure user is logged in with Firebase Auth
2. Navigate to the payment screen
3. Enter amount (e.g., 10.00)
4. Enter currency (usd)
5. Tap "Pay with Stripe"
6. Use test card: `4242 4242 4242 4242`
7. Enter any future expiry date and any 3-digit CVC
8. Complete payment

## Stripe Test Cards

| Scenario | Card Number | Result |
|----------|-------------|--------|
| Success | 4242 4242 4242 4242 | Payment succeeds |
| Decline | 4000 0000 0000 0002 | Card declined |
| Insufficient Funds | 4000 0000 0000 9995 | Insufficient funds |
| 3D Secure | 4000 0025 0000 3155 | Requires authentication |

Use any future expiry date (e.g., 12/25) and any 3-digit CVC (e.g., 123).

## Security Best Practices

### ✅ DO:
- Store Stripe secret key in Firebase config
- Verify user authentication in Cloud Functions
- Use HTTPS for all communications
- Log payment events for debugging
- Handle errors gracefully in the app

### ❌ DON'T:
- Never commit secret keys to version control
- Never expose secret keys in client code
- Don't skip user authentication checks
- Don't trust client-side amount validation alone

## Monitoring and Debugging

### View Function Logs

```bash
# Stream logs in real-time
firebase functions:log

# Or view in Firebase Console
# https://console.firebase.google.com/project/tenant-d676c/functions/logs
```

### Check Stripe Dashboard

Monitor payments in your Stripe Dashboard:
https://dashboard.stripe.com/test/payments

### Common Issues

#### Error: "User must be authenticated"
**Solution:** Ensure Firebase Auth user is logged in before calling payment function.

#### Error: "Stripe secret key not configured"
**Solution:** Run `firebase functions:config:set stripe.secret_key="sk_test_..."`

#### Error: "PERMISSION_DENIED"
**Solution:** Check Firestore security rules allow authenticated users to access necessary data.

#### Payment succeeds but status not updated
**Solution:** Implement Stripe webhooks (optional) to handle async payment confirmations.

## Optional: Setup Webhooks

Webhooks allow you to handle payment events asynchronously:

1. Get your webhook URL from Firebase:
   ```
   https://us-central1-tenant-d676c.cloudfunctions.net/handleStripeWebhook
   ```

2. Add webhook endpoint in Stripe Dashboard:
   - Go to: https://dashboard.stripe.com/test/webhooks
   - Click "Add endpoint"
   - Enter your webhook URL
   - Select events: `payment_intent.succeeded`, `payment_intent.payment_failed`

3. Copy the webhook signing secret and configure:
   ```bash
   firebase functions:config:set stripe.webhook_secret="whsec_..."
   ```

4. Redeploy functions:
   ```bash
   firebase deploy --only functions:handleStripeWebhook
   ```

## Running in Production

### Before Going Live:

1. **Switch to live Stripe keys:**
   ```bash
   firebase functions:config:set stripe.secret_key="sk_live_..."
   ```
   
   And update Flutter app with live publishable key:
   ```dart
   Stripe.publishableKey = 'pk_live_...';
   ```

2. **Update webhook to use live endpoint** in Stripe Dashboard

3. **Test thoroughly** with real cards in test mode first

4. **Review Firestore security rules** to prevent unauthorized access

5. **Enable Cloud Functions billing** (required for production use)

## Cost Considerations

Firebase Cloud Functions pricing:
- Free tier: 2 million invocations/month
- After free tier: $0.40 per million invocations
- Typically costs pennies per month for most apps

Stripe fees:
- Test mode: Free
- Live mode: 2.9% + $0.30 per successful charge

## Support

- Firebase Functions Docs: https://firebase.google.com/docs/functions
- Stripe API Docs: https://stripe.com/docs/api
- Flutter Stripe Plugin: https://pub.dev/packages/flutter_stripe

## File Structure

```
tenantapp_flutter/
├── functions/
│   ├── index.js              # Cloud Functions code
│   ├── package.json          # Dependencies
│   ├── .eslintrc.json        # Linting config
│   └── .gitignore            # Ignore node_modules
├── lib/
│   ├── services/
│   │   └── firebase_stripe_payment_service.dart  # Payment service
│   └── screens/
│       └── firebase_payment_screen.dart          # Payment UI
├── pubspec.yaml              # Flutter dependencies
└── firebase.json             # Firebase config
```

## Next Steps

1. Deploy your functions: `firebase deploy --only functions`
2. Test in your Flutter app with test cards
3. Implement error handling and loading states
4. Add payment history tracking in Firestore
5. Set up webhooks for production reliability
6. Switch to live keys when ready for production

---

**Your Stripe integration is now complete!** 🎉

The payment flow is:
1. User enters amount in Flutter app
2. App calls `createPaymentIntent` Cloud Function
3. Function creates PaymentIntent with Stripe (server-side, secure)
4. Function returns client secret to app
5. App uses client secret to initialize PaymentSheet
6. User completes payment in Stripe UI
7. Success/failure is handled in the app
