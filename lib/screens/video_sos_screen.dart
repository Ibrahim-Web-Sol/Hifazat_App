import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class VideoSOSScreen extends StatefulWidget {
  const VideoSOSScreen({super.key});

  @override
  State<VideoSOSScreen> createState() => _VideoSOSScreenState();
}

class _VideoSOSScreenState extends State<VideoSOSScreen> with SingleTickerProviderStateMixin {
  bool _isConnecting = true;
  String _contactName = "Live Control Room";
  String _contactPhone = ""; 
  
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _initiateVideoSOS();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initiateVideoSOS() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId != null) {
        final data = await Supabase.instance.client
            .from('trusted_contacts')
            .select()
            .eq('user_id', userId)
            .eq('alerts_enabled', true)
            .limit(1);

        if (data.isNotEmpty) {
          _contactName = data[0]['name'] ?? 'Live Control Room';
          _contactPhone = data[0]['phone'] ?? '';
        }
      }
    } catch (e) {
      debugPrint("Offline Deterrent Active");
    }

    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _isConnecting = false);

    // 📹 Attempt WhatsApp (Needs Internet)
    if (_contactPhone.isNotEmpty) {
      final String cleanPhone = _contactPhone.replaceAll(RegExp(r'[^\d+]'), '');
      final Uri whatsappUri = Uri.parse("https://wa.me/$cleanPhone");
      try {
        await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
      } catch (e) {
        debugPrint("WhatsApp failed. Showing deterrent.");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        children: [
          // Fake Camera Background
          Container(width: double.infinity, height: double.infinity, color: Colors.black, child: const Center(child: Icon(Icons.videocam_outlined, color: Colors.white12, size: 150))),
          
          Center(
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return Container(
                  width: 250 + (_pulseController.value * 50),
                  height: 250 + (_pulseController.value * 50),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFEC4899).withOpacity(0.15)),
                );
              }
            ),
          ),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEC4899),
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: const Color(0xFFEC4899).withOpacity(0.4), blurRadius: 30, spreadRadius: 10)],
                    ),
                    child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 48),
                  ),
                  const SizedBox(height: 32),
                  Text(_isConnecting ? "Initiating Protocol..." : "Connecting Live Feed...", style: GoogleFonts.inter(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  const SizedBox(height: 12),
                  Text("LIVE VIDEO SOS", style: GoogleFonts.poppins(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text("Target: $_contactName", style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 16)),
                  const SizedBox(height: 60),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(color: Color(0xFFE11D48), shape: BoxShape.circle),
                      child: const Icon(Icons.call_end_rounded, color: Colors.white, size: 32),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}