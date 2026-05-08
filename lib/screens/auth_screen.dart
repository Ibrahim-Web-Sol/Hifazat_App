import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pinput/pinput.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; 

import '../providers/settings_provider.dart';
import 'home_screen.dart';
import 'complete_profile_screen.dart'; 

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> with SingleTickerProviderStateMixin {
  bool _isLoginMode = true; 
  bool _isOtpScreen = false; 
  bool _isLoading = false; 
  bool _obscurePassword = true;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  
  late AnimationController _floatController;
  late Animation<double> _floatAnimation;

  StreamSubscription<AuthState>? _authStateSubscription;

  // 🌟 PASSWORD STRENGTH STATE VARIABLES
  double _passwordStrength = 0.0;
  String _passwordStrengthLabel = '';
  Color _passwordStrengthColor = Colors.transparent;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    
    _floatAnimation = Tween<double>(begin: 0.0, end: -12.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOutSine)
    );

    _authStateSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((data) async {
      if (!mounted) return;
      if (data.event == AuthChangeEvent.signedIn) {
        await _checkProfileAndRoute();
      }
    });
  }

  // ==========================================
  // 🌟 PASSWORD STRENGTH EVALUATOR
  // ==========================================
  void _evaluatePassword(String password) {
    if (password.isEmpty) {
      setState(() {
        _passwordStrength = 0.0;
        _passwordStrengthLabel = '';
      });
      return;
    }

    bool hasLetters = RegExp(r'[a-zA-Z]').hasMatch(password);
    bool hasNumbers = RegExp(r'[0-9]').hasMatch(password);
    bool hasSymbols = RegExp(r'[!@#\$&*~_=+^%()-]').hasMatch(password);

    double score = 0.0;
    if (password.length >= 6) score += 0.2; // Minimum length
    if (password.length >= 8) score += 0.2; // Good length
    if (hasLetters) score += 0.2;           // Has Alphabets
    if (hasNumbers) score += 0.2;           // Has Numbers
    if (hasSymbols) score += 0.2;           // Has Special Characters

    setState(() {
      _passwordStrength = score;
      if (score <= 0.4) {
        _passwordStrengthLabel = 'Weak';
        _passwordStrengthColor = const Color(0xFFFDA4AF); // Soft Pink
      } else if (score <= 0.8) {
        _passwordStrengthLabel = 'Good';
        _passwordStrengthColor = const Color(0xFFFBBF24); // Warm Amber/Gold
      } else {
        _passwordStrengthLabel = 'Strong ✨';
        _passwordStrengthColor = const Color(0xFF34D399); // Soft Mint Green
      }
    });
  }

  // ==========================================
  // 🌟 PROFILE CHECK & ROUTER ENGINE
  // ==========================================
  Future<void> _checkProfileAndRoute() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final metadata = user.userMetadata ?? {};
    final phone = metadata['phone'];
    final name = metadata['full_name'];

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (phone == null || phone.toString().isEmpty) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => CompleteProfileScreen(initialName: name?.toString())),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  @override
  void dispose() {
    _authStateSubscription?.cancel();
    _floatController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  // ==========================================
  // 🌟 AUTHENTICATION LOGIC
  // ==========================================
  Future<void> _authenticate() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      _showPremiumSnackbar('Please enter a valid email address');
      return;
    }
    if (password.length < 6) {
      _showPremiumSnackbar('Password must be at least 6 characters');
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isLoginMode) {
        // 🚀 LOGIN MODE
        final res = await Supabase.instance.client.auth.signInWithPassword(
          email: email,
          password: password,
        );
        if (res.session != null && mounted) {
          await _checkProfileAndRoute();
        }
      } else {
        // 🚀 REGISTRATION (SIGN UP) MODE
        try {
          await Supabase.instance.client.auth.signUp(
            email: email,
            password: password,
          );
          if (mounted) {
            setState(() {
              _isOtpScreen = true;
              _isLoading = false;
              _otpController.clear();
            });
            _showPremiumSnackbar('Verification code sent to your email! 🌸', isSuccess: true);
          }
        } on AuthException catch (e) {
          if (e.message.toLowerCase().contains('already registered')) {
            try {
              await Supabase.instance.client.auth.resend(
                type: OtpType.signup,
                email: email,
              );
              if (mounted) {
                setState(() {
                  _isOtpScreen = true;
                  _isLoading = false;
                  _otpController.clear();
                });
                _showPremiumSnackbar('Account pending verification. New code sent!', isSuccess: true);
              }
            } catch (resendError) {
              if (mounted) setState(() => _isLoading = false);
              _showPremiumSnackbar('Account already registered. Please Login.');
            }
          } else {
            if (mounted) setState(() => _isLoading = false);
            _showPremiumSnackbar(e.message);
          }
        }
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _isLoading = false);
      
      String errorMsg = e.message.toLowerCase();
      if (errorMsg.contains('invalid login credentials')) {
        _showPremiumSnackbar('Account not found or wrong password. Please Register first.');
      } else if (errorMsg.contains('already registered')) {
        _showPremiumSnackbar('Account already exists. Please Login instead.');
      } else if (errorMsg.contains('rate limit')) {
        _showPremiumSnackbar('Too many attempts. Please try again later.');
      } else {
        _showPremiumSnackbar('Authentication failed. Please check your details.');
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      
      String systemError = e.toString().toLowerCase();
      if (systemError.contains('socket') || systemError.contains('network') || systemError.contains('connection')) {
        _showPremiumSnackbar('Network Error! Please check your internet connection.');
      } else {
        _showPremiumSnackbar('An unexpected error occurred. Please try again.');
      }
    }
  }

  Future<void> _verifySignupOtp() async {
    if (_otpController.text.length < 6) {
      _showPremiumSnackbar('Please enter the 6-digit code');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final res = await Supabase.instance.client.auth.verifyOTP(
        type: OtpType.signup,
        email: _emailController.text.trim(),
        token: _otpController.text.trim(),
      );

      if (res.session != null && mounted) {
        await _checkProfileAndRoute();
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _isLoading = false);
      _showPremiumSnackbar('Invalid or expired code. Please check your email again.');
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      String systemError = e.toString().toLowerCase();
      if (systemError.contains('socket') || systemError.contains('network')) {
        _showPremiumSnackbar('Network Error! Please check your internet connection.');
      } else {
        _showPremiumSnackbar('An error occurred. Please try again.');
      }
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showPremiumSnackbar('Please enter your email first to reset password.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      if (mounted) {
        setState(() => _isLoading = false);
        _showPremiumSnackbar('Password reset link sent to your email!', isSuccess: true);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      _showPremiumSnackbar('Error sending reset link. Please try again.');
    }
  }

  Future<void> _authenticateWithSocial(OAuthProvider provider) async {
    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        provider,
        // 🌟 THE MISSING LINK: Yahan Supabase aur Browser ko batana zaroori hai ke wapis kahan aana hai!
        redirectTo: 'hifazatapp://login-callback', 
      );
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      _showPremiumSnackbar('Social login failed. Check Supabase settings.');
    }
  }

  void _showPremiumSnackbar(String message, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppTranslator.t(ref, message), style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white)),
        backgroundColor: isSuccess ? const Color(0xFF10B981) : const Color(0xFFE11D48),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(24),
        elevation: 10,
      ),
    );
  }

  // ==========================================
  // 🌟 UI BUILDERS
  // ==========================================
  @override
  Widget build(BuildContext context) {
    final isUrdu = ref.watch(settingsProvider).language == 'اردو (Urdu)';

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFFCF8F8), 
        body: Stack(
          children: [
            Positioned(top: -100, right: -50, child: _buildGlow(const Color(0xFFFDA4AF), 350)),
            Positioned(bottom: -50, left: -100, child: _buildGlow(const Color(0xFFD8B4FE), 400)),
            
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AnimatedBuilder(
                              animation: _floatAnimation,
                              builder: (context, child) {
                                return Transform.translate(
                                  offset: Offset(0, _floatAnimation.value),
                                  child: child,
                                );
                              },
                              child: Center(
                                child: Container(
                                  width: 90, height: 90,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(colors: [Color(0xFFE11D48), Color(0xFFBE123C)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                                    boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 10))],
                                    border: Border.all(color: Colors.white, width: 4),
                                  ),
                                  child: const Icon(Icons.shield_rounded, size: 40, color: Colors.white),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24), 
                            
                            ClipRRect(
                              borderRadius: BorderRadius.circular(32),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                                child: Container(
                                  padding: const EdgeInsets.all(24), 
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.65),
                                    borderRadius: BorderRadius.circular(32),
                                    border: Border.all(color: Colors.white, width: 2),
                                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 24, offset: const Offset(0, 10))],
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 500),
                                    child: _isOtpScreen ? _buildOtpView() : _buildEmailPasswordView(),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlow(Color color, double size) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.2)),
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80), child: const SizedBox()),
    );
  }

  // ==========================================
  // 🌟 VIEW 1: EMAIL & PASSWORD INPUT + SOCIALS
  // ==========================================
  Widget _buildEmailPasswordView() {
    return Column(
      key: const ValueKey('AuthView'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            AppTranslator.t(ref, _isLoginMode ? 'Welcome Back' : 'Create Account'),
            style: AppTranslator.getFontStyle(ref, fontSize: 26, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B), isTitle: true),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppTranslator.t(ref, _isLoginMode ? 'Enter your credentials to access your secure profile.' : 'Sign up securely to start your protection.'),
          style: AppTranslator.getFontStyle(ref, color: const Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w400),
        ),
        const SizedBox(height: 24), 

        Text(AppTranslator.t(ref, 'Email Address'), style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: const Color(0xFF1E293B), fontSize: 13)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))]),
          child: TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress, 
            style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w500, color: const Color(0xFF1E293B)),
            decoration: InputDecoration(
              hintText: 'example@email.com',
              hintStyle: GoogleFonts.poppins(color: const Color(0xFFCBD5E1), fontWeight: FontWeight.w500),
              prefixIcon: const Icon(Icons.alternate_email_rounded, color: Color(0xFFE11D48), size: 20),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE11D48), width: 1.5)),
              contentPadding: const EdgeInsets.symmetric(vertical: 18),
            ),
          ),
        ),
        const SizedBox(height: 16),

        Text(AppTranslator.t(ref, 'Password'), style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: const Color(0xFF1E293B), fontSize: 13)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))]),
          child: TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            onChanged: _evaluatePassword, // 🌟 Live Password Evaluation
            style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w500, color: const Color(0xFF1E293B)),
            decoration: InputDecoration(
              hintText: '••••••••',
              hintStyle: GoogleFonts.poppins(color: const Color(0xFFCBD5E1), fontWeight: FontWeight.w500),
              prefixIcon: const Icon(Icons.lock_outline_rounded, color: Color(0xFFE11D48), size: 20),
              suffixIcon: IconButton(
                icon: Icon(_obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: const Color(0xFF94A3B8), size: 20),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE11D48), width: 1.5)),
              contentPadding: const EdgeInsets.symmetric(vertical: 18),
            ),
          ),
        ),
        
        // 🌟 NEW: PASSWORD STRENGTH INDICATOR (Only for Sign Up)
        if (!_isLoginMode) ...[
          const SizedBox(height: 12),
          _buildPasswordStrengthIndicator(),
        ],
        
        // 🌟 FORGOT PASSWORD BUTTON
        if (_isLoginMode) ...[
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _isLoading ? null : _resetPassword,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                AppTranslator.t(ref, 'Forgot Password?'),
                style: GoogleFonts.inter(color: const Color(0xFFE11D48), fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ] else ...[
          const SizedBox(height: 24), // Extra spacing for sign up
        ],

        _buildPremiumButton(
          title: _isLoginMode ? 'LOGIN' : 'SIGN UP',
          icon: _isLoginMode ? Icons.login_rounded : Icons.person_add_rounded,
          onPressed: _isLoading ? () {} : _authenticate,
        ),
        
        const SizedBox(height: 24),
        
        Center(
          child: GestureDetector(
            onTap: () => setState(() { 
              _isLoginMode = !_isLoginMode; 
              _otpController.clear(); 
              _passwordController.clear();
              _isOtpScreen = false; 
              _passwordStrength = 0.0; // Reset indicator
            }),
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF64748B)),
                children: [
                  TextSpan(text: AppTranslator.t(ref, _isLoginMode ? "Don't have an account? " : "Already have an account? ")),
                  TextSpan(
                    text: AppTranslator.t(ref, _isLoginMode ? "Register" : "Login"),
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: const Color(0xFFE11D48)),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 20),

        Row(
          children: [
            const Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                AppTranslator.t(ref, 'Or continue with'),
                style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            const Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 1)),
          ],
        ),
        
        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: _buildSocialButton(
                iconWidget: Text('G', style: GoogleFonts.poppins(color: const Color(0xFF1E293B), fontSize: 22, fontWeight: FontWeight.bold)),
                label: 'Google',
                backgroundColor: Colors.white,
                textColor: const Color(0xFF1E293B),
                borderColor: const Color(0xFFE2E8F0),
                onTap: () => _authenticateWithSocial(OAuthProvider.google),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSocialButton(
                iconWidget: const Icon(Icons.facebook_rounded, color: Colors.white, size: 24),
                label: 'Facebook',
                backgroundColor: const Color(0xFF1877F2), 
                textColor: Colors.white,
                borderColor: Colors.transparent,
                onTap: () => _authenticateWithSocial(OAuthProvider.facebook),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================
  // 🌟 AESTHETIC PASSWORD STRENGTH WIDGET
  // ==========================================
  Widget _buildPasswordStrengthIndicator() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_passwordStrength > 0) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppTranslator.t(ref, 'Password Strength'),
                style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF64748B), fontWeight: FontWeight.w500),
              ),
              Text(
                AppTranslator.t(ref, _passwordStrengthLabel),
                style: GoogleFonts.inter(fontSize: 12, color: _passwordStrengthColor, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // 🌟 Animated Color Line
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 6,
              width: double.infinity,
              decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(4)),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: _passwordStrength,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  decoration: BoxDecoration(
                    color: _passwordStrengthColor,
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [BoxShadow(color: _passwordStrengthColor.withOpacity(0.5), blurRadius: 6)],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        // 🌟 Premium Suggestion Text
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.auto_awesome_rounded, size: 14, color: Color(0xFFFDA4AF)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                AppTranslator.t(ref, 'For best security, use a mix of letters, numbers, and symbols! 🌸'),
                style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF94A3B8), fontWeight: FontWeight.w500, height: 1.4),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================
  // 🌟 VIEW 2: OTP VERIFICATION 
  // ==========================================
  Widget _buildOtpView() {
    final defaultPinTheme = PinTheme(
      width: 45, height: 55,
      textStyle: GoogleFonts.poppins(fontSize: 22, color: const Color(0xFF1E293B), fontWeight: FontWeight.w700),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.transparent), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))]),
    );

    return Column(
      key: const ValueKey('OtpView'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: () => setState(() { _isOtpScreen = false; _otpController.clear(); }),
              child: Container(padding: const EdgeInsets.all(10), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E293B), size: 18)),
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(AppTranslator.t(ref, 'Verify Email'), style: AppTranslator.getFontStyle(ref, fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B), isTitle: true))),
          ],
        ),
        const SizedBox(height: 24),
        
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFE11D48).withOpacity(0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE11D48).withOpacity(0.1))),
          child: Row(
            children: [
              const Icon(Icons.mark_email_read_rounded, color: Color(0xFFE11D48), size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(AppTranslator.t(ref, 'Enter the 6-digit verification code sent to ${_emailController.text}'), style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 13, height: 1.5))),
            ],
          ),
        ),
        const SizedBox(height: 32),

        Center(
          child: Pinput(
            length: 6,
            controller: _otpController,
            defaultPinTheme: defaultPinTheme,
            focusedPinTheme: defaultPinTheme.copyDecorationWith(border: Border.all(color: const Color(0xFFE11D48), width: 2)),
            submittedPinTheme: defaultPinTheme.copyDecorationWith(color: const Color(0xFF10B981).withOpacity(0.05), border: Border.all(color: const Color(0xFF10B981).withOpacity(0.5), width: 1.5)),
            showCursor: true,
            onCompleted: (pin) => _verifySignupOtp(),
          ),
        ),
        const SizedBox(height: 32),

        _buildPremiumButton(
          title: 'VERIFY & CONTINUE',
          icon: Icons.check_circle_outline_rounded,
          onPressed: _isLoading ? () {} : _verifySignupOtp,
        ),
      ],
    );
  }

  Widget _buildPremiumButton({required String title, required IconData icon, required VoidCallback onPressed}) {
    return Container(
      width: double.infinity, height: 56, 
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFE11D48), Color(0xFFBE123C)]), borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))]),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
        child: _isLoading 
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(AppTranslator.t(ref, title), style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 1.0)))),
                  const SizedBox(width: 12),
                  Icon(icon, color: Colors.white, size: 20),
                ],
              ),
      ),
    );
  }

  // 🌟 HELPER WIDGET FOR SOCIAL BUTTONS
  Widget _buildSocialButton({required Widget iconWidget, required String label, required Color backgroundColor, required Color textColor, required Color borderColor, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: _isLoading ? null : onTap,
      child: Container(
        height: 52, 
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                iconWidget,
                const SizedBox(width: 6),
                Text(AppTranslator.t(ref, label), style: GoogleFonts.inter(color: textColor, fontSize: 14, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}