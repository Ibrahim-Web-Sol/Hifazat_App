import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../providers/settings_provider.dart';

class TermsOfServiceScreen extends ConsumerWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUrdu = ref.watch(settingsProvider).language == 'اردو (Urdu)';

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFFCF8F8),
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(isUrdu ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded, color: const Color(0xFF1E293B)),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            AppTranslator.t(ref, 'Terms of Service'), 
            style: AppTranslator.getFontStyle(ref, fontSize: 18, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B))
          ),
          centerTitle: true,
        ),
        body: Stack(
          children: [
            Positioned(top: -50, right: -50, child: _buildGlow(const Color(0xFFFDA4AF), 250)),
            Positioned(bottom: 100, left: -100, child: _buildGlow(const Color(0xFFD8B4FE), 300)),
            
            SafeArea(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                children: [
                  // Premium Header Icon
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.8),
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 8))],
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.description_outlined, size: 40, color: Color(0xFFE11D48)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  Center(
                    child: Text(
                      AppTranslator.t(ref, 'Legal Agreement'), 
                      style: AppTranslator.getFontStyle(ref, fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B), isTitle: true)
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      AppTranslator.t(ref, 'Effective Date: April 2026'),
                      style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1.0),
                    ),
                  ),
                  const SizedBox(height: 32),

                  _buildSectionCard(
                    ref: ref,
                    icon: Icons.verified_rounded,
                    title: '1. Acceptance of Terms',
                    body: 'By downloading and using Hifazat, you agree to these terms. This app is designed as a personal safety tool, not a replacement for official law enforcement.',
                  ),
                  _buildSectionCard(
                    ref: ref,
                    icon: Icons.gavel_rounded,
                    title: '2. Misuse of SOS Feature',
                    body: 'Intentionally triggering false SOS alerts to spam contacts or overload emergency services is strictly prohibited and may result in account termination.',
                  ),
                  _buildSectionCard(
                    ref: ref,
                    icon: Icons.shield_rounded,
                    title: '3. Limitation of Liability',
                    body: 'While we strive for 100% uptime, network failures can happen. Hifazat is not legally liable for any harm resulting from delayed SMS delivery due to poor cellular reception.',
                  ),
                  _buildSectionCard(
                    ref: ref,
                    icon: Icons.block_rounded,
                    title: '4. Account Termination',
                    body: 'We reserve the right to suspend any account that violates these terms or attempts to reverse-engineer the application.',
                  ),
                  const SizedBox(height: 40),
                ],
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
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.15)),
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80), child: const SizedBox()),
    );
  }

  Widget _buildSectionCard({required WidgetRef ref, required IconData icon, required String title, required String body}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        border: Border.all(color: Colors.white, width: 2),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, size: 18, color: const Color(0xFF64748B)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppTranslator.t(ref, title), 
                  style: AppTranslator.getFontStyle(ref, fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            AppTranslator.t(ref, body), 
            // 🌟 THE FIX: copyWith(height: 1.6) laga diya gaya hai taake text ki lines mein khubsoorat space aaye
            style: AppTranslator.getFontStyle(ref, fontSize: 13, color: const Color(0xFF64748B), fontWeight: FontWeight.w500).copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }
}