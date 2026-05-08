import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; 

import '../providers/settings_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class EvidenceLogScreen extends ConsumerStatefulWidget {
  const EvidenceLogScreen({super.key});

  @override
  ConsumerState<EvidenceLogScreen> createState() => _EvidenceLogScreenState();
}

class _EvidenceLogScreenState extends ConsumerState<EvidenceLogScreen> {
  int _selectedFilterIndex = 0;
  final List<String> _filters = ['All', 'Recordings', 'Threats', 'Emergencies'];

  final AudioPlayer _audioPlayer = AudioPlayer();
  
  bool _isLoading = true; 
  String? _currentlyPlayingId; 

  // 🌟 NEW: Track Duration and Position for Seekbar
  Duration _audioDuration = Duration.zero;
  Duration _audioPosition = Duration.zero;

  List<Map<String, dynamic>> _logs = []; 

  @override
  void initState() {
    super.initState();
    _fetchCloudLogs(); 

    // 🌟 AUDIO PLAYER LISTENERS
    _audioPlayer.onDurationChanged.listen((Duration d) {
      if (mounted) setState(() => _audioDuration = d);
    });
    
    _audioPlayer.onPositionChanged.listen((Duration  p) {
      if (mounted) setState(() => _audioPosition = p);
    });

    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _currentlyPlayingId = null;
          _audioPosition = Duration.zero;
        });
      }
    });
  }

  // ==========================================
  // 🌟 FETCH FROM DATABASE
  // ==========================================
  Future<void> _fetchCloudLogs() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      if (mounted) setState(() => _isLoading = false);
      return; 
    }

    try {
      final data = await Supabase.instance.client
          .from('evidence_logs')
          .select()
          .eq('user_id', userId)
          // 🌟 THE FIX: Soft Delete wali files fetch na karo
          .neq('is_deleted', true) 
          .order('created_at', ascending: false);

      final mappedLogs = data.map((row) {
        String title = row['title'] ?? 'Analysis Recording';
        String type = 'audio';
        String threat = 'Medium';

        String lowerTitle = title.toLowerCase();
        if (lowerTitle.contains('sos') || lowerTitle.contains('emergency')) {
          type = 'sos';
          threat = 'Critical';
        } else if (lowerTitle.contains('threat')) {
          type = 'threat';
          threat = 'High';
        }

        String? createdAt = row['created_at'];
        DateTime date = createdAt != null ? DateTime.parse(createdAt).toLocal() : DateTime.now();
        final timeStr = '${date.day}/${date.month}/${date.year}, ${date.hour}:${date.minute.toString().padLeft(2, '0')}';

        return {
          'id': row['id'].toString(),
          'type': type,
          'title': title,
          'time': timeStr,
          'duration': 'Secured', 
          'location': 'Location Logged Securely',
          'threatLevel': threat,
          'path': row['file_url'], 
        };
      }).toList();

      if (mounted) {
        setState(() {
          _logs = mappedLogs;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Fetch error: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  // ==========================================
  // 🌟 AUDIO PLAYER ENGINE
  // ==========================================
  Future<void> _togglePlay(String id, String? path) async {
    if (_currentlyPlayingId == id) {
      await _audioPlayer.pause();
      setState(() => _currentlyPlayingId = null);
      return;
    }
    
    if (path != null && path.isNotEmpty) {
      String playableUrl = path.split(',').first.trim();
      try {
        // Reset positions before playing new file
        setState(() {
          _audioPosition = Duration.zero;
          _audioDuration = Duration.zero;
        });

        if (playableUrl.startsWith('http')) {
          await _audioPlayer.play(UrlSource(playableUrl));
        } else {
          await _audioPlayer.play(DeviceFileSource(playableUrl));
        }
        setState(() => _currentlyPlayingId = id);
      } catch (e) {
        debugPrint("Playback Error: $e");
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not play this audio.')));
      }
    } else {
      await _audioPlayer.stop();
    }
  }

  // Helper function to format duration (00:00)
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "$twoDigitMinutes:$twoDigitSeconds";
  }

  List<Map<String, dynamic>> get _filteredLogs {
    if (_selectedFilterIndex == 0) return _logs;
    if (_selectedFilterIndex == 1) return _logs.where((log) => log['type'] == 'audio').toList();
    if (_selectedFilterIndex == 2) return _logs.where((log) => log['type'] == 'threat').toList();
    if (_selectedFilterIndex == 3) return _logs.where((log) => log['type'] == 'sos').toList();
    return _logs;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF8F8), 
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Evidence Log', style: GoogleFonts.playfairDisplay(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
        centerTitle: true,
      ),
      
      body: Stack(
        children: [
          Positioned(top: -50, left: -50, child: _buildGlow(const Color(0xFFFDA4AF), 300)),
          Positioned(bottom: -100, right: -50, child: _buildGlow(const Color(0xFFD8B4FE), 250)),

          SafeArea(
            child: _isLoading 
            ? const Center(child: CircularProgressIndicator(color: Color(0xFFE11D48))) 
            : RefreshIndicator(
                onRefresh: _fetchCloudLogs,
                color: const Color(0xFFE11D48),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSecurityBanner(),
                      _buildFilters(),
                      
                      if (_filteredLogs.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 50),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.folder_off_rounded, size: 60, color: Color(0xFFCBD5E1)),
                              const SizedBox(height: 16),
                              Text('No evidence logged yet', style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 16)),
                            ],
                          ),
                        )
                      else
                        ..._filteredLogs.map((log) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _buildLogCard(log),
                        )),
                        
                      const SizedBox(height: 100), 
                    ],
                  ),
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
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.15)),
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80), child: const SizedBox()),
    );
  }

  Widget _buildSecurityBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withOpacity(0.08), 
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.2), shape: BoxShape.circle),
            child: const Icon(Icons.enhanced_encryption_rounded, color: Color(0xFF10B981), size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('End-to-End Encrypted', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF059669))),
                const SizedBox(height: 2),
                Text('Only you and authorities can access this data.', style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF059669).withOpacity(0.8))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8).copyWith(bottom: 16), 
      child: Row(
        children: List.generate(_filters.length, (index) {
          final isSelected = _selectedFilterIndex == index;
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => setState(() => _selectedFilterIndex = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFE11D48) : Colors.white.withOpacity(0.7), 
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: isSelected ? const Color(0xFFE11D48) : Colors.white, width: 2),
                  boxShadow: isSelected ? [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))] : [],
                ),
                child: Text(
                  _filters[index],
                  style: GoogleFonts.inter(color: isSelected ? Colors.white : const Color(0xFF64748B), fontWeight: isSelected ? FontWeight.bold : FontWeight.w600, fontSize: 14),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildLogCard(Map<String, dynamic> log) {
    IconData icon = Icons.mic_rounded;
    Color color = const Color(0xFF8B5CF6); 
    if (log['type'] == 'threat') { icon = Icons.warning_rounded; color = const Color(0xFFF59E0B); }
    else if (log['type'] == 'sos') { icon = Icons.local_police_rounded; color = const Color(0xFFE11D48); }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50, height: 50,
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(log['title'], style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16, color: const Color(0xFF1E293B))),
                    const SizedBox(height: 4),
                    Text(log['time'], style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF94A3B8)),
                onPressed: () => _showOptionsBottomSheet(context, log['id']), 
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                const Icon(Icons.location_on_rounded, size: 16, color: Color(0xFF94A3B8)),
                const SizedBox(width: 6),
                Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(log['location'], style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF334155))))),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: log['threatLevel'] == 'Critical' ? const Color(0xFFE11D48).withOpacity(0.1) : const Color(0xFFF59E0B).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    log['threatLevel'],
                    style: GoogleFonts.inter(
                      fontSize: 11, fontWeight: FontWeight.bold,
                      color: log['threatLevel'] == 'Critical' ? const Color(0xFFE11D48) : const Color(0xFFD97706),
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (log['path'] != null) ...[ 
            const SizedBox(height: 16),
            _buildInteractiveAudioPlayer(log), // 🌟 NEW SEEKBAR PLAYER
          ],
        ],
      ),
    );
  }

  // 🌟 NEW: INTERACTIVE SEEKBAR PLAYER
  Widget _buildInteractiveAudioPlayer(Map<String, dynamic> log) {
    bool isPlaying = _currentlyPlayingId == log['id'];
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFFDA4AF).withOpacity(0.5)),
        borderRadius: BorderRadius.circular(20),
        color: const Color(0xFFFDA4AF).withOpacity(0.05),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => _togglePlay(log['id'], log['path']),
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: isPlaying ? const Color(0xFF1E293B) : const Color(0xFFE11D48), 
                    shape: BoxShape.circle,
                    boxShadow: isPlaying ? [] : [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
                  ),
                  child: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 24),
                ),
              ),
              const SizedBox(width: 12),
              
              // 🌟 INTERACTIVE SLIDER
              Expanded(
                child: isPlaying ? SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                    activeTrackColor: const Color(0xFFE11D48),
                    inactiveTrackColor: const Color(0xFFFDA4AF).withOpacity(0.5),
                    thumbColor: const Color(0xFFE11D48),
                  ),
                  child: Slider(
                    min: 0.0,
                    max: _audioDuration.inSeconds.toDouble() > 0 ? _audioDuration.inSeconds.toDouble() : 1.0,
                    value: _audioPosition.inSeconds.toDouble().clamp(0.0, _audioDuration.inSeconds.toDouble() > 0 ? _audioDuration.inSeconds.toDouble() : 1.0),
                    onChanged: (value) async {
                      final position = Duration(seconds: value.toInt());
                      await _audioPlayer.seek(position);
                    },
                  ),
                ) : Container(
                  height: 4,
                  decoration: BoxDecoration(color: const Color(0xFFFDA4AF).withOpacity(0.5), borderRadius: BorderRadius.circular(2)),
                ),
              ),
            ],
          ),
          
          // 🌟 TIME TEXTS
          if (isPlaying)
            Padding(
              padding: const EdgeInsets.only(top: 8.0, left: 56),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_formatDuration(_audioPosition), style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF64748B), fontWeight: FontWeight.w600)),
                  Text(_formatDuration(_audioDuration), style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF64748B), fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showOptionsBottomSheet(BuildContext context, String logId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 5, decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 24),
              _buildBottomSheetTile(Icons.share_rounded, 'Share with Authorities', const Color(0xFF8B5CF6), () => Navigator.pop(context)),
              const Divider(color: Color(0xFFF1F5F9), height: 1),
              _buildBottomSheetTile(Icons.download_rounded, 'Download Evidence', const Color(0xFF10B981), () => Navigator.pop(context)),
              const Divider(color: Color(0xFFF1F5F9), height: 1),
              
              // 🌟 THE FIX: SOFT DELETE IMPLEMENTATION
              _buildBottomSheetTile(Icons.delete_outline_rounded, 'Delete Log', const Color(0xFFE11D48), () async {
                // Asli delete nahi kar rahay, sirf "is_deleted" flag ko true kar rahay hain
                await Supabase.instance.client
                    .from('evidence_logs')
                    .update({'is_deleted': true}) 
                    .eq('id', logId);
                
                if (mounted) Navigator.pop(context);
                _fetchCloudLogs(); 
              }, isDestructive: true),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomSheetTile(IconData icon, String title, Color color, VoidCallback onTap, {bool isDestructive = false}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(title, style: GoogleFonts.poppins(fontSize: 15, fontWeight: isDestructive ? FontWeight.bold : FontWeight.w600, color: isDestructive ? color : const Color(0xFF1E293B))),
      onTap: onTap,
    );
  }
}