import 'dart:ui';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; 
import 'package:permission_handler/permission_handler.dart'; 
import 'package:flutter_background_service/flutter_background_service.dart'; 
import 'package:shared_preferences/shared_preferences.dart'; 
import 'package:shake/shake.dart'; 
import 'package:record/record.dart'; 
import 'package:path_provider/path_provider.dart';
import 'package:telephony/telephony.dart'; 
import 'package:url_launcher/url_launcher.dart'; 
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart'; 

import '../providers/settings_provider.dart'; 
import '../theme/app_theme.dart';
import '../widgets/custom_bottom_nav.dart';
import '../services/hardware_sos_service.dart';
import 'emergency_screen.dart';
import 'live_analysis_screen.dart';
import 'map_screen.dart';
import 'evidence_log_screen.dart';
import 'settings_screen.dart'; 
import 'fake_call_setup_screen.dart';
import 'contacts_screen.dart';

import 'audio_sos_screen.dart';
import 'video_sos_screen.dart';
import 'dart:io' show Platform;

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  bool _isSmartProtectionActive = true;
  bool _isVoiceActivationActive = false; 

  bool _isEmergencyActionRunning = false;
  bool _isSosTriggeredUI = false; 
  
  late HardwareSOSService _hardwareSOSService;
  
  ShakeDetector? _shakeDetector;
  DateTime? _firstShakeTime;
  DateTime? _lastShakeTime;

  final AudioRecorder _audioRecorder = AudioRecorder();
  Timer? _chunkTimer;
  final List<String> _audioChunks = [];
  bool _isSwitchingChunk = false;

  final Battery _battery = Battery();
  int _batteryLevel = 0;
  BatteryState _batteryState = BatteryState.unknown;
  Timer? _batteryTimer; 

  bool _isDeviceOnline = true;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  StreamSubscription<Position>? _positionStreamSubscription; 

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    _checkVoiceActivationState();
    _setupSafetyShield();

    // 🌸 Premium Breathing Animation for SOS Button
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _initHardwareSOS();
    _initBattery(); 
    _initShakeDetector(); 
    _initNetworkListener(); 
    _syncContactsLocalCache();
  }

  // ==========================================
  // 🚀 LOGIC FUNCTIONS (100% UNTOUCHED & SAFE)
  // ==========================================
  Future<void> _syncContactsLocalCache() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId != null) {
        final data = await Supabase.instance.client.from('trusted_contacts').select('phone').eq('user_id', userId).eq('alerts_enabled', true);
        List<String> phones = data.map((e) => e['phone'].toString()).toList();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList('cached_contacts', phones);
      }
    } catch (e) {}
  }

  void _startLiveLocationTracking() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return;

    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    const LocationSettings locationSettings = LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5);

    _positionStreamSubscription = Geolocator.getPositionStream(locationSettings: locationSettings).listen((Position position) async {
      try {
        final existing = await Supabase.instance.client.from('live_locations').select('user_id').eq('user_id', userId).maybeSingle();
        if (existing != null) {
          await Supabase.instance.client.from('live_locations').update({'latitude': position.latitude, 'longitude': position.longitude, 'updated_at': DateTime.now().toIso8601String()}).eq('user_id', userId);
        } else {
          await Supabase.instance.client.from('live_locations').insert({'user_id': userId, 'latitude': position.latitude, 'longitude': position.longitude, 'updated_at': DateTime.now().toIso8601String()});
        }
      } catch(e) {}
    });
  }

  void _stopLiveLocationTracking() {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;
  }

  Future<void> _initNetworkListener() async {
    final List<ConnectivityResult> initialResult = await Connectivity().checkConnectivity();
    if (mounted) setState(() => _isDeviceOnline = !initialResult.contains(ConnectivityResult.none));

    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
      if (mounted) setState(() => _isDeviceOnline = !results.contains(ConnectivityResult.none));
    });
  }

  void _initShakeDetector() {
    _shakeDetector = ShakeDetector.autoStart(
      shakeThresholdGravity: 3.5, shakeSlopTimeMS: 500, 
      onPhoneShake: (dynamic event) {
        if (!_isSmartProtectionActive || _isEmergencyActionRunning) return;
        DateTime now = DateTime.now();
        if (_lastShakeTime == null || now.difference(_lastShakeTime!).inMilliseconds > 1500) _firstShakeTime = now;
        _lastShakeTime = now;
        if (_firstShakeTime != null && now.difference(_firstShakeTime!).inSeconds >= 3) {
          _triggerSOSFromUI("Device violently shaken continuously for 3 seconds");
          _firstShakeTime = null; _lastShakeTime = null;
        }
      },
    );
    if (!_isSmartProtectionActive) _shakeDetector?.stopListening();
  }

  void _startEvidenceRecording() {
    if (!_isVoiceActivationActive) return;
    _startNewChunk();
    _chunkTimer = Timer.periodic(const Duration(minutes: 1), (timer) => _startNewChunk());
  }

  void _stopEvidenceRecording() async {
    _chunkTimer?.cancel();
    if (await _audioRecorder.isRecording()) await _audioRecorder.stop();
  }

  Future<void> _startNewChunk() async {
    if (_isSwitchingChunk || !_isVoiceActivationActive) return;
    _isSwitchingChunk = true;
    try {
      if (await _audioRecorder.isRecording()) {
        final path = await _audioRecorder.stop();
        if (path != null) {
          _audioChunks.add(path);
          if (_audioChunks.length > 2) {
            final oldFile = File(_audioChunks.removeAt(0));
            if (await oldFile.exists()) await oldFile.delete();
          }
        }
      }
      
      if (await _audioRecorder.hasPermission()) {
        final dir = await getApplicationDocumentsDirectory();
        final newPath = '${dir.path}/evidence_ui_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _audioRecorder.start(
          const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 128000, sampleRate: 44100, autoGain: true, echoCancel: false, noiseSuppress: false), 
          path: newPath
        );
      }
    } catch (e) {} finally { _isSwitchingChunk = false; }
  }

  Future<void> _uploadEvidence(String reason) async {
    if (!_isVoiceActivationActive) return; 

    try {
      final List<ConnectivityResult> connectivityResult = await (Connectivity().checkConnectivity());
      if (connectivityResult.contains(ConnectivityResult.none)) return; 

      while (_isSwitchingChunk) { await Future.delayed(const Duration(milliseconds: 100)); }
      final path = await _audioRecorder.stop();
      if (path != null) _audioChunks.add(path);

      List<String> uploadedUrls = [];
      final chunksToUpload = _audioChunks.length > 2 ? _audioChunks.sublist(_audioChunks.length - 2) : _audioChunks;
      final userId = Supabase.instance.client.auth.currentUser?.id;

      if (userId != null && chunksToUpload.isNotEmpty) {
        for (String chunkPath in chunksToUpload) {
          File audioFile = File(chunkPath);
          if (await audioFile.exists()) {
            final fileName = chunkPath.split('/').last;
            await Supabase.instance.client.storage.from('evidence').upload('recordings/$fileName', audioFile);
            uploadedUrls.add(Supabase.instance.client.storage.from('evidence').getPublicUrl('recordings/$fileName'));
          }
        }
        if (uploadedUrls.isNotEmpty) {
          await Supabase.instance.client.from('evidence_logs').insert({'user_id': userId, 'file_url': uploadedUrls.join(", "), 'title': 'SOS Alert: $reason'});
        }
      }
    } catch (e) {}
    _startNewChunk(); 
  }

  Future<String> _getLiveLocationLink() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return "(Location Disabled by User)";
      
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return "(Permission Denied)";
      }
      
      if (permission == LocationPermission.deniedForever) return "(Permission Permanently Denied)";
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      return "https://maps.google.com/?q=${position.latitude},${position.longitude}";
    } catch (e) { return "(Location Fetch Error)"; }
  }

  void _triggerSOSFromUI(String reason) async {
    if (_isEmergencyActionRunning) return; 
    
    setState(() { _isEmergencyActionRunning = true; _isSosTriggeredUI = true; });
    _showPremiumAlert('SOS TRIGGERED! Cancelling in 10 seconds...');
    Navigator.push(context, MaterialPageRoute(builder: (_) => const EmergencyScreen()));
    _startLiveLocationTracking();

    String locationLink = "(Offline Mode)"; 
    if (_isDeviceOnline) {
      locationLink = "Fetching Live Location...";
      _getLiveLocationLink().then((link) => locationLink = link);
    }

    for (int i = 10; i > 0; i--) {
      if (!_isEmergencyActionRunning) {
        _stopLiveLocationTracking();
        setState(() => _isSosTriggeredUI = false);
        return; 
      }
      await Future.delayed(const Duration(seconds: 1));
    }

    if (!_isEmergencyActionRunning) return;

    final userId = Supabase.instance.client.auth.currentUser?.id ?? 'unknown';
    String trackingLink = "https://track.hifazatapp.com/live?id=$userId"; 
    String onlineMessage = "🚨 URGENT SOS! I need help!\n\n📍 Exact Location: $locationLink\n🔴 Watch my LIVE movement: $trackingLink";
    String offlineMessage = "🚨 HELP! Emergency SOS Triggered. I need immediate Help! Please contact me. Sent via Hifazat App."; 

    List<String> phonesToAlert = [];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      phonesToAlert = prefs.getStringList('cached_contacts') ?? [];

      if (_isDeviceOnline && phonesToAlert.isEmpty && userId != 'unknown') {
        final data = await Supabase.instance.client.from('trusted_contacts').select('phone').eq('user_id', userId).eq('alerts_enabled', true);
        phonesToAlert = data.map((e) => e['phone'].toString()).toList();
        await prefs.setStringList('cached_contacts', phonesToAlert); 
      }
    } catch (e) {}

    // ==========================================
    // 🌟 SMART SMS & WHATSAPP DELIVERY LOGIC
    // ==========================================
    if (phonesToAlert.isNotEmpty) {
      if (!_isDeviceOnline) {
        // 🔴 OFFLINE MODE: Launch Native SMS App
        debugPrint("📱 Launching Native SMS App for offline delivery...");
        
        // Android ke liye ';', iOS ke liye ','
        String separator = Platform.isIOS ? ',' : ';'; 

        String allPhones = phonesToAlert.map((p) {
          String clean = p.replaceAll(RegExp(r'[^\d+]'), '');
          if (clean.startsWith('+92') && clean.length == 13) return '0${clean.substring(3)}';
          if (clean.startsWith('92') && clean.length == 12) return '0${clean.substring(2)}';
          return clean;
        }).join(separator);

        String encodedMessage = Uri.encodeComponent(offlineMessage);
        final Uri smsUri = Uri.parse('sms:$allPhones?body=$encodedMessage');

        try {
          if (await canLaunchUrl(smsUri)) {
            await launchUrl(smsUri, mode: LaunchMode.externalApplication);
          } else {
            // Fallback: Agar ';' se app launch na ho toh ',' try karo
            final Uri fallbackUri = Uri.parse('sms:${allPhones.replaceAll(';', ',')}?body=$encodedMessage');
            await launchUrl(fallbackUri, mode: LaunchMode.externalApplication);
          }
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: Colors.white), 
                    const SizedBox(width: 12), 
                    Expanded(child: Text("Please tap SEND in your SMS app!", style: GoogleFonts.inter(fontWeight: FontWeight.bold)))
                  ],
                ), 
                backgroundColor: const Color(0xFF10B981), 
                behavior: SnackBarBehavior.floating, 
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))
              )
            );
          }
        } catch (e) {
          debugPrint("❌ SMS Launch Failed: $e");
        }
      } else {
        // 🟢 ONLINE MODE: Launch WhatsApp
        await Future.delayed(const Duration(seconds: 3)); 
        try {
          String cleanPhone = phonesToAlert.first.replaceAll(RegExp(r'[^\d+]'), ''); 
          
          // WhatsApp ke liye +92 format
          String whatsappPhone = cleanPhone;
          if (whatsappPhone.startsWith('03') && whatsappPhone.length == 11) {
            whatsappPhone = '+92${whatsappPhone.substring(1)}';
          } else if (!whatsappPhone.startsWith('+')) {
            whatsappPhone = '+$whatsappPhone'; 
          }
          
          await launchUrl(Uri.parse("whatsapp://send?phone=$whatsappPhone&text=${Uri.encodeComponent(onlineMessage)}"), mode: LaunchMode.externalApplication);
        } catch (e) {
          debugPrint("❌ WhatsApp Launch Failed: $e");
        }
      }
    }

    await _uploadEvidence(reason);
    if (mounted) setState(() { _isEmergencyActionRunning = false; _isSosTriggeredUI = false; });
  }

  void cancelSOS() {
    _stopLiveLocationTracking(); 
    setState(() => _isEmergencyActionRunning = false);
  }

  Future<void> _checkVoiceActivationState() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _isVoiceActivationActive = prefs.getBool('isShieldActive') ?? false);
      if (_isVoiceActivationActive) _startEvidenceRecording(); 
    }
  }

  Future<void> _setupSafetyShield() async {
    Map<Permission, PermissionStatus> statuses = await [Permission.microphone, Permission.sms, Permission.location, Permission.notification, Permission.systemAlertWindow].request();
    if (statuses[Permission.microphone]!.isGranted && statuses[Permission.sms]!.isGranted) {
      final service = FlutterBackgroundService();
      if (!(await service.isRunning()) && _isSmartProtectionActive) await service.startService();
    } else _showPermissionDialog();
  }

  void _showPermissionDialog() {
    showDialog(context: context, builder: (context) => AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), title: Row(children: [const Icon(Icons.security_rounded, color: Color(0xFFE11D48)), const SizedBox(width: 10), Text("Security Alert", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18))]), content: Text("Hifazat needs Microphone, SMS, and Location permissions to protect you.", style: GoogleFonts.inter(color: const Color(0xFF64748B), height: 1.5)), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text("Later", style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontWeight: FontWeight.bold))), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE11D48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), onPressed: () { openAppSettings(); Navigator.pop(context); }, child: Text("Open Settings", style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold)))],));
  }

  void _toggleSmartProtection(bool val) async {
    setState(() => _isSmartProtectionActive = val);
    final service = FlutterBackgroundService();
    if (val) {
      _shakeDetector?.startListening(); 
      if (!(await service.isRunning())) await service.startService(); 
    } else {
      _shakeDetector?.stopListening(); 
      service.invoke("stopService"); 
    }
  }

  void _toggleVoiceActivation(bool val) async {
    setState(() => _isVoiceActivationActive = val);
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool('isShieldActive', val);

    if (val) {
      _startEvidenceRecording(); 
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('🎙️ Background Audio Evidence Started!', style: GoogleFonts.inter(color: Colors.white)), backgroundColor: const Color(0xFFFDA4AF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), behavior: SnackBarBehavior.floating));
    } else {
      _stopEvidenceRecording(); 
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('⚠️ Background Audio Evidence Stopped.', style: GoogleFonts.inter(color: Colors.white)), backgroundColor: const Color(0xFF94A3B8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), behavior: SnackBarBehavior.floating));
    }
  }

  void _initHardwareSOS() {
    _hardwareSOSService = HardwareSOSService(onSOSTriggered: () => _triggerSOSFromUI('Volume Button Pressed for 5 Seconds'));
    _hardwareSOSService.startListening();
  }

  Future<void> _initBattery() async {
    final level = await _battery.batteryLevel;
    if (mounted) setState(() => _batteryLevel = level);
    _battery.onBatteryStateChanged.listen((state) async {
      final newLevel = await _battery.batteryLevel;
      if (mounted) setState(() { _batteryState = state; _batteryLevel = newLevel; });
    });
  }

  void _showPremiumAlert(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Row(children: [const Icon(Icons.warning_rounded, color: Colors.white), const SizedBox(width: 12), Expanded(child: Text(msg, style: GoogleFonts.inter(fontWeight: FontWeight.bold, letterSpacing: 1.1)))],), backgroundColor: const Color(0xFFE11D48), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), margin: const EdgeInsets.all(16)));
  }

  int calculateSecurityScore() {
    int score = 40; 
    if (_isSmartProtectionActive) score += 30; 
    if (_isVoiceActivationActive) score += 30; 
    return score;
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    _stopLiveLocationTracking(); 
    _shakeDetector?.stopListening();
    _stopEvidenceRecording();
    _hardwareSOSService.stopListening();
    _pulseController.dispose();
    _batteryTimer?.cancel(); 
    super.dispose();
  }

  // ==========================================
  // 🌸 LUXURY AESTHETIC UI BUILDER
  // ==========================================
  @override
  Widget build(BuildContext context) {
    int score = calculateSecurityScore();
    final settings = ref.watch(settingsProvider);
    final isUrdu = settings.language == 'اردو (Urdu)';

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF1F2), // 🌸 Soft Blush Pink Background
        body: Stack(
          children: [
            // 🌸 Glowing Pastel Background Orbs
            Positioned(top: -150, left: isUrdu ? null : -50, right: isUrdu ? -50 : null, child: _buildGlow(const Color(0xFFFDA4AF), 300)),
            Positioned(top: 250, right: isUrdu ? null : -100, left: isUrdu ? -100 : null, child: _buildGlow(const Color(0xFFE11D48), 250)),
            Positioned(bottom: -50, left: isUrdu ? null : 50, right: isUrdu ? 50 : null, child: _buildGlow(const Color(0xFFF472B6), 200)),

            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 32),
                    
                    _buildPremiumScoreCard(score, _isDeviceOnline),
                    const SizedBox(height: 24),
                    
                    _buildPremiumToggle(
                      title: 'Smart Protection',
                      subtitle: 'Auto-location & 3s Shake to SOS', 
                      icon: Icons.shield_moon_rounded,
                      isActive: _isSmartProtectionActive,
                      onChanged: _toggleSmartProtection, 
                      activeColor: const Color(0xFFE11D48), // Deep Rose
                    ),
                    const SizedBox(height: 16),
                    _buildPremiumToggle(
                      title: 'Evidence Recorder', 
                      subtitle: 'Record secure audio in background',
                      icon: Icons.mic_rounded,
                      isActive: _isVoiceActivationActive,
                      onChanged: _toggleVoiceActivation, 
                      activeColor: const Color(0xFF8B5CF6), // Soft Lilac
                      showPulse: _isVoiceActivationActive,
                    ),
                    const SizedBox(height: 36),

                    Text(AppTranslator.t(ref, "QUICK TOOLS"), style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w800, color: const Color(0xFFE11D48), letterSpacing: 1.5)),
                    const SizedBox(height: 16),
                    _buildQuickActionsGrid(),
                    
                    const SizedBox(height: 140), // Spacing for floating button
                  ],
                ),
              ),
            ),

            // 🌸 Elegant Gradient SOS Button at Bottom
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                padding: const EdgeInsets.only(bottom: 24, left: 32, right: 32),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter, end: Alignment.topCenter,
                    colors: [const Color(0xFFFFF1F2), const Color(0xFFFFF1F2).withOpacity(0.0)],
                  )
                ),
                child: _buildEmergencySOSButton(),
              ),
            ),
          ],
        ),
        bottomNavigationBar: CustomBottomNav(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() => _currentIndex = index);
            if (index == 1) Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactsScreen())); 
          },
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

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hifazat.', style: GoogleFonts.playfairDisplay(fontSize: 34, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519), letterSpacing: -0.5)),
            Text(AppTranslator.t(ref, 'Your digital guardian'), style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF9F1239), fontWeight: FontWeight.w500)),
          ],
        ),
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white, 
              borderRadius: BorderRadius.circular(18), 
              boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 5))]
            ),
            child: const Icon(Icons.tune_rounded, color: Color(0xFF4C0519), size: 24),
          ),
        ),
      ],
    );
  }

  Widget _buildPremiumScoreCard(int score, bool isOnline) {
    bool isSafe = score > 70;
    Color statusColor = isSafe ? const Color(0xFF10B981) : const Color(0xFFE11D48);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.15), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 80, height: 80,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(value: score / 100, strokeWidth: 8, backgroundColor: const Color(0xFFFFF1F2), valueColor: AlwaysStoppedAnimation<Color>(statusColor), strokeCap: StrokeCap.round),
                Center(child: Text('$score', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519)))),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppTranslator.t(ref, 'Safety Status'), style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF9F1239), fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(AppTranslator.t(ref, isSafe ? 'Secure & Active' : 'Action Required'), style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: statusColor)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.battery_charging_full_rounded, size: 14, color: _batteryLevel > 20 ? const Color(0xFF10B981) : const Color(0xFFE11D48)),
                    const SizedBox(width: 4),
                    Flexible(child: Text('$_batteryLevel% Battery', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF64748B), fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 12), 
                    Icon(isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded, size: 14, color: isOnline ? const Color(0xFF10B981) : const Color(0xFFF59E0B)),
                    const SizedBox(width: 4),
                    Flexible(child: Text(isOnline ? 'Online & Synced' : 'Offline Mode', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF64748B), fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPremiumToggle({required String title, required String subtitle, required IconData icon, required bool isActive, required Function(bool) onChanged, required Color activeColor, bool showPulse = false}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isActive ? activeColor.withOpacity(0.03) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: isActive ? activeColor.withOpacity(0.15) : Colors.transparent),
        boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.1), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: isActive ? activeColor.withOpacity(0.1) : const Color(0xFFFFF1F2), shape: BoxShape.circle),
            child: Icon(icon, color: isActive ? activeColor : const Color(0xFFFDA4AF), size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(AppTranslator.t(ref, title), style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519)), overflow: TextOverflow.ellipsis)),
                    if (showPulse) ...[const SizedBox(width: 8), SizedBox(width: 8, height: 8, child: CircularProgressIndicator(strokeWidth: 2, color: activeColor))]
                  ],
                ),
                const SizedBox(height: 2),
                Text(AppTranslator.t(ref, subtitle), style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF9F1239).withOpacity(0.8), fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: isActive, 
            onChanged: onChanged,
            activeColor: Colors.white,
            activeTrackColor: activeColor,
            inactiveTrackColor: const Color(0xFFFECDD3),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid() {
    return GridView.count(
      crossAxisCount: 2, 
      shrinkWrap: true, 
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16, 
      crossAxisSpacing: 16, 
      childAspectRatio: 1.1, // 🌸 Slightly rectangular for elegance
      children: [
        _buildActionGlassCard('Video SOS', Icons.videocam_rounded, const Color(0xFFF43F5E), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VideoSOSScreen()))),
        _buildActionGlassCard('Audio SOS', Icons.phone_in_talk_rounded, const Color(0xFFE11D48), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AudioSOSScreen()))),
        _buildActionGlassCard('Fake Call', Icons.call_rounded, const Color(0xFFA855F7), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FakeCallSetupScreen()))),
        _buildActionGlassCard('Live Map', Icons.map_rounded, const Color(0xFF14B8A6), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MapScreen()))),
        _buildActionGlassCard('Analysis', Icons.graphic_eq_rounded, const Color(0xFF0EA5E9), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveAnalysisScreen()))),
        _buildActionGlassCard('Evidence', Icons.shield_rounded, const Color(0xFFF59E0B), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EvidenceLogScreen()))),
      ],
    );
  }

  Widget _buildActionGlassCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28), // 🌸 Elegant Squircle Shape
          boxShadow: [BoxShadow(color: color.withOpacity(0.12), blurRadius: 15, offset: const Offset(0, 8))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 26),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(AppTranslator.t(ref, title), style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencySOSButton() {
    return ScaleTransition(
      scale: _pulseAnimation,
      child: Container(
        height: 65,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(35),
          gradient: const LinearGradient(
            colors: [Color(0xFFFDA4AF), Color(0xFFE11D48)], // 🌸 Rose Gold to Ruby Gradient
          ),
          boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.4), blurRadius: 25, offset: const Offset(0, 10))],
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(35)),
          ),
          onPressed: () => _triggerSOSFromUI("Manual Panic Button"),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.emergency_rounded, color: Colors.white, size: 24),
              const SizedBox(width: 12),
              Text(
                AppTranslator.t(ref, 'EMERGENCY SOS'), 
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.5)
              ),
            ],
          ),
        ),
      ),
    );
  }
}