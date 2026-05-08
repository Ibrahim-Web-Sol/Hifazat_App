import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_map/flutter_map.dart'; 
import 'package:latlong2/latlong.dart'; 
import 'package:battery_plus/battery_plus.dart'; 


import '../widgets/custom_bottom_nav.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with SingleTickerProviderStateMixin {
  // ==========================================
  // 🚀 AAPKI EXACT STATE VARIABLES
  // ==========================================
  int _currentIndex = 2; 
  
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  bool _hasPermission = true;
  bool _isLoading = true;
  Position? _currentPosition;
  StreamSubscription<Position>? _positionStreamSubscription;
  String _speed = "0 km/h";

  final MapController _mapController = MapController();

  // 🌟 NEW: Battery Engine Variables
  final Battery _battery = Battery();
  int _batteryLevel = 0;
  StreamSubscription<BatteryState>? _batterySubscription;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 2.5).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );

    _checkAndRequestLocation();
    _initBattery(); // 🌟 NEW: Start Battery Listener
  }

  // ==========================================
  // 🌟 DYNAMIC BATTERY ENGINE
  // ==========================================
  Future<void> _initBattery() async {
    // Aatay hi current battery level check karo
    final level = await _battery.batteryLevel;
    if (mounted) setState(() => _batteryLevel = level);
    
    // Background mein battery state change ka wait karo
    _batterySubscription = _battery.onBatteryStateChanged.listen((state) async {
      final newLevel = await _battery.batteryLevel;
      if (mounted) setState(() => _batteryLevel = newLevel);
    });
  }

  // ==========================================
  // 🚀 AAPKI EXACT LOCATION LOGIC
  // ==========================================
  Future<void> _checkAndRequestLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
      setState(() => _hasPermission = true);
      _startLiveTracking();
    } else {
      setState(() {
        _hasPermission = false;
        _isLoading = false;
      });
    }
  }

  void _startLiveTracking() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _hasPermission = false;
        _isLoading = false;
      });
      return;
    }

    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation, 
      distanceFilter: 0, 
    );

    _positionStreamSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((Position? position) {
      if (position != null) {
        if (mounted) {
          setState(() {
            _currentPosition = position;
            _isLoading = false;
            _speed = "${(position.speed * 3.6).toStringAsFixed(1)} km/h";
          });
        }
        _mapController.move(LatLng(position.latitude, position.longitude), 16.0);
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _positionStreamSubscription?.cancel();
    _batterySubscription?.cancel(); // 🌟 NEW: Safe cleanup for battery
    super.dispose();
  }

  // ==========================================
  // 🌸 ULTRA PREMIUM & SPACIOUS MAP UI
  // ==========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true, 
      body: Stack(
        children: [
          // 1. FULL SCREEN MAP
          _buildRealTimeMap(),

          // 2. TOP OVERLAYS
          SafeArea(
            child: Column(
              children: [
                if (!_hasPermission) _buildPermissionDeniedBanner(),
                if (_hasPermission)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildGlassBadge(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _buildLiveDot(),
                                  const SizedBox(width: 6),
                                  Text("Live", style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: const Color(0xFF1E293B))),
                                  const SizedBox(width: 4),
                                  Text("Tracking", style: GoogleFonts.inter(color: const Color(0xFF64748B))),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildGlassBadge(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.gps_fixed_rounded, size: 16, color: Color(0xFF10B981)),
                                  const SizedBox(width: 4),
                                  Text("High Accuracy", style: GoogleFonts.inter(color: const Color(0xFF10B981), fontWeight: FontWeight.bold)),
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

          // 3. FLOATING BUTTON TO CENTER MAP
          if (_hasPermission && _currentPosition != null)
            Positioned(
              right: 16,
              bottom: 190, 
              child: Container(
                decoration: BoxDecoration(
                  boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 5))],
                ),
                child: FloatingActionButton(
                  mini: true, 
                  backgroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.my_location_rounded, color: Color(0xFFE11D48)),
                  onPressed: () {
                    _mapController.move(LatLng(_currentPosition!.latitude, _currentPosition!.longitude), 16.0);
                  },
                ),
              ),
            ),

          // 4. FLOATING COMPACT BOTTOM CARD
          _buildCompactBottomCard(),
        ],
      ),
      bottomNavigationBar: CustomBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) {
          // Aapki navigation logic
        },
      ),
    );
  }

  // --- WIDGET BUILDERS ---

  Widget _buildRealTimeMap() {
    final centerPoint = _currentPosition != null 
        ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
        : const LatLng(31.5204, 74.3587); // Default Lahore

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: centerPoint,
        initialZoom: 16.0,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.hifazatapp.app',
        ),
        if (_currentPosition != null && _hasPermission)
          MarkerLayer(
            markers: [
              Marker(
                point: centerPoint,
                width: 90, 
                height: 90,
                child: _buildLiveLocationMarker(),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildLiveLocationMarker() {
    return Stack(
      alignment: Alignment.center,
      children: [
        ...List.generate(3, (index) {
          return AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              double delay = index * 0.3;
              double progress = (_pulseController.value - delay).clamp(0.0, 1.0);
              return Opacity(
                opacity: (1.0 - progress),
                child: Container(
                  width: 25 * (1 + progress * 2.5),
                  height: 25 * (1 + progress * 2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE11D48), width: 1.5), 
                    color: const Color(0xFFFDA4AF).withOpacity(0.2), 
                  ),
                ),
              );
            },
          );
        }),
        Container(
          width: 18, height: 18,
          decoration: BoxDecoration(
            color: const Color(0xFFE11D48), 
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3), 
            boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.5), blurRadius: 8, spreadRadius: 2)],
          ),
        ),
      ],
    );
  }

  Widget _buildPermissionDeniedBanner() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFE11D48).withOpacity(0.95), 
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.3), blurRadius: 15)],
      ),
      child: Row(
        children: [
          const Icon(Icons.location_off_rounded, color: Colors.white, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Location Denied", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                Text("Enable location for live tracking.", style: GoogleFonts.inter(color: Colors.white.withOpacity(0.9), fontSize: 12)),
              ],
            ),
          ),
          TextButton(
            onPressed: () => openAppSettings(),
            style: TextButton.styleFrom(backgroundColor: Colors.white.withOpacity(0.2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: Text("Settings", style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassBadge({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.85),
            border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildLiveDot() {
    return Container(
      width: 8, height: 8,
      decoration: BoxDecoration(
        color: const Color(0xFFE11D48), 
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.6), blurRadius: 5, spreadRadius: 1)],
      ),
    );
  }

  Widget _buildCompactBottomCard() {
    String locationText = _currentPosition != null 
        ? "Lat: ${_currentPosition!.latitude.toStringAsFixed(4)}, Lng: ${_currentPosition!.longitude.toStringAsFixed(4)}"
        : "Fetching precise location...";

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: const Color(0xFF1E293B).withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 10))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.85),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: const Color(0xFFFDA4AF).withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
                        child: const Icon(Icons.my_location_rounded, color: Color(0xFFE11D48), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Current Location", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
                            Text(locationText, style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF64748B)), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: _buildStatusChip(Icons.speed_rounded, _speed)),
                      const SizedBox(width: 8),
                      // 🌟 FIX: Yahan Battery ab dynamic level aur color dikhayegi
                      Expanded(
                        child: _buildStatusChip(
                          Icons.battery_charging_full_rounded, 
                          "$_batteryLevel%", 
                          iconColor: _batteryLevel > 20 ? const Color(0xFF10B981) : const Color(0xFFE11D48)
                        )
                      ), 
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildStatusChip(
                          Icons.signal_cellular_alt_rounded, 
                          _hasPermission ? "Good" : "No GPS",
                          iconColor: _hasPermission ? const Color(0xFF10B981) : const Color(0xFFE11D48)
                        )
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 🌟 FIX: Function updated to accept optional 'iconColor'
  Widget _buildStatusChip(IconData icon, String label, {Color? iconColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: iconColor ?? const Color(0xFF8B5CF6)), 
          const SizedBox(width: 6),
          FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF334155)))),
        ],
      ),
    );
  }
}