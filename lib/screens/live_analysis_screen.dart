import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home_screen.dart';
import 'emergency_screen.dart'; 

class LiveAnalysisScreen extends ConsumerStatefulWidget {
  const LiveAnalysisScreen({super.key});

  @override
  ConsumerState<LiveAnalysisScreen> createState() => _LiveAnalysisScreenState();
}

class _LiveAnalysisScreenState extends ConsumerState<LiveAnalysisScreen> with TickerProviderStateMixin {
  
  // 🌟 DYNAMIC STATE VARIABLES (Synced with Background)
  String _liveTranscript = "System ready. Tap start to begin secure analysis.";
  double _currentDecibels = 0.0; 
  String _threatLevel = "Safe Environment"; 
  int _safetyScore = 100;
  
  bool _isUploading = false;
  bool _isAnalyzing = false;
  bool _isSosTriggered = false; 

  late AnimationController _pulseController;
  StreamSubscription? _updateSubscription;
  StreamSubscription? _sosSubscription;

  @override
  void initState() {
    super.initState();
    // 🌸 Premium Smooth Breathing Animation
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _checkCurrentState();
    _listenToBackgroundBrain();
  }

  // 🧠 Check agar background mein pehle se chal raha hai
  Future<void> _checkCurrentState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isAnalyzing = prefs.getBool('isShieldActive') ?? false;
      if (_isAnalyzing) {
        _pulseController.repeat(reverse: false);
        _liveTranscript = "Background Shield is Active. Listening securely...";
      } else {
        _liveTranscript = "Tap 'START ANALYSIS' to activate your digital shield.";
      }
    });
  }

  // 🧠 Dynamic Score Logic
  int _calculateSafetyScore(double db) {
    int score = 100;
    DateTime now = DateTime.now();
    if (now.hour >= 22 || now.hour <= 5) score -= 25; 
    if (db > 85) score -= 40;
    else if (db > 65) score -= 15;
    return score.clamp(15, 100);
  }

  // 📡 Background Service se Live Data Suno
  void _listenToBackgroundBrain() {
    _updateSubscription = FlutterBackgroundService().on('updateData').listen((event) {
      if (!mounted || event == null) return;
      setState(() {
        _currentDecibels = event['db'] ?? _currentDecibels;
        _liveTranscript = event['transcript'] ?? _liveTranscript;
        
        _safetyScore = _calculateSafetyScore(_currentDecibels);
        _threatLevel = _safetyScore < 50 ? "High Risk Area" : "Safe Environment";
      });
    });

    FlutterBackgroundService().on('sosUpdate').listen((event) {
      if (!mounted || event == null) return;
      setState(() {
        _isSosTriggered = true;
        _isUploading = true;
        _liveTranscript = event['status'] ?? "SECURING EVIDENCE...";
      });
    });

    _sosSubscription = FlutterBackgroundService().on('sosTriggered').listen((event) {
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const EmergencyScreen()));
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _updateSubscription?.cancel();
    _sosSubscription?.cancel();
    super.dispose();
  }

  // ==========================================
  // 🧠 START/STOP COMMANDS TO BACKGROUND
  // ==========================================
  Future<void> _toggleAnalysis() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isAnalyzing = !_isAnalyzing;
    });
    prefs.setBool('isShieldActive', _isAnalyzing);

    if (_isAnalyzing) {
      _pulseController.repeat(reverse: false);
      _liveTranscript = "Shield Activated. You can now close the app securely.";
      FlutterBackgroundService().invoke('toggleProtection', {'action': 'start'});
    } else {
      _pulseController.stop();
      _liveTranscript = "Shield Deactivated.";
      _currentDecibels = 0.0;
      _safetyScore = 100;
      _threatLevel = "Safe";
      FlutterBackgroundService().invoke('toggleProtection', {'action': 'stop'});
    }
  }

  void _showPremiumSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.shield_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white))),
          ],
        ),
        backgroundColor: const Color(0xFFE11D48), // Rose Red
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(24),
      ),
    );
  }

  // ==========================================
  // 🌸 LUXURY UI WIDGET BUILDERS
  // ==========================================
  
  Widget _buildCancelButton() {
    return Container(
      height: 65,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16), 
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white, 
          foregroundColor: const Color(0xFFE11D48), 
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
            side: const BorderSide(color: Color(0xFFE11D48), width: 2), 
          ),
          elevation: 0,
        ),
        onPressed: () {
          FlutterBackgroundService().invoke("cancelSOS");
          setState(() {
            _isSosTriggered = false;
            _isUploading = false;
            _liveTranscript = "SOS Cancelled. Resuming normal analysis...";
          });
          _showPremiumSnackbar("SOS Alert Cancelled Successfully.");
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cancel_rounded, size: 24),
            const SizedBox(width: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'CANCEL SOS',
                style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.0)
              )
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF1F2), // 🌸 Soft Blush Pink Background
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF4C0519)), // Deep Burgundy
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context); 
            } else {
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
            }
          },
        ),
        title: Text('Smart Analysis', style: GoogleFonts.playfairDisplay(color: const Color(0xFF4C0519), fontWeight: FontWeight.bold, fontSize: 24)),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // 🌸 Elegant Glowing Orbs
          Positioned(top: -100, left: -50, child: _buildGlow(const Color(0xFFFDA4AF), 300)), 
          Positioned(top: 400, right: -100, child: _buildGlow(const Color(0xFFE11D48), 250)), 
          
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  _buildRadarVisualizer(_isAnalyzing),
                  const SizedBox(height: 30),
                  
                  // 🌟 DYNAMIC SAFETY SCORE CARDS (Glassmorphism)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      children: [
                        Expanded(child: _buildMetricCard("Noise Level", "${_currentDecibels.toInt()} dB", Icons.graphic_eq_rounded, _currentDecibels > 80 ? const Color(0xFFE11D48) : const Color(0xFFF472B6))),
                        const SizedBox(width: 16),
                        Expanded(child: _buildMetricCard("Safety Score", "$_safetyScore/100", Icons.security_rounded, _safetyScore < 50 ? const Color(0xFFE11D48) : const Color(0xFF10B981))),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),

                  // 🌟 TRANSCRIPT PANEL (Frosted Glass)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Container(
                      height: 280, 
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 8))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(color: const Color(0xFFFFF1F2), shape: BoxShape.circle),
                                child: const Icon(Icons.transcribe_rounded, color: Color(0xFFE11D48), size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FittedBox(
                                  alignment: Alignment.centerLeft,
                                  fit: BoxFit.scaleDown,
                                  child: Text("Live Transcript", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519))),
                                ),
                              ),
                              if (_isAnalyzing && !_isSosTriggered) _buildLiveIndicator()
                            ],
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12.0),
                            child: Divider(color: Color(0xFFFECDD3), thickness: 1),
                          ),
                          Expanded(
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              child: Text(
                                _liveTranscript,
                                style: GoogleFonts.inter(
                                  fontSize: _isSosTriggered ? 18 : 15, 
                                  height: 1.6, 
                                  color: _isSosTriggered ? const Color(0xFFE11D48) : (_isAnalyzing ? const Color(0xFF4C0519) : const Color(0xFF9F1239).withOpacity(0.7)),
                                  fontStyle: _isAnalyzing && !_isSosTriggered ? FontStyle.italic : FontStyle.normal,
                                  fontWeight: _isSosTriggered ? FontWeight.bold : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // 🌟 ACTION BUTTONS
                  Padding(
                    padding: const EdgeInsets.only(bottom: 30, left: 24, right: 24),
                    child: Column(
                      children: [
                        if (_isSosTriggered) _buildCancelButton(),
                        _buildPremiumStartButton(_isAnalyzing),
                      ],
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

  Widget _buildGlow(Color color, double size) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.2)),
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80), child: const SizedBox()),
    );
  }

  // 🌸 Elegant Rose Gold Radar Visualizer
  Widget _buildRadarVisualizer(bool isRecording) {
    return SizedBox(
      height: 180,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isRecording)
            ...List.generate(3, (index) {
              return AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  double value = (_pulseController.value - (index * 0.3)).clamp(0.0, 1.0);
                  double opacity = 1.0 - value;
                  double size = 80 + (value * 120); 
                  return Container(
                    width: size, height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _isSosTriggered ? const Color(0xFFE11D48).withOpacity(opacity) : const Color(0xFFFDA4AF).withOpacity(opacity), 
                        width: 2
                      ),
                    ),
                  );
                },
              );
            }),
          
          Container(
            width: 85, height: 85,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isRecording 
                ? LinearGradient(colors: _isSosTriggered ? [const Color(0xFFE11D48), const Color(0xFFBE123C)] : [const Color(0xFFFDA4AF), const Color(0xFFE11D48)])
                : null,
              color: isRecording ? null : Colors.white,
              boxShadow: isRecording ? [BoxShadow(color: (_isSosTriggered ? const Color(0xFFE11D48) : const Color(0xFFFDA4AF)).withOpacity(0.5), blurRadius: 25, spreadRadius: 5)] : [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.2), blurRadius: 15, spreadRadius: 2)],
              border: isRecording ? null : Border.all(color: const Color(0xFFFDA4AF), width: 2),
            ),
            child: Icon(
              isRecording ? Icons.mic_rounded : Icons.mic_off_rounded,
              color: isRecording ? Colors.white : const Color(0xFFFDA4AF),
              size: 38,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.15), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown, 
                  child: Text(title, style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9F1239), fontWeight: FontWeight.w600))
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown, 
            child: Text(value, style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519)))
          ),
        ],
      ),
    );
  }

  Widget _buildLiveIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return Container(
              width: 8, height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _pulseController.value > 0.5 ? const Color(0xFFE11D48) : Colors.transparent,
              ),
            );
          }
        ),
        const SizedBox(width: 6),
        Text("LIVE", style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFFE11D48), letterSpacing: 1.0)),
      ],
    );
  }

  // 🌸 Gradient Premium Button
  Widget _buildPremiumStartButton(bool isRecording) {
    return Container(
      height: 65,
      decoration: BoxDecoration(
        gradient: isRecording ? null : const LinearGradient(colors: [Color(0xFFFDA4AF), Color(0xFFE11D48)]),
        color: isRecording ? Colors.white : null,
        borderRadius: BorderRadius.circular(35),
        boxShadow: isRecording ? [] : [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent, 
          shadowColor: Colors.transparent,
          foregroundColor: isRecording ? const Color(0xFFE11D48) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(35),
            side: isRecording ? const BorderSide(color: Color(0xFFE11D48), width: 2) : BorderSide.none,
          ),
          elevation: 0,
        ),
        onPressed: _isUploading ? null : _toggleAnalysis, 
        child: _isUploading 
          ? const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Color(0xFFE11D48), strokeWidth: 2)),
                SizedBox(width: 12),
                Text('UPLOADING EVIDENCE...', style: TextStyle(color: Color(0xFFE11D48), fontWeight: FontWeight.bold)),
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(isRecording ? Icons.stop_rounded : Icons.play_arrow_rounded, size: 24),
                const SizedBox(width: 12),
                FittedBox(
                  fit: BoxFit.scaleDown, 
                  child: Text(
                    isRecording ? 'STOP ANALYSIS' : 'START ANALYSIS', 
                    style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.0)
                  )
                ),
              ],
            ),
      ),
    );
  }
}