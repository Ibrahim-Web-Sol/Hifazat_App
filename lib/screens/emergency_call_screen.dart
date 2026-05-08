import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/settings_provider.dart';

class EmergencyCallScreen extends ConsumerStatefulWidget {
  final bool isVideoCall; // Defines if it started as Audio or Video SOS
  
  const EmergencyCallScreen({super.key, this.isVideoCall = true});

  @override
  ConsumerState<EmergencyCallScreen> createState() => _EmergencyCallScreenState();
}

class _EmergencyCallScreenState extends ConsumerState<EmergencyCallScreen> with SingleTickerProviderStateMixin {
  late bool _isVideoEnabled;
  bool _isMuted = false;
  bool _isFrontCamera = true;
  
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _isVideoEnabled = widget.isVideoCall;
    
    // 🌸 Premium Emergency Pulse Animation
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isUrdu = ref.watch(settingsProvider).language == 'اردو (Urdu)';

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFF0F172A), // Luxury Dark Slate for Emergency
        body: Stack(
          children: [
            // 🌟 Placeholder for Real WebRTC Video Feed
            if (_isVideoEnabled)
              Container(
                width: double.infinity,
                height: double.infinity,
                color: const Color(0xFF1E293B),
                child: Center(
                  child: Icon(Icons.videocam_outlined, color: Colors.white.withOpacity(0.1), size: 100),
                ),
              ),

            // 🌸 Red Emergency Glows (Pulsing)
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return Positioned(
                  top: -100,
                  left: -50,
                  child: _buildGlow(const Color(0xFFE11D48), 300 + (_pulseController.value * 50)),
                );
              }
            ),
            
            SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // 🌟 Top Status Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.lock_rounded, size: 14, color: Color(0xFF10B981)),
                            const SizedBox(width: 8),
                            Text(
                              AppTranslator.t(ref, 'End-to-End Encrypted'),
                              style: GoogleFonts.inter(color: const Color(0xFF10B981), fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8, height: 8,
                                decoration: const BoxDecoration(color: Color(0xFFE11D48), shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                AppTranslator.t(ref, 'Emergency Call Active'),
                                style: GoogleFonts.poppins(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppTranslator.t(ref, 'Streaming live to trusted contacts...'),
                          style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 12),
                        ),
                      ],
                    ),
                  ),

                  // 🌟 Bottom Controls (Glassmorphism)
                  Container(
                    margin: const EdgeInsets.all(24),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildControlButton(
                              icon: _isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
                              isActive: !_isMuted,
                              onTap: () => setState(() => _isMuted = !_isMuted),
                            ),
                            _buildControlButton(
                              icon: _isVideoEnabled ? Icons.videocam_rounded : Icons.videocam_off_rounded,
                              isActive: _isVideoEnabled,
                              onTap: () => setState(() => _isVideoEnabled = !_isVideoEnabled),
                            ),
                            if (_isVideoEnabled)
                              _buildControlButton(
                                icon: Icons.flip_camera_ios_rounded,
                                isActive: true,
                                onTap: () => setState(() => _isFrontCamera = !_isFrontCamera),
                              ),
                            // Red End Call Button
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE11D48),
                                  shape: BoxShape.circle,
                                  boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.5), blurRadius: 15, offset: const Offset(0, 5))],
                                ),
                                child: const Icon(Icons.call_end_rounded, color: Colors.white, size: 28),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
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
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.3)),
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 100, sigmaY: 100), child: const SizedBox()),
    );
  }

  Widget _buildControlButton({required IconData icon, required bool isActive, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isActive ? Colors.white.withOpacity(0.2) : Colors.black.withOpacity(0.3),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: isActive ? Colors.white : const Color(0xFF94A3B8), size: 24),
      ),
    );
  }
}