import 'package:flutter/material.dart';
import 'dart:io';
import 'register_step1.dart';
import 'register_step2.dart';
import '../../services/auth_service.dart';
import '../../services/data_cache_service.dart';

enum AuthPage { login, registerStep1, registerStep2, success }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with TickerProviderStateMixin {
  AuthPage currentPage = AuthPage.login;
  String? regHostelId;
  int? regSeatCount;
  String? regRoomId;

  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _logoOpacityAnimation; // For center logo
  late Animation<double> _appBarLogoOpacityAnimation; // For AppBar logo
  late Animation<double> _appBarOpacityAnimation;

  // Initial logo drop animation
  late AnimationController _logoDropController;
  late Animation<Offset> _logoDropAnimation;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _loginFadeAnimation;

  // Password visibility
  bool _isPasswordVisible = false;
  bool _isLoading = false;

  // Auth Service
  final AuthService _authService = AuthService();

  // Login controllers
  final TextEditingController loginEmailController = TextEditingController();
  final TextEditingController loginPasswordController = TextEditingController();

  // Controllers for registration fields
  final TextEditingController regNameController = TextEditingController();
  final TextEditingController regRollNoController = TextEditingController();
  final TextEditingController regUniversityController = TextEditingController();
  final TextEditingController regDobController = TextEditingController();
  final TextEditingController regEmailController = TextEditingController();
  final TextEditingController regContactController = TextEditingController();
  final TextEditingController regOtpController = TextEditingController();
  final TextEditingController regPasswordController = TextEditingController();
  final TextEditingController regFieldOfStudyController =
      TextEditingController();

  // Step 2 controllers
  final TextEditingController emergencyContactController =
      TextEditingController();
  final TextEditingController emergencyNameController = TextEditingController();
  final TextEditingController emergencyRelationshipController =
      TextEditingController();

  // Image files
  dynamic profileImage;
  dynamic cnicFrontImage;
  dynamic cnicBackImage;

  @override
  void initState() {
    super.initState();

    // Logo drop animation controller (for initial app start)
    _logoDropController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    // Logo drops from top to center
    _logoDropAnimation =
        Tween<Offset>(
          begin: const Offset(0, -1.5), // Start above screen
          end: const Offset(0, 0), // End at center
        ).animate(
          CurvedAnimation(
            parent: _logoDropController,
            curve: const Interval(0.0, 0.6, curve: Curves.easeInOut),
          ),
        );

    // Logo expands while dropping
    _logoScaleAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoDropController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeInOut),
      ),
    );

    // Login form fades in after logo settles
    _loginFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoDropController,
        curve: const Interval(0.6, 1.0, curve: Curves.easeIn),
      ),
    );

    // Start the logo drop animation on app start
    _logoDropController.forward();

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _slideAnimation =
        Tween<Offset>(
          begin: const Offset(0, 1), // Start below screen
          end: const Offset(0, 0), // Slide up to visible
        ).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeInOut),
        );

    // Center logo opacity animation
    _logoOpacityAnimation = Tween<double>(begin: 1.0, end: 1.0).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeInOut),
    );

    // AppBar logo opacity animation
    _appBarLogoOpacityAnimation = Tween<double>(begin: 0.0, end: 0.0).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeInOut),
    );

    // AppBar opacity animation
    _appBarOpacityAnimation = Tween<double>(begin: 0.0, end: 0.0).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeInOut),
    );
  }

  void showRegisterStep1() {
    // Fade out center logo
    _logoOpacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeInOut),
    );

    // Fade in AppBar logo
    _appBarLogoOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeInOut),
    );

    // Fade in AppBar
    _appBarOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeInOut),
    );

    setState(() {
      currentPage = AuthPage.registerStep1;
    });
    _slideController.forward(from: 0);
  }

  void goToRegisterStep2() {
    setState(() {
      currentPage = AuthPage.registerStep2;
    });
  }

  void backToRegisterStep1() {
    setState(() {
      currentPage = AuthPage.registerStep1;
    });
  }

  void completeRegistration(
    dynamic profile,
    dynamic cnicFront,
    dynamic cnicBack,
  ) async {
    // Save images (File for mobile, XFile for web)
    profileImage = profile;
    cnicFrontImage = cnicFront;
    cnicBackImage = cnicBack;
    // Call the Firebase registration handler
    await handleRegister();
  }

  void backToLogin() {
    setState(() {
      currentPage = AuthPage.login;
    });
  }

  // Handle Login
  Future<void> handleLogin() async {
    if (loginEmailController.text.isEmpty ||
        loginPasswordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final result = await _authService.signIn(
      email: loginEmailController.text.trim(),
      password: loginPasswordController.text.trim(),
    );
    if (!mounted) return;
    if (result['success']) {
      final cache = DataCacheService();
      cache.clearCache();
      await cache.fetchUserData(force: true);
      if (!mounted) return;
      setState(() => _isLoading = false);
      // Only navigate after all data is loaded
      Future.microtask(() => Navigator.pushReplacementNamed(context, '/home'));
    } else {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result['message'])));
    }
  }

  // Handle Registration
  Future<void> handleRegister() async {
    // Check which fields are empty and show specific error
    List<String> emptyFields = [];

    if (regNameController.text.isEmpty) emptyFields.add('Full Name');
    if (regRollNoController.text.isEmpty) emptyFields.add('Roll Number');
    if (regUniversityController.text.isEmpty)
      emptyFields.add('University Name');
    if (regDobController.text.isEmpty) emptyFields.add('Date of Birth');
    if (regFieldOfStudyController.text.isEmpty)
      emptyFields.add('Field of Study');
    if (regHostelId == null || regHostelId!.isEmpty) emptyFields.add('Hostel');
    if (regRoomId == null || regRoomId!.isEmpty) emptyFields.add('Room');
    if (regEmailController.text.isEmpty) emptyFields.add('Email');
    if (regContactController.text.isEmpty) emptyFields.add('Contact Number');
    if (regPasswordController.text.isEmpty) emptyFields.add('Password');
    if (emergencyContactController.text.isEmpty)
      emptyFields.add('Emergency Contact Number');
    if (emergencyNameController.text.isEmpty)
      emptyFields.add('Emergency Contact Name');
    if (emergencyRelationshipController.text.isEmpty)
      emptyFields.add('Emergency Relationship');

    if (emptyFields.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please fill in: ${emptyFields.join(', ')}'),
          duration: const Duration(seconds: 4),
          backgroundColor: Colors.red[700],
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    final result = await _authService.register(
      email: regEmailController.text.trim(),
      password: regPasswordController.text.trim(),
      name: regNameController.text.trim(),
      rollNo: regRollNoController.text.trim(),
      university: regUniversityController.text.trim(),
      fieldOfStudy: regFieldOfStudyController.text.trim(),
      hostelId: regHostelId,
      roomId: regRoomId,
      dob: regDobController.text.trim(),
      contact: regContactController.text.trim(),
      emergencyContact: emergencyContactController.text.trim(),
      emergencyName: emergencyNameController.text.trim(),
      emergencyRelationship: emergencyRelationshipController.text.trim(),
      profileImage: profileImage,
      cnicFrontImage: cnicFrontImage,
      cnicBackImage: cnicBackImage,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (result['success']) {
      final cache = DataCacheService();
      cache.clearCache();
      await cache.fetchUserData(force: true);
      if (!mounted) return;
      // Only show success after all data is loaded
      setState(() {
        currentPage = AuthPage.success;
      });
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result['message'])));
    }
  }

  @override
  void dispose() {
    _logoDropController.dispose();
    _slideController.dispose();
    loginEmailController.dispose();
    loginPasswordController.dispose();
    regNameController.dispose();
    regRollNoController.dispose();
    regDobController.dispose();
    regEmailController.dispose();
    regContactController.dispose();
    regUniversityController.dispose();
    regOtpController.dispose();
    regPasswordController.dispose();
    emergencyContactController.dispose();
    emergencyNameController.dispose();
    emergencyRelationshipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool showLoginFields = currentPage == AuthPage.login;
    bool showRegisterForm =
        currentPage == AuthPage.registerStep1 ||
        currentPage == AuthPage.registerStep2;
    bool showSuccessScreen = currentPage == AuthPage.success;

    final height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      appBar: showRegisterForm
          ? PreferredSize(
              preferredSize: const Size.fromHeight(kToolbarHeight),
              child: FadeTransition(
                opacity: _appBarOpacityAnimation,
                child: AppBar(
                  title: const Text(
                    'HMS',
                    style: TextStyle(color: Color(0xff0d1820)),
                  ),
                  backgroundColor: Colors.white,
                  elevation: 0,
                  leading: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: FadeTransition(
                      opacity: _appBarLogoOpacityAnimation,
                      child: Image.network(
                        'https://res.cloudinary.com/dshjm6hcx/image/upload/v1759626645/images-removebg-preview_1_diabat.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.close, color: Color(0xff0d1820)),
                      onPressed: () async {
                        await _slideController.reverse();
                        setState(() {
                          currentPage = AuthPage.login;
                        });
                      },
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: SafeArea(
        child: Stack(
          children: [
            if (!showSuccessScreen)
              LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 32),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FadeTransition(
                                  opacity: _logoOpacityAnimation,
                                  child: ScaleTransition(
                                    scale: _logoScaleAnimation,
                                    child: Image.network(
                                      'https://res.cloudinary.com/dshjm6hcx/image/upload/v1759626645/images-removebg-preview_1_diabat.png',
                                      width: 120,
                                      height: 120,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                if (showLoginFields)
                                  FadeTransition(
                                    opacity: _loginFadeAnimation,
                                    child: Column(
                                      children: [
                                        const Text(
                                          'Welcome Back!',
                                          style: TextStyle(
                                            fontSize: 28,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Please enter your details.',
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                        const SizedBox(height: 32),
                                        TextField(
                                          controller: loginEmailController,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          decoration: InputDecoration(
                                            hintText: 'Enter email',
                                            hintStyle: TextStyle(
                                              color: Colors.grey[400],
                                            ),
                                            filled: true,
                                            fillColor: Colors.grey[50],
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                color: Colors.grey[300]!,
                                              ),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                color: Colors.grey[300]!,
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                color: const Color(0xff00122e),
                                                width: 2,
                                              ),
                                            ),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 20,
                                                  vertical: 18,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        TextField(
                                          controller: loginPasswordController,
                                          obscureText: !_isPasswordVisible,
                                          decoration: InputDecoration(
                                            hintText: 'Password',
                                            hintStyle: TextStyle(
                                              color: Colors.grey[400],
                                            ),
                                            filled: true,
                                            fillColor: Colors.grey[50],
                                            suffixIcon: IconButton(
                                              icon: Icon(
                                                _isPasswordVisible
                                                    ? Icons.visibility
                                                    : Icons.visibility_off,
                                                color: Colors.grey[400],
                                              ),
                                              onPressed: () {
                                                setState(() {
                                                  _isPasswordVisible =
                                                      !_isPasswordVisible;
                                                });
                                              },
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                color: Colors.grey[300]!,
                                              ),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                color: Colors.grey[300]!,
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                color: const Color(0xff00122e),
                                                width: 2,
                                              ),
                                            ),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 20,
                                                  vertical: 18,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: Text(
                                            'Recovery Password',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 24),
                                        SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton(
                                            onPressed: _isLoading
                                                ? null
                                                : handleLogin,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: const Color(
                                                0xff00122e,
                                              ),
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 18,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              elevation: 0,
                                            ),
                                            child: _isLoading
                                                ? const SizedBox(
                                                    height: 20,
                                                    width: 20,
                                                    child:
                                                        CircularProgressIndicator(
                                                          color: Colors.white,
                                                          strokeWidth: 2,
                                                        ),
                                                  )
                                                : const Text(
                                                    'Sign In',
                                                    style: TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(height: 24),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Divider(
                                                color: Colors.grey[300],
                                              ),
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                  ),
                                              child: Text(
                                                'or',
                                                style: TextStyle(
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Divider(
                                                color: Colors.grey[300],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 24),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              "Not a member? ",
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                            GestureDetector(
                                              onTap: showRegisterStep1,
                                              child: const Text(
                                                "Register now",
                                                style: TextStyle(
                                                  color: Color(0xff00122e),
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ], // End of children for login form Column
                                    ), // End of Column for login form
                                  ), // End of FadeTransition for login form
                              ], // End of children for main Column
                            ), // End of main Column
                          ), // End of Padding
                        ), // End of Center
                      ), // End of IntrinsicHeight
                    ), // End of ConstrainedBox
                  ); // End of SingleChildScrollView
                }, // End of builder
              ), // End of LayoutBuilder
            // Success Screen - show icon, success text and Login button
            if (showSuccessScreen)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Success checkmark icon
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 80,
                        ),
                      ),
                      const SizedBox(height: 40),
                      // Logo
                      Image.network(
                        'https://res.cloudinary.com/dshjm6hcx/image/upload/v1759626645/images-removebg-preview_1_diabat.png',
                        width: 100,
                        height: 100,
                      ),
                      const SizedBox(height: 40),
                      // Success text
                      const Text(
                        'Registration Completed',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Successfully',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xff003d5c),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Your account has been created.\nYou can now login to continue.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 48),
                      // Login button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: backToLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff003d5c),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                          child: const Text(
                            'Go to Login',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // REGISTER FORM sliding up
            if (showRegisterForm)
              SlideTransition(
                position: _slideAnimation,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    height: height * 0.90,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xff003d5c),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(30),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 10,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: _buildRegisterContent(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegisterContent() {
    switch (currentPage) {
      case AuthPage.registerStep1:
        return RegisterStep1(
          nameController: regNameController,
          rollNoController: regRollNoController,
          universityController: regUniversityController,
          dobController: regDobController,
          emailController: regEmailController,
          contactController: regContactController,
          otpController: regOtpController,
          passwordController: regPasswordController,
          fieldOfStudyController: regFieldOfStudyController,
          selectedHostelId: regHostelId,
          selectedSeatCount: regSeatCount,
          selectedRoomId: regRoomId,
          onHostelSelected: (id) {
            setState(() {
              regHostelId = id;
              regSeatCount = null;
              regRoomId = null;
            });
          },
          onSeatCountSelected: (count) {
            setState(() {
              regSeatCount = count;
              regRoomId = null;
            });
          },
          onRoomSelected: (id) {
            setState(() {
              regRoomId = id;
            });
          },
          onNext: goToRegisterStep2,
        );
      case AuthPage.registerStep2:
        return RegisterStep2(
          contactController: regContactController,
          emergencyContactController: emergencyContactController,
          emergencyNameController: emergencyNameController,
          emergencyRelationshipController: emergencyRelationshipController,
          profileImage: profileImage,
          cnicFrontImage: cnicFrontImage,
          cnicBackImage: cnicBackImage,
          onBack: backToRegisterStep1,
          onComplete: completeRegistration,
          onProfileImageChanged: (img) {
            setState(() {
              profileImage = img;
            });
          },
          onCnicFrontImageChanged: (img) {
            setState(() {
              cnicFrontImage = img;
            });
          },
          onCnicBackImageChanged: (img) {
            setState(() {
              cnicBackImage = img;
            });
          },
          isLoading: _isLoading,
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
