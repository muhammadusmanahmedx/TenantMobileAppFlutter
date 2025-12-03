const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

// Initialize Stripe lazily after fetching secret key from Firestore
let stripeInstance = null;

async function getStripeInstance() {
  if (stripeInstance) {
    return stripeInstance;
  }

  try {
    const secretDoc = await admin.firestore()
      .collection('secret')
      .doc('StripeSecret')
      .get();

    if (!secretDoc.exists) {
      throw new Error('Stripe secret key not found in Firestore');
    }

    const stripeSecretKey = secretDoc.data().key || secretDoc.data().StripeSecret;
    
    if (!stripeSecretKey) {
      throw new Error('Stripe secret key field is empty');
    }

    const stripe = require('stripe')(stripeSecretKey);
    stripeInstance = stripe;
    return stripe;
  } catch (error) {
    functions.logger.error('Error fetching Stripe secret key', {
      error: error.message,
    });
    throw new Error(`Failed to initialize Stripe: ${error.message}`);
  }
}

/**
 * Cloud Function to create a Stripe PaymentIntent
 * Called from Flutter app via FirebaseFunctions.instance.httpsCallable
 */
exports.createPaymentIntent = functions.https.onCall(async (data, context) => {
  // Verify user is authenticated
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated to create payment intent'
    );
  }

  // Validate input parameters
  const { amount, currency, customerId } = data;
  
  if (!amount || typeof amount !== 'number' || amount <= 0) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Amount must be a positive number'
    );
  }

  if (!currency || typeof currency !== 'string') {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Currency must be a valid string (e.g., "usd")'
    );
  }

  try {
    // Get Stripe instance with secret key from Firestore
    const stripe = await getStripeInstance();

    // Create PaymentIntent with Stripe
    const paymentIntentParams = {
      amount: Math.round(amount), // Amount in cents
      currency: currency.toLowerCase(),
      automatic_payment_methods: {
        enabled: true,
      },
      metadata: {
        userId: context.auth.uid,
        userEmail: context.auth.token.email || 'N/A',
      },
    };

    // Add customer ID if provided
    if (customerId) {
      paymentIntentParams.customer = customerId;
    }

    const paymentIntent = await stripe.paymentIntents.create(paymentIntentParams);

    functions.logger.info('Payment Intent created', {
      paymentIntentId: paymentIntent.id,
      userId: context.auth.uid,
      amount: amount,
      currency: currency,
    });

    return {
      clientSecret: paymentIntent.client_secret,
      paymentIntentId: paymentIntent.id,
    };
  } catch (error) {
    functions.logger.error('Error creating payment intent', {
      error: error.message,
      userId: context.auth.uid,
    });
    
    throw new functions.https.HttpsError(
      'internal',
      `Failed to create payment intent: ${error.message}`
    );
  }
});

/**
 * Cloud Function to create or retrieve a Stripe Customer
 */
exports.createStripeCustomer = functions.https.onCall(async (data, context) => {
  // Verify user is authenticated
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const userId = context.auth.uid;
  const userEmail = context.auth.token.email;

  try {
    // Check if customer already exists in Firestore
    const userDoc = await admin.firestore()
      .collection('users')
      .doc(userId)
      .get();

    if (userDoc.exists && userDoc.data().stripeCustomerId) {
      return { customerId: userDoc.data().stripeCustomerId };
    }

    // Get Stripe instance with secret key from Firestore
    const stripe = await getStripeInstance();

    // Create new Stripe customer
    const customer = await stripe.customers.create({
      email: userEmail,
      metadata: {
        firebaseUID: userId,
      },
    });

    // Store customer ID in Firestore
    await admin.firestore()
      .collection('users')
      .doc(userId)
      .set(
        { stripeCustomerId: customer.id },
        { merge: true }
      );

    functions.logger.info('Stripe customer created', {
      customerId: customer.id,
      userId: userId,
    });

    return { customerId: customer.id };
  } catch (error) {
    functions.logger.error('Error creating Stripe customer', {
      error: error.message,
      userId: userId,
    });
    
    throw new functions.https.HttpsError(
      'internal',
      `Failed to create Stripe customer: ${error.message}`
    );
  }
});

/**
 * Webhook handler for Stripe events
 * Use this to handle payment confirmations and other Stripe events
 */
exports.handleStripeWebhook = functions.https.onRequest(async (req, res) => {
  const sig = req.headers['stripe-signature'];
  
  let event;

  try {
    // Get Stripe instance with secret key from Firestore
    const stripe = await getStripeInstance();
    
    // Fetch webhook secret from Firestore
    const webhookSecretDoc = await admin.firestore()
      .collection('secret')
      .doc('StripeWebhookSecret')
      .get();
    
    const webhookSecret = webhookSecretDoc.exists 
      ? webhookSecretDoc.data().key || webhookSecretDoc.data().StripeWebhookSecret
      : null;

    if (webhookSecret) {
      event = stripe.webhooks.constructEvent(req.rawBody, sig, webhookSecret);
    } else {
      // If no webhook secret, just parse the body
      event = JSON.parse(req.body);
      functions.logger.warn('Webhook secret not configured, skipping signature verification');
    }
  } catch (err) {
    functions.logger.error('Webhook signature verification failed', {
      error: err.message,
    });
    return res.status(400).send(`Webhook Error: ${err.message}`);
  }

  // Handle the event
  switch (event.type) {
    case 'payment_intent.succeeded':
      const paymentIntent = event.data.object;
      functions.logger.info('Payment succeeded', {
        paymentIntentId: paymentIntent.id,
        amount: paymentIntent.amount,
        userId: paymentIntent.metadata.userId,
      });
      
      // Update order status in Firestore or perform other actions
      // await admin.firestore().collection('payments').doc(paymentIntent.id).set({
      //   status: 'succeeded',
      //   amount: paymentIntent.amount,
      //   userId: paymentIntent.metadata.userId,
      //   timestamp: admin.firestore.FieldValue.serverTimestamp(),
      // });
      
      break;
      
    case 'payment_intent.payment_failed':
      const failedPayment = event.data.object;
      functions.logger.error('Payment failed', {
        paymentIntentId: failedPayment.id,
        userId: failedPayment.metadata.userId,
        error: failedPayment.last_payment_error?.message,
      });
      break;
      
    default:
      functions.logger.info('Unhandled event type', { type: event.type });
  }

  res.json({ received: true });
});
