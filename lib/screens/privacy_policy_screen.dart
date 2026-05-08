import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../providers/settings_provider.dart';

class PrivacyPolicyScreen extends ConsumerWidget {
  const PrivacyPolicyScreen({super.key});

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
            AppTranslator.t(ref, 'Privacy Policy'), 
            style: AppTranslator.getFontStyle(ref, fontSize: 18, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B))
          ),
          centerTitle: true,
        ),
        body: Stack(
          children: [
            Positioned(top: -50, right: -50, child: _buildGlow(const Color(0xFFD8B4FE), 250)),
            Positioned(bottom: 100, left: -100, child: _buildGlow(const Color(0xFFFDA4AF), 300)),
            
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
                        boxShadow: [BoxShadow(color: const Color(0xFF10B981).withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 8))],
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.privacy_tip_outlined, size: 40, color: Color(0xFF10B981)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  Center(
                    child: Text(
                      AppTranslator.t(ref, 'Data Protection'), 
                      style: AppTranslator.getFontStyle(ref, fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B), isTitle: true)
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      AppTranslator.t(ref, 'Last Updated: April 2026'),
                      style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1.0),
                    ),
                  ),
                  const SizedBox(height: 32),

                  _buildSectionCard(
                    ref: ref,
                    icon: Icons.location_on_rounded,
                    iconColor: const Color(0xFF0EA5E9),
                    title: '1. Data Collection',
                    body: 'We only collect data that is absolutely necessary for your safety. This includes your live location (only when SOS is active) and trusted contacts data.',
                  ),
                  _buildSectionCard(
                    ref: ref,
                    icon: Icons.mic_rounded,
                    iconColor: const Color(0xFFE11D48),
                    title: '2. Audio Recording',
                    body: 'Audio recordings triggered during Fake Calls or SOS events are stored locally on your device. We do not upload them to our servers unless you explicitly share them as evidence.',
                  ),
                  _buildSectionCard(
                    ref: ref,
                    icon: Icons.lock_rounded,
                    iconColor: const Color(0xFF10B981),
                    title: '3. End-to-End Encryption',
                    body: 'All communication between you and your trusted contacts, including live location sharing, is secured with military-grade encryption.',
                  ),
                  _buildSectionCard(
                    ref: ref,
                    icon: Icons.do_not_disturb_alt_rounded,
                    iconColor: const Color(0xFFF59E0B),
                    title: '4. Third-Party Sharing',
                    body: 'Hifazat will NEVER sell or share your personal data with third-party advertisers. Your safety and privacy are our only products.',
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

  Widget _buildSectionCard({required WidgetRef ref, required IconData icon, required Color iconColor, required String title, required String body}) {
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
                decoration: BoxDecoration(color: iconColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, size: 18, color: iconColor),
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
            // 🌟 THE FIX: copyWith(height: 1.6) for elegant line spacing
            style: AppTranslator.getFontStyle(ref, fontSize: 13, color: const Color(0xFF64748B), fontWeight: FontWeight.w500).copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }
}