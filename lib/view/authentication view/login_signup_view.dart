// ignore_for_file: deprecated_member_use, use_build_context_synchronously

import 'package:credbird/view/authentication%20view/forgot_password/forgot_password_view.dart';
import 'package:credbird/view/authentication%20view/otp_verification_view.dart';
import 'package:credbird/viewmodel/authentication_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:credbird/view/initial_views/landing_page_view.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import 'dart:convert';
import 'package:http/http.dart' as http;

class LoginSignupView extends StatefulWidget {
  const LoginSignupView({super.key});

  @override
  State<LoginSignupView> createState() => _LoginSignupViewState();
}

class _LoginSignupViewState extends State<LoginSignupView>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  bool isLogin = true;
  bool _isPasswordVisible = false;
  bool _rememberMe = false;
  bool _signupWithoutOtp = false;

  // Country dropdown variables
  List<Map<String, dynamic>> _countries = [];
  String? _selectedCountry;
  bool _isLoadingCountries = false;

  @override
  void initState() {
    super.initState();
    _emailController.text = 'user@credbird.com';
    _passwordController.text = '12345';
    timeDilation = 2.0;
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );
    _slideAnimation = Tween<double>(begin: 30.0, end: 0.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();

    // Fetch countries when widget initializes
    _fetchCountries();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _fetchCountries() async {
    setState(() {
      _isLoadingCountries = true;
    });

    try {
      final response = await http.get(
        Uri.parse('https://restcountries.com/v3.1/all?fields=name'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _countries =
              data.map((country) {
                return {'name': country['name']['common'] as String};
              }).toList();

          // Sort countries alphabetically
          _countries.sort((a, b) => a['name'].compareTo(b['name']));

          // Set India as default selected country
          _selectedCountry = 'India';
        });
      }
    } catch (e) {
      debugPrint('Error fetching countries: $e');
      _showErrorSnackbar(context, 'Failed to load countries');
    } finally {
      setState(() {
        _isLoadingCountries = false;
      });
    }
  }

  Future<void> _storeSignupInSupabase(String email, String country) async {
    final authViewModel = Provider.of<AuthViewModel>(context, listen: false);
    try {
      await authViewModel.storeSignupData(email: email, country: country);
    } catch (e) {
      debugPrint('Error storing signup data: $e');
      // Don't throw error here, let the main signup flow continue
    }
  }

  @override
  Widget build(BuildContext context) {
    final authViewModel = Provider.of<AuthViewModel>(context);
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
                ),
              ),
            ),
          ),
          Positioned(
            top: size.height * 0.05,
            left: -60,
            child: AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _slideAnimation.value * 2),
                  child: Opacity(
                    opacity: _fadeAnimation.value * 0.4,
                    child: Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.blueAccent.withOpacity(0.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blueAccent.withOpacity(0.1),
                            blurRadius: 50,
                            spreadRadius: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            bottom: size.height * 0.15,
            right: -50,
            child: AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, -_slideAnimation.value * 2),
                  child: Opacity(
                    opacity: _fadeAnimation.value * 0.4,
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.purpleAccent.withOpacity(0.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.purpleAccent.withOpacity(0.1),
                            blurRadius: 50,
                            spreadRadius: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _slideAnimation.value),
                  child: Opacity(
                    opacity: _fadeAnimation.value,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: size.height),
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Column(
                                children: [
                                  Image.asset(
                                    'assets/appLogo.png',
                                    height: 120,
                                    width: 120,
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    isLogin ? "Welcome Back" : "Create Account",
                                    style: const TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      letterSpacing: 0.5,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    isLogin
                                        ? "Login to manage your finances"
                                        : "Join us to start your financial journey",
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey.shade300,
                                      fontWeight: FontWeight.w400,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 40),
                              _buildTextField(
                                controller: _emailController,
                                hintText: "Email",
                                prefixIcon: Icons.email,
                                theme: theme,
                                keyboardType: TextInputType.emailAddress,
                              ),
                              const SizedBox(height: 16),

                              // Show password field only for login
                              if (isLogin) ...[
                                _buildTextField(
                                  controller: _passwordController,
                                  hintText: "Password",
                                  prefixIcon: Icons.lock,
                                  theme: theme,
                                  obscureText: !_isPasswordVisible,
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _isPasswordVisible
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                      color: Colors.grey.shade400,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _isPasswordVisible =
                                            !_isPasswordVisible;
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],

                              // Show country dropdown only for signup
                              if (!isLogin) ...[
                                _buildCountryDropdown(),
                                const SizedBox(height: 16),
                              ],

                              if (isLogin) ...[
                                Row(
                                  children: [
                                    Checkbox(
                                      value: _rememberMe,
                                      onChanged: (value) {
                                        setState(() {
                                          _rememberMe = value!;
                                        });
                                      },
                                      fillColor:
                                          MaterialStateProperty.resolveWith<
                                            Color
                                          >((Set<MaterialState> states) {
                                            if (states.contains(
                                              MaterialState.selected,
                                            )) {
                                              return Colors.blueAccent;
                                            }
                                            return Colors.grey.shade600;
                                          }),
                                    ),
                                    const Text(
                                      "Remember me",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                              ],
                              ElevatedButton(
                                onPressed: () async {
                                  final email = _emailController.text.trim();
                                  final password =
                                      _passwordController.text.trim();

                                  if (isLogin) {
                                    if (email.isEmpty || password.isEmpty) {
                                      _showErrorSnackbar(
                                        context,
                                        "Please fill all fields",
                                      );
                                      return;
                                    }
                                    try {
                                      await authViewModel.login(
                                        username: email,
                                        password: password,
                                        rememberMe: _rememberMe,
                                      );

                                      if (!authViewModel.isLoggedIn) {
                                        _showErrorSnackbar(
                                          context,
                                          "Invalid credentials",
                                        );
                                        return;
                                      }

                                      if (authViewModel.isLoggedIn) {
                                        _showSuccessSnackbar(
                                          context,
                                          "Login Successful!",
                                        );
                                        await authViewModel.fetchUserDetails();
                                        Navigator.pushReplacement(
                                          context,
                                          MaterialPageRoute(
                                            builder:
                                                (context) =>
                                                    const LandingPageView(),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      String errorMessage =
                                          "An unknown error occurred.";
                                      try {
                                        final errorBody = jsonDecode(
                                          e.toString().replaceFirst(
                                            "Exception: ",
                                            "",
                                          ),
                                        );
                                        if (errorBody['error'] != null &&
                                            errorBody['error']['msg'] != null) {
                                          errorMessage =
                                              errorBody['error']['msg'];
                                        } else if (errorBody['message'] !=
                                            null) {
                                          errorMessage = errorBody['message'];
                                        }
                                      } catch (_) {
                                        errorMessage = e
                                            .toString()
                                            .replaceFirst("Exception: ", "");
                                      }
                                      _showErrorSnackbar(context, errorMessage);
                                    }
                                  } else {
                                    // Signup with email and country
                                    if (email.isEmpty ||
                                        _selectedCountry == null) {
                                      _showErrorSnackbar(
                                        context,
                                        "Please fill all fields",
                                      );
                                      return;
                                    }

                                    // Store email and country in Supabase first
                                    await _storeSignupInSupabase(
                                      email,
                                      _selectedCountry!,
                                    );

                                    if (_signupWithoutOtp) {
                                      try {
                                        await authViewModel.signupwithoutOtp(
                                          email: email,
                                          password: '12345', // Default password
                                          dialCode: '+91', // Default value
                                          phone:
                                              '+910000000000', // Default value
                                          userType: 'STUDENT', // Default value
                                        );
                                        // Update profile with email only
                                        authViewModel.updateProfile(
                                          'User', // Default name
                                          email,
                                          '+91', // Default dial code
                                          '0000000000', // Default phone
                                          'STUDENT', // Default user type
                                        );
                                        _showSuccessSnackbar(
                                          context,
                                          "Account created! Logging you in.",
                                        );
                                        await Future.delayed(
                                          const Duration(seconds: 1),
                                        );
                                        Navigator.pushReplacement(
                                          context,
                                          MaterialPageRoute(
                                            builder:
                                                (context) =>
                                                    const LandingPageView(),
                                          ),
                                        );
                                      } catch (e) {
                                        String errorMessage =
                                            "An unknown error occurred.";
                                        try {
                                          final errorBody = jsonDecode(
                                            e.toString().replaceFirst(
                                              "Exception: ",
                                              "",
                                            ),
                                          );
                                          if (errorBody['error'] != null &&
                                              errorBody['error']['msg'] !=
                                                  null) {
                                            errorMessage =
                                                errorBody['error']['msg'];
                                          } else if (errorBody['message'] !=
                                              null) {
                                            errorMessage = errorBody['message'];
                                          }
                                        } catch (_) {
                                          errorMessage = e
                                              .toString()
                                              .replaceFirst("Exception: ", "");
                                        }
                                        _showErrorSnackbar(
                                          context,
                                          errorMessage,
                                        );
                                      }
                                    } else {
                                      try {
                                        await authViewModel.signup(
                                          email: email,
                                          password: '12345', // Default password
                                          dialCode: '+91', // Default value
                                          phone:
                                              '+910000000000', // Default value
                                          userType: 'STUDENT', // Default value
                                        );
                                        // Update profile with email only
                                        authViewModel.updateProfile(
                                          'User', // Default name
                                          email,
                                          '+91', // Default dial code
                                          '0000000000', // Default phone
                                          'STUDENT', // Default user type
                                        );
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder:
                                                (context) =>
                                                    OtpVerificationView(
                                                      email: email,
                                                    ),
                                          ),
                                        );
                                      } catch (e) {
                                        String errorMessage =
                                            "An unknown error occurred.";
                                        try {
                                          final errorBody = jsonDecode(
                                            e.toString().replaceFirst(
                                              "Exception: ",
                                              "",
                                            ),
                                          );
                                          if (errorBody['error'] != null &&
                                              errorBody['error']['msg'] !=
                                                  null) {
                                            errorMessage =
                                                errorBody['error']['msg'];
                                          } else if (errorBody['message'] !=
                                              null) {
                                            errorMessage = errorBody['message'];
                                          }
                                        } catch (_) {
                                          errorMessage = e
                                              .toString()
                                              .replaceFirst("Exception: ", "");
                                        }
                                        _showErrorSnackbar(
                                          context,
                                          errorMessage,
                                        );
                                      }
                                    }
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blueAccent,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 5,
                                  shadowColor: Colors.blueAccent.withOpacity(
                                    0.4,
                                  ),
                                ),
                                child: Text(
                                  isLogin ? "Login" : "Sign Up",
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (isLogin) ...[
                                Column(
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        _showSuccessSnackbar(
                                          context,
                                          "Google Sign-In not implemented yet",
                                        );
                                      },
                                      icon: Image.network(
                                        'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/768px-Google_%22G%22_logo.svg.png',
                                        height: 24,
                                        width: 24,
                                      ),
                                      label: const Text(
                                        "Sign in with Google",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        side: BorderSide(
                                          color: Colors.grey.shade300,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                          horizontal: 16,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        minimumSize: const Size(
                                          double.infinity,
                                          0,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        _showSuccessSnackbar(
                                          context,
                                          "Phone Sign-In not implemented yet",
                                        );
                                      },
                                      icon: const Icon(
                                        Icons.phone,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                      label: const Text(
                                        "Sign in with Number",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        side: BorderSide(
                                          color: Colors.grey.shade300,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                          horizontal: 16,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        minimumSize: const Size(
                                          double.infinity,
                                          0,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                              ],
                              if (isLogin) ...[
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (context) =>
                                                  const ForgotPasswordView(),
                                        ),
                                      );
                                    },
                                    child: const Text(
                                      'Forgot Password?',
                                      style: TextStyle(
                                        color: Colors.blueAccent,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    isLogin = !isLogin;
                                    _animationController.reset();
                                    _animationController.forward();
                                  });
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                ),
                                child: RichText(
                                  text: TextSpan(
                                    text:
                                        isLogin
                                            ? "Don't have an account? "
                                            : "Already have an account? ",
                                    style: TextStyle(
                                      color: Colors.grey.shade300,
                                      fontSize: 16,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: isLogin ? "Sign Up" : "Login",
                                        style: const TextStyle(
                                          color: Colors.blueAccent,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountryDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade800.withOpacity(0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade700, width: 1),
      ),
      child: DropdownButtonFormField<String>(
        value: _selectedCountry,
        hint: Row(
          children: [
            Icon(Icons.public, color: Colors.grey.shade400),
            const SizedBox(width: 12),
            Text(
              'Select Country',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        items:
            _isLoadingCountries
                ? [
                  DropdownMenuItem<String>(
                    value: null,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.grey.shade400,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Loading countries...',
                          style: TextStyle(color: Colors.grey.shade400),
                        ),
                      ],
                    ),
                  ),
                ]
                : _countries.map((country) {
                  return DropdownMenuItem<String>(
                    value: country['name'],
                    child: Text(
                      country['name'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
        onChanged:
            _isLoadingCountries
                ? null
                : (String? value) {
                  setState(() {
                    _selectedCountry = value;
                  });
                },
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        ),
        dropdownColor: Colors.grey.shade800,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
        icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade400),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    required ThemeData theme,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          color: Colors.grey.shade500,
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Icon(prefixIcon, color: Colors.grey.shade400),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.grey.shade800.withOpacity(0.6),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 16,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade700, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.blueAccent, width: 1.5),
        ),
      ),
    );
  }

  void _showErrorSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showSuccessSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        backgroundColor: Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}
