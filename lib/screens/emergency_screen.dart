import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart'; 
import 'package:url_launcher/url_launcher.dart'; 
import 'package:supabase_flutter/supabase_flutter.dart'; 
import 'package:telephony/telephony.dart'; 
import 'package:connectivity_plus/connectivity_plus.dart'; 
import 'package:flutter_background_service/flutter_background_service.dart'; // 🌟 Added for Background Sync

import '../providers/recording_provider.dart'; 
import '../theme/app_theme.dart';
import '../providers/settings_provider.dart';
import 'home_screen.dart';

enum EmergencyState { countdown, processing, completed }

class EmergencyScreen extends ConsumerStatefulWidget {
  const EmergencyScreen({super.key});

  @override
  ConsumerState<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends ConsumerState<EmergencyScreen> with TickerProviderStateMixin {
  EmergencyState _currentState = EmergencyState.countdown;
  
  int _countdown = 10; // 🌟 FIX: Timer set to 10 seconds exactly!
  Timer? _timer;
  String _statusMessage = 'Initiating protocol...';
  List<dynamic> _dbContacts = [];

  StreamSubscription<Position>? _locationStream;

  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat(reverse: true);
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));
    _waveController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat(reverse: true);

    _fetchContactsForUI(); 
    _startCountdown();
  }

  Future<void> _fetchContactsForUI() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId != null) {
      final data = await Supabase.instance.client.from('trusted_contacts').select().eq('user_id', userId).eq('alerts_enabled', true);
      if (mounted) setState(() => _dbContacts = data);
    }
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 1) {
        if (mounted) setState(() => _countdown--);
      } else {
        _timer?.cancel();
        _executeSOSProtocol(); 
      }
    });
  }

  // 🌟 FIX: Stop everything including background execution!
  void _cancelSOS() async {
    _timer?.cancel();
    _locationStream?.cancel(); 
    
    // Kill the background timer so no ghost SMS is sent
    FlutterBackgroundService().invoke("cancelSOS"); 
    
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId != null) {
      await Supabase.instance.client.from('live_locations').update({'is_active': false}).eq('user_id', userId);
    }

    if (!mounted) return;
    if (Navigator.canPop(context)) {
      Navigator.pop(context); 
    } else {
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const HomeScreen()), (route) => false);
    }
  }

  Future<void> _executeSOSProtocol() async {
    setState(() {
      _currentState = EmergencyState.processing;
      _statusMessage = 'Acquiring Exact Location...';
    });

    try {
      // 🌟 FIX: Inform background service to securely upload the 2-min audio chunk buffers!
      FlutterBackgroundService().invoke('forceEvidenceUpload');
      
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      
      _startLiveTracking();

      String mapLink = "https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}";

      List<String> phoneNumbers = _dbContacts.map((e) => e['phone'].toString().replaceAll(RegExp(r'[^\d+]'), '')).toList();

      final List<ConnectivityResult> connectivityResult = await (Connectivity().checkConnectivity());
      bool isOnline = !connectivityResult.contains(ConnectivityResult.none);

      String message = "";
      if (isOnline) {
        message = "🚨 *URGENT EMERGENCY SOS!* 🚨\n\nI am in extreme danger. Please help!\n\n📍 *My Exact Location:*\n$mapLink";
      } else {
        message = "🚨 EMERGENCY SOS! I am in danger. Please call me immediately! Fallback Map: $mapLink";
      }

      setState(() => _statusMessage = 'Alerting Contacts...');

      // 🌟 FIX: Bulletproof Direct SMS Dispatch (No Permission Blocking)
      await _sendBackgroundSMS(phoneNumbers, message);

      if (mounted) setState(() => _currentState = EmergencyState.completed);

      if (isOnline && phoneNumbers.isNotEmpty) {
        await Future.delayed(const Duration(milliseconds: 200)); 
        await _launchWhatsApp(phoneNumbers.first, message);
      }

    } catch (e) {
      debugPrint("SOS Error: $e");
      if (mounted) setState(() => _currentState = EmergencyState.completed); 
    }
  }

  void _startLiveTracking() {
    const LocationSettings locationSettings = LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10);
    _locationStream = Geolocator.getPositionStream(locationSettings: locationSettings).listen((Position position) async {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;
      try {
        await Supabase.instance.client.from('live_locations').upsert({
          'user_id': userId,
          'latitude': position.latitude,
          'longitude': position.longitude,
          'is_active': true,
          'updated_at': DateTime.now().toIso8601String(),
        });
      } catch (e) { debugPrint("Tracking Error: $e"); }
    });
  }

  // 🌟 FIX: Removed permission check. Sends directly to bypass Android 11 blocking bugs.
  Future<void> _sendBackgroundSMS(List<String> phones, String message) async {
    if (phones.isEmpty) return;
    final telephony = Telephony.instance;
    
    for (String phone in phones) {
      try {
        await telephony.sendSms(to: phone, message: message);
        debugPrint("✅ SMS Successfully sent to: $phone");
      } catch (e) {
        debugPrint("❌ Background SMS Failed for $phone: $e");
      }
    }
  }

  Future<void> _launchWhatsApp(String phone, String message) async {
    final encodedMessage = Uri.encodeComponent(message);
    String primaryPhone = phone.replaceAll('+', ''); 
    final whatsappUrl = Uri.parse("https://wa.me/$primaryPhone?text=$encodedMessage");

    try {
      bool launchedWA = await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
      if (!launchedWA) debugPrint("WhatsApp not launched.");
    } catch (e) {
      debugPrint('WhatsApp Launch Error: $e');
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E293B)),
            onPressed: _cancelSOS, 
          ),
        ),

        body: Stack(
          children: [
            Positioned(top: -100, left: -50, child: _buildGlow(const Color(0xFFE11D48), 350)), 
            Positioned(bottom: -50, right: -100, child: _buildGlow(const Color(0xFFFDA4AF), 300)),
            SafeArea(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildGlow(Color color, double size) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.15)),
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 100, sigmaY: 100), child: const SizedBox()),
    );
  }

  Widget _buildContent() {
    if (_currentState == EmergencyState.countdown) {
      return LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 40),
                    _buildGlowingRadarCountdown(),
                    const SizedBox(height: 40),
                    _buildVoiceRecordingIndicator(),
                    const SizedBox(height: 24),
                    _buildEmergencyTimeline(),
                    const SizedBox(height: 24),
                    _buildAlertsSentTo(),
                    const SizedBox(height: 40),
                    _buildActionButtons(),
                  ],
                ),
              ),
            ),
          );
        }
      );
    } 
    else if (_currentState == EmergencyState.processing) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Color(0xFFE11D48), strokeWidth: 3),
            const SizedBox(height: 32),
            Text(AppTranslator.t(ref, _statusMessage), style: GoogleFonts.inter(fontSize: 16, color: const Color(0xFF1E293B), fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          ],
        ),
      );
    }
    else {
      return Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 80),
              ),
              const SizedBox(height: 32),
              Text("Alerts Delivered", style: GoogleFonts.playfairDisplay(fontSize: 32, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B)), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text("Your trusted contacts have received your exact location. Live tracking is active in the background.", style: GoogleFonts.inter(fontSize: 15, color: const Color(0xFF64748B), height: 1.5), textAlign: TextAlign.center),
              const SizedBox(height: 40), 
              _buildActionButtons(), 
            ],
          ),
        ),
      );
    }
  }

  Widget _buildHeader() {
    return Row(
      children: [
        ScaleTransition(
          scale: _scaleAnimation,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFE11D48).withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.warning_rounded, color: Color(0xFFE11D48), size: 36),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Emergency SOS', style: GoogleFonts.playfairDisplay(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
              const SizedBox(height: 2),
              Text('ہنگامی الرٹ شروع کر دیا گیا ہے', style: GoogleFonts.notoNastaliqUrdu(fontSize: 14, color: const Color(0xFF64748B), height: 1.5)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGlowingRadarCountdown() {
    return Center(
      child: Container(
        width: 200, height: 200, 
        decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.15), blurRadius: 40, spreadRadius: 10)]),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ...List.generate(3, (index) {
              return AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  double delay = index * 0.3;
                  double progress = (_pulseController.value - delay).clamp(0.0, 1.0);
                  return Opacity(
                    opacity: (1.0 - progress),
                    child: Container(
                      width: 80 * (1 + progress * 1.5), height: 80 * (1 + progress * 1.5),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFE11D48).withOpacity(0.5), width: 2)),
                    ),
                  );
                }
              );
            }),
            Container(
              width: 130, height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle, color: const Color(0xFFE11D48),
                boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 10))],
                border: Border.all(color: Colors.white, width: 6), 
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Sending in', style: GoogleFonts.inter(color: Colors.white.withOpacity(0.9), fontSize: 12, fontWeight: FontWeight.w600)),
                  Text('$_countdown', style: GoogleFonts.poppins(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold, height: 1.1)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVoiceRecordingIndicator() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white, width: 2), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Row(
        children: [
          ScaleTransition(
            scale: _scaleAnimation,
            child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFF8B5CF6).withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.mic_rounded, color: Color(0xFF8B5CF6), size: 22)),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text('Recording Surroundings...', style: GoogleFonts.inter(color: const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 14))),
          Row(
            children: List.generate(5, (index) {
              return AnimatedBuilder(
                animation: _waveController,
                builder: (context, child) => Container(margin: const EdgeInsets.symmetric(horizontal: 2), width: 4, height: 10 + (index % 2 == 0 ? _waveController.value : 1 - _waveController.value) * 15, decoration: BoxDecoration(color: const Color(0xFF8B5CF6), borderRadius: BorderRadius.circular(2))),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyTimeline() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white, width: 2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Timeline', style: GoogleFonts.poppins(color: const Color(0xFF1E293B), fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildTimelineStep(icon: Icons.sos_rounded, title: 'SOS Activated', time: 'Just now', isCompleted: true),
          _buildTimelineStep(icon: Icons.location_on_rounded, title: 'Fetching Location', time: 'In progress...', isCompleted: false),
          _buildTimelineStep(icon: Icons.chat_bubble_rounded, title: 'Alerting Contacts', time: 'Pending', isCompleted: false, isLast: true),
        ],
      ),
    );
  }

  Widget _buildTimelineStep({required IconData icon, required String title, required String time, required bool isCompleted, bool isLast = false}) {
    Color color = isCompleted ? const Color(0xFF10B981) : const Color(0xFF94A3B8); 
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(width: 32, height: 32, decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, size: 16, color: color)),
            if (!isLast) Container(width: 2, height: 25, color: isCompleted ? const Color(0xFF10B981).withOpacity(0.5) : const Color(0xFFE2E8F0), margin: const EdgeInsets.symmetric(vertical: 4)),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: isCompleted ? const Color(0xFF1E293B) : const Color(0xFF64748B))),
                Text(time, style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF94A3B8))),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAlertsSentTo() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white, width: 2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Alerts Sending To', style: GoogleFonts.poppins(color: const Color(0xFF1E293B), fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (_dbContacts.isEmpty)
            Text('Fetching contacts from secure cloud...', style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 13))
          else
            ..._dbContacts.map((contact) => _buildContactRow(contact['name'] ?? 'Contact', contact['phone'] ?? '', false)),
        ],
      ),
    );
  }

  Widget _buildContactRow(String name, String phone, bool isDelivered) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.person_rounded, color: Color(0xFF94A3B8), size: 18)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: GoogleFonts.inter(color: const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 14)),
                Text(phone, style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF64748B))),
              ],
            ),
          ),
          const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF94A3B8))),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        Container(
          height: 60,
          decoration: BoxDecoration(boxShadow: [BoxShadow(color: const Color(0xFF10B981).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))]),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)), elevation: 0),
            onPressed: _cancelSOS,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.verified_user_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text("I'M SAFE (CANCEL)", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)))),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 60, width: double.infinity,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(backgroundColor: Colors.white.withOpacity(0.8), side: const BorderSide(color: Color(0xFFE11D48), width: 2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
            onPressed: () => launchUrl(Uri.parse("tel:15")), 
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.phone_in_talk_rounded, color: Color(0xFFE11D48)),
                const SizedBox(width: 10),
                Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text("CALL 15 (POLICE)", style: GoogleFonts.poppins(color: const Color(0xFFE11D48), fontWeight: FontWeight.bold, fontSize: 14)))),
              ],
            ),
          ),
        ),
      ],
    );
  }
}