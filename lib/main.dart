import 'package:flutter/material.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/services_screen.dart';
import 'screens/mess_screen.dart';
import 'screens/payment_methods_screen.dart';
import 'screens/chat_ai_screen.dart';
import 'screens/main_layout.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'utils/seed_hostels.dart';
// import 'firebase_options.dart'; // Temporarily commented out

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Temporarily initialize Firebase without options for web
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyC91qAyx1QLSHvcZ2lFVPmth5mkh3pFZwk",
      authDomain: "tenentappflutter",
      projectId: "1067670805508",
      storageBucket: "tenentappflutter.firebasestorage.app",
      messagingSenderId: "1067670805508",
      appId: "1:1067670805508:android:27114b464425cda19b6951",
    ),
  );
  
  // Seed hostels data (will only run once if collection is empty)
  await seedHostels();
  
  runApp(const TenantApp());
}

class TenantApp extends StatelessWidget {
  const TenantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tenant App',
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
          // Show loading indicator while checking auth state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          // If user is logged in, go to home screen
          if (snapshot.hasData) {
            return const MainLayout(child: HomeScreen(), selectedIndex: 2);
          }

          // Otherwise show auth screen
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
