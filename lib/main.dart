import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/services_screen.dart';
import 'screens/mess_screen.dart';
import 'screens/payment_methods_screen.dart';
import 'screens/chat_ai_screen.dart';
import 'screens/main_layout.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'config/stripe_config.dart';
// import 'firebase_options.dart'; // Temporarily commented out

Future<void> _configureStripe() async {
  // Skip Stripe initialization on web (not supported)
  if (kIsWeb) {
    debugPrint('Stripe is not supported on web. Skipping initialization.');
    return;
  }

  if (!StripeConfig.hasPublishableKey) {
    debugPrint(
      'Stripe publishable key missing. Add --dart-define=STRIPE_PUBLISHABLE_KEY=pk_test_xxx to enable payments.',
    );
    return;
  }

  Stripe.publishableKey = StripeConfig.publishableKey;
  Stripe.merchantIdentifier = StripeConfig.merchantIdentifier;
  await Stripe.instance.applySettings();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase FIRST (required before other services)
  try {
    // On Android, it uses google-services.json automatically
    // On web, it's initialized in index.html
    await Firebase.initializeApp(
      options: kIsWeb
          ? const FirebaseOptions(
              apiKey: "AIzaSyCiZr5vi6Yljk7pR8JUvy2ilufdScykFfY",
              authDomain: "tenant-d676c.firebaseapp.com",
              projectId: "tenant-d676c",
              storageBucket: "tenant-d676c.firebasestorage.app",
              messagingSenderId: "1060866254372",
              appId: "1:1060866254372:web:99aa46f410f0b6c2b99ab1",
            )
          : null,
    );
    debugPrint('Firebase initialized successfully');
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }

  // Initialize Stripe (can fail without breaking the app)
  try {
    await _configureStripe();
  } catch (e) {
    debugPrint('Stripe initialization error (non-critical): $e');
  }

  runApp(const TenantApp());
}

class TenantApp extends StatelessWidget {
  const TenantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tenant App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        // Use system font family on web to avoid remote font fetch
        fontFamily: 'sans-serif',
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: ZoomPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          debugPrint(
            'Auth state: {snapshot.connectionState}, hasData: {snapshot.hasData}, error: {snapshot.error}',
          );

          // Show loading indicator while checking auth state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: Colors.white,
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FlutterLogo(size: 100),
                    SizedBox(height: 24),
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Loading...', style: TextStyle(fontSize: 16)),
                  ],
                ),
              ),
            );
          }

          // Show error if any
          if (snapshot.hasError) {
            debugPrint('Auth error: {snapshot.error}');
            return Scaffold(
              backgroundColor: Colors.white,
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 64,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text('Error: {snapshot.error}'),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => const AuthScreen()),
                      ),
                      child: const Text('Go to Login'),
                    ),
                  ],
                ),
              ),
            );
          }

          // If user is logged in, let AuthScreen handle navigation after data is loaded
          if (snapshot.hasData) {
            debugPrint('User logged in: ${snapshot.data?.email}');
            return const AuthScreen();
          }
          // Otherwise show auth screen
          debugPrint('No user, showing auth screen');
          return const AuthScreen();
        },
      ),
      onGenerateRoute: (settings) {
        // Define routes with instant transitions for navbar navigation
        Widget child;
        int selectedIndex;

        switch (settings.name) {
          case '/home':
            child = const HomeScreen();
            selectedIndex = 2;
            break;
          case '/services':
            child = const ServicesScreen();
            selectedIndex = 0;
            break;
          case '/chat':
            child = const ChatAiScreen();
            selectedIndex = 1;
            break;
          case '/mess':
            child = const MessScreen();
            selectedIndex = 3;
            break;
          case '/payment':
            child = const PaymentMethodsScreen();
            selectedIndex = 4;
            break;
          default:
            return null;
        }

        // Use instant page transition for navbar navigation
        return PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              MainLayout(selectedIndex: selectedIndex, child: child),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        );
      },
    );
  }
}
