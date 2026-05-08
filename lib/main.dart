import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; 
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:telephony/telephony.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart'; 
import 'package:connectivity_plus/connectivity_plus.dart'; 
import 'package:geolocator/geolocator.dart'; // 🌟 NEW: For background location
import 'package:app_links/app_links.dart'; // 🌟 NEW: For Deep Linking
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/splash_screen.dart'; 
import 'screens/live_receiver_map_screen.dart'; // 🌟 Nayi screen (Jo hum agle step mein banayenge)

// 🌟 GLOBAL NAVIGATOR KEY (Deep Link Navigation ke liye zaroori hai)
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ==========================================
// 🚀 1. BACKGROUND SERVICE INITIALIZATION
// ==========================================
Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'hifazat_sos', 
    'Hifazat Shield Active', 
    description: 'Running 24/7 in background for your safety...', 
    importance: Importance.high, 
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart, 
      autoStart: false, 
      isForegroundMode: true,
      notificationChannelId: 'hifazat_sos',
      initialNotificationTitle: 'Hifazat Smart Shield',
      initialNotificationContent: 'Monitoring environment securely...',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false, 
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}

// ==========================================
// 🧠 2. THE HYBRID BACKGROUND ENGINE
// ==========================================
class BackgroundEngine {
  final ServiceInstance service;
  bool isSosTriggered = false;
  bool isCancelled = false; 
  bool isProtectionActive = true; 
  
  final AudioRecorder audioRecorder = AudioRecorder();
  Timer? chunkTimer;
  final List<String> audioChunks = [];
  bool isSwitchingChunk = false;

  BackgroundEngine(this.service);

  Future<void> startNewChunk() async {
    if (isSwitchingChunk || !isProtectionActive) return;
    isSwitchingChunk = true;
    try {
      if (await audioRecorder.isRecording()) {
        final path = await audioRecorder.stop();
        if (path != null) {
          audioChunks.add(path);
          if (audioChunks.length > 2) {
            final oldFile = File(audioChunks.removeAt(0));
            if (await oldFile.exists()) await oldFile.delete();
          }
        }
      }
      
      if (await audioRecorder.hasPermission()) {
        final dir = await getApplicationDocumentsDirectory();
        final newPath = '${dir.path}/evidence_${DateTime.now().millisecondsSinceEpoch}.m4a';
        
        // 🌟 HIGH-SENSITIVITY EVIDENCE CONFIGURATION
        await audioRecorder.start(
          const RecordConfig(
            encoder: AudioEncoder.aacLc, 
            bitRate: 128000,       
            sampleRate: 44100,     
            autoGain: true,        
            echoCancel: false,     
            noiseSuppress: false,  
          ), 
          path: newPath
        );
      }
    } catch (e) {
      debugPrint("Record Error: $e");
    } finally {
      isSwitchingChunk = false;
    }
  }

Future<void> triggerSOS(String reason) async {
    if (isSosTriggered) return;
    isSosTriggered = true;
    isCancelled = false;
    
    service.invoke('sosTriggered', {'reason': reason});

    debugPrint("🚨 SOS Initiated ($reason). Waiting 10 seconds for Cancellation...");
    for (int i = 10; i > 0; i--) {
      if (isCancelled) {
        debugPrint("🛑 SOS CANCELLED BY USER!");
        isSosTriggered = false;
        return; 
      }
      await Future.delayed(const Duration(seconds: 1));
    }

    if (isCancelled) return;
    debugPrint("🚀 10 SECONDS OVER! FIRING ACTIONS...");

    bool isOnline = false;
    try {
      final List<ConnectivityResult> connectivityResult = await (Connectivity().checkConnectivity());
      isOnline = !connectivityResult.contains(ConnectivityResult.none);
    } catch (e) {
      debugPrint("Connectivity Check Error: $e");
    }

    // 1. 🚀 UPLOAD EVIDENCE
    if (isOnline) {
      try {
        while (isSwitchingChunk) { await Future.delayed(const Duration(milliseconds: 100)); }
        final path = await audioRecorder.stop();
        if (path != null) audioChunks.add(path);

        List<String> uploadedUrls = [];
        final chunksToUpload = audioChunks.length > 2 ? audioChunks.sublist(audioChunks.length - 2) : audioChunks;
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
            await Supabase.instance.client.from('evidence_logs').insert({
              'user_id': userId,
              'file_url': uploadedUrls.join(", "),
              'title': 'SOS Alert: $reason', 
            });
            debugPrint("✅ Evidence Uploaded Successfully!");
          }
        }
      } catch (e) { debugPrint("Evidence Error: $e"); }
    } else {
      debugPrint("⚠️ Offline: Skipping Evidence Upload.");
    }

    // 2. 🚀 SMART OFFLINE SMS & DELAYED WHATSAPP ENGINE
    List<String> phonesToAlert = [];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload(); 
      phonesToAlert = prefs.getStringList('cached_contacts') ?? [];

      if (isOnline && phonesToAlert.isEmpty) {
        final userId = Supabase.instance.client.auth.currentUser?.id;
        if (userId != null) {
          final data = await Supabase.instance.client.from('trusted_contacts').select('phone').eq('user_id', userId).eq('alerts_enabled', true);
          phonesToAlert = data.map((e) => e['phone'].toString()).toList();
          await prefs.setStringList('cached_contacts', phonesToAlert); 
        }
      }
    } catch (e) {
      debugPrint("Contact Fetch Error: $e");
    }

    if (phonesToAlert.isNotEmpty) {
      final Telephony telephony = Telephony.instance; 
      
      // 🌟 GET LOCATION & CREATE LINKS
      String locationLink = "(Offline Mode)";
      if (isOnline) {
        try {
          Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
          locationLink = "https://maps.google.com/?q=${position.latitude},${position.longitude}";
        } catch(e) { debugPrint("Background Location Error: $e"); }
      }
      
      // 🌟 Purana hifazat.pk hata kar ye custom scheme wala link bhejain
      final userId = Supabase.instance.client.auth.currentUser?.id ?? 'unknown';
      String trackingLink = "hifazat://live?id=$userId"; 
      String onlineMessage = "🚨 URGENT SOS! I need help!\n\n📍 Location: $locationLink\n🔴 Watch LIVE (Open in Hifazat App): $trackingLink";
      String offlineMessage = "🚨 HELP! Emergency SOS Triggered. I need immediate assistance! Please contact me.";

      // ==========================================
      // STAGE 1: BACKGROUND NATIVE SMS FOR ALL
      // ==========================================
      for (String rawPhone in phonesToAlert) {
        try {
          String cleanPhone = rawPhone.replaceAll(RegExp(r'[^\d+]'), ''); 
          if (!cleanPhone.startsWith('+')) cleanPhone = '+$cleanPhone'; 
          
          String message = isOnline ? onlineMessage : offlineMessage;
          telephony.sendSms(to: cleanPhone, message: message);
          debugPrint("✅ Background SMS Sent Directly to $cleanPhone");
        } catch (e) {
          debugPrint("❌ Background SMS Failed for $rawPhone: $e");
        }
      }

      // ==========================================
      // STAGE 2: WHATSAPP SIRF 1ST CONTACT KE LIYE
      // ==========================================
      if (isOnline) {
        debugPrint("⏳ Waiting 6 Seconds before launching WhatsApp for 1st Contact...");
        await Future.delayed(const Duration(seconds: 6));
        
        try {
          // Sirf pehla number uthao list mein se
          String rawPhone = phonesToAlert.first; 
          String cleanPhone = rawPhone.replaceAll(RegExp(r'[^\d+]'), ''); 
          if (!cleanPhone.startsWith('+')) cleanPhone = '+$cleanPhone'; 
          
          await launchUrl(
            Uri.parse("whatsapp://send?phone=$cleanPhone&text=${Uri.encodeComponent(onlineMessage)}"), 
            mode: LaunchMode.externalApplication
          );
          debugPrint("✅ WhatsApp Launched for 1st Contact: $cleanPhone");
          
        } catch (e) {
          debugPrint("❌ WhatsApp Launch Failed: $e");
        }
      }

    } else {
      debugPrint("⚠️ No contacts found to send SMS/WhatsApp!");
    }

    isSosTriggered = false;
    startNewChunk();
  }

  void startEngines() {
    isProtectionActive = true;
    startNewChunk();
    
    chunkTimer = Timer.periodic(const Duration(minutes: 1), (timer) => startNewChunk());

    audioRecorder.onAmplitudeChanged(const Duration(milliseconds: 200)).listen((amp) {
      if (!isProtectionActive) return;
      
      double currentDb = amp.current + 100; 
      if (currentDb < 0) currentDb = 0;
      
      service.invoke('updateData', {'db': currentDb});
    });

    Future.delayed(const Duration(seconds: 5), () async {
      try {
        final userId = Supabase.instance.client.auth.currentUser?.id;
        if (userId != null) {
          final data = await Supabase.instance.client.from('trusted_contacts').select('phone').eq('user_id', userId).eq('alerts_enabled', true);
          final prefs = await SharedPreferences.getInstance();
          await prefs.setStringList('cached_contacts', data.map((e) => e['phone'].toString()).toList());
        }
      } catch(e) {}
    });
  }

  void stopEngines() async {
    isProtectionActive = false;
    chunkTimer?.cancel();
    final path = await audioRecorder.stop();
    if (path != null) audioChunks.add(path);
    for (String p in audioChunks) {
      final f = File(p);
      if (await f.exists()) await f.delete();
    }
    audioChunks.clear();
  }
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  await Supabase.initialize(
  url: dotenv.env['SUPABASE_URL']!,
  anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
);

  final engine = BackgroundEngine(service);
  engine.startEngines();

  service.on('toggleProtection').listen((event) {
    if (event?['action'] == 'start') engine.startEngines();
    else engine.stopEngines();
  });

  service.on('fireSOS').listen((event) {
    String reason = event?['reason'] ?? "Emergency Alert";
    engine.triggerSOS(reason);
  });

  service.on('cancelSOS').listen((event) {
    engine.isCancelled = true;
    engine.isSosTriggered = false;
  });

  service.on('stopService').listen((event) {
    engine.stopEngines();
    service.stopSelf(); 
  });
}

Future<void> main() async { 
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  await Supabase.initialize(
  url: dotenv.env['SUPABASE_URL']!,
  anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
);
  await initializeService(); 
  runApp(const ProviderScope(child: MyApp()));
}

// 🌟 CHANGED MYAPP TO STATEFUL WIDGET FOR DEEP LINKING
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  // ==========================================
  // 🌟 THE DEEP LINK LISTENER (LIFE360 STRATEGY)
  // ==========================================
  Future<void> _initDeepLinks() async {
    _appLinks = AppLinks();

    
    try {
      final Uri? initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) _handleIncomingLink(initialUri);
    } catch (e) {
      debugPrint("Deep Link Init Error: $e");
    }

    // 2. Agar app background mein (minimize) thi aur link click hua
    _linkSubscription = _appLinks.uriLinkStream.listen((Uri? uri) {
      if (uri != null) _handleIncomingLink(uri);
    }, onError: (err) {
      debugPrint("Deep Link Stream Error: $err");
    });
  }

  void _handleIncomingLink(Uri uri) {
    debugPrint("🔗 Link Detected: $uri");
    
    // 🌟 Check karein ke kya ye hamara WhatsApp wala link hai
    if (uri.scheme == 'https' && uri.host == 'track.hifazatapp.com') {
      final String? targetUserId = uri.queryParameters['id'];
      
      if (targetUserId != null && targetUserId.isNotEmpty) {
        // Direct map screen par le jao
        Future.delayed(const Duration(milliseconds: 500), () {
          if (navigatorKey.currentState != null) {
            navigatorKey.currentState!.push(
              MaterialPageRoute(
                builder: (_) => LiveReceiverMapScreen(targetUserId: targetUserId)
              )
            );
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HifazatApp',
      navigatorKey: navigatorKey, // 🌟 THIS IS CRITICAL FOR ROUTING FROM BACKGROUND
      theme: ThemeData(primaryColor: const Color(0xFFE11D48)),
      home: const SplashScreen(), 
    );
  }
}