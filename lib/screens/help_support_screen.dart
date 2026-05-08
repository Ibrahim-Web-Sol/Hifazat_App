import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/settings_provider.dart';

class HelpSupportScreen extends ConsumerWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUrdu = ref.watch(settingsProvider).language == 'اردو (Urdu)';

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF1F2), // 🌸 Premium Soft Blush Background
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(isUrdu ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded, color: const Color(0xFF4C0519)),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            AppTranslator.t(ref, 'Help & Support'), 
            style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519))
          ),
          centerTitle: true,
        ),
        body: Stack(
          children: [
            // 🌸 Aesthetic Glowing Orbs in Background
            Positioned(top: -100, left: -50, child: _buildGlow(const Color(0xFFFDA4AF), 300)),
            Positioned(top: 400, right: -100, child: _buildGlow(const Color(0xFFE11D48), 250)),
            
            SafeArea(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                children: [
                  // 🌸 HIGH-END HERO CARD
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFDA4AF), Color(0xFFE11D48)], // Rose Gold Gradient
                        begin: Alignment.topLeft, 
                        end: Alignment.bottomRight
                      ),
                      borderRadius: BorderRadius.circular(36),
                      boxShadow: [
                        BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.3), blurRadius: 30, offset: const Offset(0, 15))
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.25), shape: BoxShape.circle),
                          child: const Icon(Icons.auto_awesome_rounded, size: 32, color: Colors.white),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          AppTranslator.t(ref, 'How can we\nassist you today?'), 
                          style: GoogleFonts.playfairDisplay(color: Colors.white, fontSize: 28, height: 1.2, fontWeight: FontWeight.w800)
                        ),
                        const SizedBox(height: 28),
                        
                        // 🌸 Elegant Floating Search Bar
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.95),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [BoxShadow(color: const Color(0xFF4C0519).withOpacity(0.1), blurRadius: 15, offset: const Offset(0, 5))],
                          ),
                          child: TextField(
                            style: GoogleFonts.inter(color: const Color(0xFF1E293B)),
                            decoration: InputDecoration(
                              hintText: AppTranslator.t(ref, 'Search for help...'),
                              hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontWeight: FontWeight.w500),
                              prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFFE11D48)),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(vertical: 18),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  
                  // 🌸 CONTACT SECTION
                  Text(AppTranslator.t(ref, 'GET IN TOUCH'), style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w800, color: const Color(0xFFE11D48), letterSpacing: 1.5)),
                  const SizedBox(height: 16),
                  
                  _buildAestheticSupportOption(ref, Icons.chat_bubble_outline_rounded, 'Live Chat', 'We reply instantly', onTap: (){}),
                  _buildAestheticSupportOption(
                    ref, 
                    Icons.mail_outline_rounded, 
                    'Email Support', 
                    'contact.hifazat@gmail.com',
                    onTap: () async {
                      final Uri emailLaunchUri = Uri(scheme: 'mailto', path: 'contact.hifazat@gmail.com', query: 'subject=Hifazat App Support Request');
                      if (await canLaunchUrl(emailLaunchUri)) await launchUrl(emailLaunchUri);
                    }
                  ),
                  _buildAestheticSupportOption(ref, Icons.phone_in_talk_outlined, 'Call Helpline', '24/7 Emergency Support', onTap: (){}),
                  
                  const SizedBox(height: 40),
                  
                  // 🌸 FAQs SECTION
                  Text(AppTranslator.t(ref, 'FREQUENTLY ASKED'), style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w800, color: const Color(0xFFE11D48), letterSpacing: 1.5)),
                  const SizedBox(height: 16),
                  
                  _buildAestheticFaqItem(context, ref, 'Does the app work without internet?', 'Yes! If you are offline, Hifazat automatically sends a direct native SMS with your emergency alert to your saved trusted contacts.'),
                  _buildAestheticFaqItem(context, ref, 'What is Smart Protection?', 'When active, violently shaking your phone for 3 seconds will silently trigger the SOS emergency protocol, even in the background.'),
                  _buildAestheticFaqItem(context, ref, 'How does the Evidence Recorder work?', 'It captures high-quality background audio during an emergency and securely uploads it to the cloud. This ensures your evidence cannot be destroyed.'),
                  _buildAestheticFaqItem(context, ref, 'How does Fake Call work?', 'Fake Call simulates a realistic incoming call. You can set a timer and choose a caller name like "Ammi" or "Dad" to safely escape uncomfortable situations.'),
                  
                  const SizedBox(height: 60),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🌸 Glow Effect Builder
  Widget _buildGlow(Color color, double size) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.15)),
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80), child: const SizedBox()),
    );
  }

  // 🌸 Elegant Contact Tiles
  Widget _buildAestheticSupportOption(WidgetRef ref, IconData icon, String title, String subtitle, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFFFFF1F2), shape: BoxShape.circle, border: Border.all(color: const Color(0xFFFECDD3), width: 1)),
              child: Icon(icon, color: const Color(0xFFE11D48), size: 24),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppTranslator.t(ref, title), style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16, color: const Color(0xFF4C0519))),
                  const SizedBox(height: 4),
                  Text(AppTranslator.t(ref, subtitle), style: GoogleFonts.inter(color: const Color(0xFF9F1239).withOpacity(0.8), fontSize: 13, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFFFDA4AF), size: 18),
          ],
        ),
      ),
    );
  }

  // 🌸 Premium Floating FAQ Items
  Widget _buildAestheticFaqItem(BuildContext context, WidgetRef ref, String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent, splashColor: Colors.transparent, highlightColor: Colors.transparent), 
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          title: Text(AppTranslator.t(ref, question), style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14, color: const Color(0xFF4C0519))),
          iconColor: const Color(0xFFE11D48),
          collapsedIconColor: const Color(0xFFFDA4AF),
          childrenPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            Text(
              AppTranslator.t(ref, answer),
              style: GoogleFonts.inter(color: const Color(0xFF9F1239).withOpacity(0.8), fontSize: 13, height: 1.6, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}