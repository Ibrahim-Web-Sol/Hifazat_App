import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_map/flutter_map.dart'; // 🌟 THE FREE OPEN SOURCE MAP
import 'package:latlong2/latlong.dart'; // 🌟 REQUIRED FOR COORDINATES
import 'package:supabase_flutter/supabase_flutter.dart';

class LiveReceiverMapScreen extends StatefulWidget {
  final String targetUserId;
  const LiveReceiverMapScreen({super.key, required this.targetUserId});

  @override
  State<LiveReceiverMapScreen> createState() => _LiveReceiverMapScreenState();
}

class _LiveReceiverMapScreenState extends State<LiveReceiverMapScreen> {
  final MapController _mapController = MapController();
  LatLng? _currentLocation;
  DateTime? _lastUpdated;
  StreamSubscription? _locationStream;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _startLiveTracking();
  }

  // ==========================================
  // 🌟 THE REAL-TIME SUPABASE ENGINE
  // ==========================================
  void _startLiveTracking() {
    _locationStream = Supabase.instance.client
        .from('live_locations')
        .stream(primaryKey: ['id']) 
        .eq('user_id', widget.targetUserId)
        .listen((List<Map<String, dynamic>> data) {
      
      if (data.isNotEmpty && mounted) {
        final locationData = data.first;
        final lat = locationData['latitude'] as double;
        final lng = locationData['longitude'] as double;
        final updatedAt = DateTime.parse(locationData['updated_at']);

        setState(() {
          _currentLocation = LatLng(lat, lng);
          _lastUpdated = updatedAt;
          _isLoading = false;
        });

        // 🌟 Smoothly move OpenStreetMap Camera
        _mapController.move(_currentLocation!, 16.5);
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    }, onError: (error) {
      debugPrint("Live Tracking Error: $error");
      if (mounted) setState(() => _isLoading = false);
    });
  }

  @override
  void dispose() {
    _locationStream?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  String _getTimeAgo() {
    if (_lastUpdated == null) return "Connecting...";
    final diff = DateTime.now().difference(_lastUpdated!);
    if (diff.inSeconds < 60) return "Just now";
    if (diff.inMinutes < 60) return "${diff.inMinutes} mins ago";
    return "${diff.inHours} hours ago";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF8F8),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0, top: 8.0),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E293B), size: 20),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          // 🗺️ FREE OPEN-SOURCE MAP (OpenStreetMap)
          if (_currentLocation != null)
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentLocation!,
                initialZoom: 16.5,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate, // Rotation band kar di for stability
                ),
              ),
              children: [
                TileLayer(
                  // 🌟 THIS IS THE FREE OSM SERVER
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.hifazatapp', // Apna actual package name dal lein
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentLocation!,
                      width: 60,
                      height: 60,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.location_on_rounded, color: Color(0xFFE11D48), size: 45),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            )
          else if (!_isLoading)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.location_off_rounded, size: 60, color: Color(0xFFCBD5E1)),
                  const SizedBox(height: 16),
                  Text("No live location data found yet.", style: GoogleFonts.inter(color: const Color(0xFF64748B), fontWeight: FontWeight.w500)),
                ],
              ),
            ),

          // 🌟 LOADING GLOW
          if (_isLoading)
            Center(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20)]),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Color(0xFFE11D48)),
                    SizedBox(height: 16),
                    Text("Connecting to Satellite...", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                  ],
                ),
              ),
            ),

          // 🌟 PREMIUM BOTTOM STATUS SHEET
          if (_currentLocation != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                margin: const EdgeInsets.all(24),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.15), blurRadius: 24, offset: const Offset(0, 10))],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: const Color(0xFFE11D48).withOpacity(0.1), shape: BoxShape.circle),
                          child: const Icon(Icons.my_location_rounded, color: Color(0xFFE11D48)),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('LIVE TRACKING ACTIVE', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF1E293B), letterSpacing: 0.5)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.sync_rounded, size: 12, color: Color(0xFF10B981)),
                                  const SizedBox(width: 4),
                                  Text("Updated ${_getTimeAgo()}", style: GoogleFonts.inter(color: const Color(0xFF10B981), fontSize: 12, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}