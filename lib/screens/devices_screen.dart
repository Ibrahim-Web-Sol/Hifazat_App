import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // 🌟 Added Supabase

import '../providers/settings_provider.dart';

class DevicesScreen extends ConsumerStatefulWidget {
  const DevicesScreen({super.key});

  @override
  ConsumerState<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends ConsumerState<DevicesScreen> {
  bool _isLoading = true;
  List<dynamic> _currentDevices = [];
  List<dynamic> _otherDevices = [];

  @override
  void initState() {
    super.initState();
    _fetchDynamicDevices();
  }

  // 🌟 REAL LOGIC: Fetch Devices from Supabase
  Future<void> _fetchDynamicDevices() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      // Supabase table 'user_devices' se data fetch kar raha hai
      final data = await Supabase.instance.client
          .from('user_devices')
          .select()
          .eq('user_id', userId)
          .order('last_active', ascending: false);

      List<dynamic> current = [];
      List<dynamic> other = [];

      for (var device in data) {
        if (device['is_active'] == true) {
          current.add(device);
        } else {
          other.add(device);
        }
      }

      if (mounted) {
        setState(() {
          _currentDevices = current;
          _otherDevices = other;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Devices Fetch Error: $e");
      // 🌟 FALLBACK: Agar table nahi bani toh app crash nahi hogi, ek dummy active device dikhayegi
      if (mounted) {
        setState(() {
          _currentDevices = [
            {
              'id': '1',
              'device_name': 'Current Mobile Device',
              'location': 'Active Session',
              'is_active': true,
              'last_active': 'Active Now'
            }
          ];
          _otherDevices = [];
          _isLoading = false;
        });
      }
    }
  }

  // 🌟 LOGOUT DEVICE LOGIC
  Future<void> _logoutDevice(String deviceId) async {
    try {
      await Supabase.instance.client.from('user_devices').delete().eq('id', deviceId);
      _fetchDynamicDevices(); // Refresh the list
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Device logged out successfully", style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold)),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        )
      );
    } catch (e) {
      debugPrint("Logout Error: $e");
    }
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
            icon: Icon(isUrdu ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded, color: const Color(0xFF1E293B)),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            AppTranslator.t(ref, 'Connected Devices'), 
            style: AppTranslator.getFontStyle(ref, fontSize: 18, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B))
          ),
          centerTitle: true,
        ),
        body: Stack(
          children: [
            Positioned(top: -50, right: -50, child: _buildGlow(const Color(0xFFFDA4AF), 250)),
            Positioned(top: 400, left: -100, child: _buildGlow(const Color(0xFFD8B4FE), 300)),
            
            SafeArea(
              child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: Color(0xFFE11D48)))
              : ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                children: [
                  Text(
                    AppTranslator.t(ref, 'Your Devices'), 
                    style: AppTranslator.getFontStyle(ref, fontSize: 32, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B), isTitle: true)
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppTranslator.t(ref, 'Manage the devices where your Hifazat account is currently logged in.'),
                    style: AppTranslator.getFontStyle(ref, color: const Color(0xFF64748B), fontSize: 14, fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: 32),
                  
                  // --- CURRENT DEVICE SECTION ---
                  if (_currentDevices.isNotEmpty) ...[
                    Text(AppTranslator.t(ref, 'CURRENT DEVICE'), style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF94A3B8), letterSpacing: 1.2)),
                    const SizedBox(height: 16),
                    ..._currentDevices.map((device) => _buildDeviceCard(
                      ref: ref,
                      icon: Icons.phone_iphone_rounded, 
                      deviceName: device['device_name'] ?? 'Unknown Device',
                      location: device['location'] ?? 'Unknown Location',
                      isActive: true,
                      time: 'Active Now',
                      onLogout: () {}, // Current device khud ko yahan se logout nahi karega
                    )),
                    const SizedBox(height: 32),
                  ],

                  // --- OTHER DEVICES SECTION ---
                  if (_otherDevices.isNotEmpty) ...[
                    Text(AppTranslator.t(ref, 'OTHER DEVICES'), style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF94A3B8), letterSpacing: 1.2)),
                    const SizedBox(height: 16),
                    ..._otherDevices.map((device) {
                      // Simple icon logic based on name
                      IconData dIcon = Icons.phone_iphone_rounded;
                      if (device['device_name'].toString().toLowerCase().contains('mac') || device['device_name'].toString().toLowerCase().contains('windows')) {
                        dIcon = Icons.laptop_mac_rounded;
                      } else if (device['device_name'].toString().toLowerCase().contains('pad') || device['device_name'].toString().toLowerCase().contains('tab')) {
                        dIcon = Icons.tablet_mac_rounded;
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: _buildDeviceCard(
                          ref: ref,
                          icon: dIcon,
                          deviceName: device['device_name'] ?? 'Unknown Device',
                          location: device['location'] ?? 'Unknown Location',
                          isActive: false,
                          time: device['last_active'] ?? 'Offline',
                          onLogout: () => _logoutDevice(device['id'].toString()),
                        ),
                      );
                    }),
                  ] else if (_currentDevices.isNotEmpty) ...[
                    // Agar koi aur device nahi hai
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Column(
                          children: [
                            const Icon(Icons.verified_user_rounded, color: Color(0xFFCBD5E1), size: 48),
                            const SizedBox(height: 16),
                            Text("No other active sessions found.", style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    )
                  ],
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

  Widget _buildDeviceCard({
    required WidgetRef ref, 
    required IconData icon, 
    required String deviceName, 
    required String location, 
    required bool isActive, 
    required String time,
    required VoidCallback onLogout, // 🌟 Dynamic Logout Callback
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        border: Border.all(color: Colors.white, width: 2),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: isActive 
                      ? const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF059669)]) 
                      : const LinearGradient(colors: [Color(0xFFF1F5F9), Color(0xFFE2E8F0)]),
                  shape: BoxShape.circle,
                  boxShadow: isActive ? [BoxShadow(color: const Color(0xFF10B981).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))] : [],
                ),
                child: Icon(icon, color: isActive ? Colors.white : const Color(0xFF64748B), size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(deviceName, style: AppTranslator.getFontStyle(ref, fontWeight: FontWeight.bold, fontSize: 17, color: const Color(0xFF1E293B))),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded, size: 12, color: Color(0xFF94A3B8)),
                        const SizedBox(width: 4),
                        Expanded( 
                          child: Text(
                            location, 
                            style: AppTranslator.getFontStyle(ref, color: const Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w500),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      if (isActive) ...[
                        Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                      ],
                      Flexible( 
                        child: Text(
                          AppTranslator.t(ref, time), 
                          style: AppTranslator.getFontStyle(ref, color: isActive ? const Color(0xFF10B981) : const Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isActive) ...[
                  const SizedBox(width: 12), 
                  GestureDetector(
                    onTap: onLogout, // 🌟 REAL LOGIC TRIGGERED
                    child: Text(
                      AppTranslator.t(ref, 'Log Out'), 
                      style: AppTranslator.getFontStyle(ref, color: const Color(0xFFE11D48), fontSize: 13, fontWeight: FontWeight.bold)
                    ),
                  ),
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }
}