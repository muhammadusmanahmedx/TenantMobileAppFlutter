# tenantapp_flutter

Tenant management application built with Flutter and Firebase.

## Stripe payments

The `PaymentMethodsScreen` now uses the official `flutter_stripe` plugin and Stripe PaymentSheet. Stripe secrets must be provided at runtime via `--dart-define` flags so that no keys are committed to the repo.

```
flutter run \
	--dart-define=STRIPE_PUBLISHABLE_KEY=pk_test_xxx \
	--dart-define=STRIPE_BACKEND_URL=https://tenant-payments.example.com \
	--dart-define=STRIPE_MERCHANT_IDENTIFIER=merchant.com.tenantapp
```

### Backend contract

`STRIPE_BACKEND_URL` must expose `POST /create-payment-intent` that returns JSON:

```json
{
	"paymentIntent": "pi_xxx_secret_xxx",
	"customer": "cus_xxx",
	"ephemeralKey": "ek_test_xxx"
}
```

That endpoint should create or reuse a Stripe Customer, create an Ephemeral Key for that customer, and create/update a PaymentIntent that uses the provided `amount` (already in the smallest currency unit) and `currency`.

For local testing you can run Stripe's Node quickstart server:

```
git clone https://github.com/stripe-samples/accept-a-payment
cd accept-a-payment/payment-element/client-and-server/server/node
cp .env.example .env # add STRIPE_SECRET_KEY
npm install
node server.js
```

Then launch Flutter with `--dart-define=STRIPE_BACKEND_URL=http://127.0.0.1:4242`.

### Test cards

Use Stripe's test cards (e.g. `4242 4242 4242 4242`, any future expiry, any CVC) while `STRIPE_PUBLISHABLE_KEY` references a test mode key. Live keys will automatically switch the screen into production.

## Local development

1. `flutter pub get`
2. Ensure a Firebase project is configured (already provided in `main.dart`).
3. Provide the Stripe dart-defines above when running or building.

Refer to the [Flutter docs](https://docs.flutter.dev/) if you are new to the framework.
