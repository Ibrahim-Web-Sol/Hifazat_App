import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // 🌟 THE FIX: Supabase Import

// Aapki Screens ke imports
import 'auth_screen.dart'; 
import 'home_screen.dart'; // 🌟 THE FIX: Home Screen Import

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  
  // Screen ko smoothly clear karne ke liye variable
  bool _isContentVisible = true; 

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500), 
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _animationController.forward();

    // 🕒 🌟 STEP 1: 9 seconds par content ko smoothly ghayab (fade out) karein
    Timer(const Duration(milliseconds: 9000), () {
      if (mounted) {
        setState(() {
          _isContentVisible = false; // Is se sab kuch transparent ho jayega
        });
      }
    });

    // 🕒 🌟 STEP 2: 10 seconds par SMART AUTO-LOGIN CHECK
    Timer(const Duration(milliseconds: 10000), () {
      if (mounted) {
        // 🌟 REAL LOGIC: Check if user is already logged in
        final session = Supabase.instance.client.auth.currentSession;

        if (session != null) {
          // User pehlay se login hai -> Seedha Home Screen par jao
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              transitionDuration: Duration.zero, 
              reverseTransitionDuration: Duration.zero,
              pageBuilder: (_, __, ___) => const HomeScreen(),
            ),
          );
        } else {
          // Naya user hai ya logout kar chuka hai -> Auth Screen par jao
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              transitionDuration: Duration.zero, 
              reverseTransitionDuration: Duration.zero,
              pageBuilder: (_, __, ___) => const AuthScreen(),
            ),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF8F8), // Luxury Soft Blush
      body: AnimatedOpacity(
        // Jab _isContentVisible false hoga, toh poori screen smoothly fade out ho jayegi
        opacity: _isContentVisible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 800),
        child: Stack(
          children: [
            // 🌸 Background Soft Glows
            Positioned(top: -100, left: -50, child: _buildGlow(const Color(0xFFFDA4AF), 400)), 
            Positioned(bottom: -100, right: -50, child: _buildGlow(const Color(0xFFD8B4FE), 400)), 

            // 🌟 Main Content (Responsive Column Instead of Stack Alignments)
            SafeArea(
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    const Spacer(flex: 3), // Pushes content down smoothly
                    
                    // --- CENTER LOGO & TEXT ---
                    AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        return FadeTransition(
                          opacity: _fadeAnimation,
                          child: ScaleTransition(
                            scale: _scaleAnimation,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Shield Logo
                                Container(
                                  width: 120,
                                  height: 120,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFE11D48), Color(0xFFBE123C)], 
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFE11D48).withOpacity(0.4),
                                        blurRadius: 30,
                                        offset: const Offset(0, 15),
                                      )
                                    ],
                                    border: Border.all(color: Colors.white, width: 4),
                                  ),
                                  child: const Icon(Icons.shield_rounded, size: 56, color: Colors.white),
                                ),
                                const SizedBox(height: 32),
                                
                                // App Name
                                Text(
                                  'Hifazat.',
                                  style: GoogleFonts.playfairDisplay(
                                    fontSize: 48,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF1E293B),
                                    letterSpacing: -1.0,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                
                                // Tagline
                                Text(
                                  'Empowering Women, Every Step.',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF94A3B8),
                                    letterSpacing: 1.5,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                    ),

                    const Spacer(flex: 2), // Creates safe distance between tagline and loader

                    // --- BOTTOM LOADER (TEXT UP, LOADER DOWN) ---
                    Padding(
                      padding: const EdgeInsets.only(bottom: 50.0),
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Securing your world...',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFFCBD5E1),
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: 30,
                              height: 30,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                valueColor: AlwaysStoppedAnimation<Color>(const Color(0xFFE11D48).withOpacity(0.5)),
                                backgroundColor: const Color(0xFFE11D48).withOpacity(0.1),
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
          ],
        ),
      ),
    );
  }

  // --- PREMIUM WIDGET BUILDER ---
  Widget _buildGlow(Color color, double size) {
    return Container(
      width: size, 
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.15)),
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 90, sigmaY: 90), child: const SizedBox()),
    );
  }
}