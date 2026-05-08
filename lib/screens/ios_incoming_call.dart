import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';

class IOSIncomingCallScreen extends StatefulWidget {
  final String callerName;
  final bool recordAudio;

  const IOSIncomingCallScreen({
    super.key,
    required this.callerName,
    this.recordAudio = false,
  });

  @override
  State<IOSIncomingCallScreen> createState() => _IOSIncomingCallScreenState();
}

class _IOSIncomingCallScreenState extends State<IOSIncomingCallScreen> {
  bool _isCallAccepted = false;
  int _callDuration = 0;
  Timer? _timer;

  bool _isMuted = false;
  bool _isSpeakerOn = false;

  @override
  void initState() {
    super.initState();
    _playRingtoneSafe();
  }

  @override
  void dispose() {
    _stopRingtoneSafe();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _playRingtoneSafe() async {
    try {
      await FlutterRingtonePlayer().playRingtone(looping: true);
    } on MissingPluginException {
      debugPrint("Ringtone plugin ignored safely on emulator.");
    } catch (e) {
      debugPrint("Ringtone error: $e");
    }
  }

  Future<void> _stopRingtoneSafe() async {
    try {
      await FlutterRingtonePlayer().stop();
    } on MissingPluginException {
      // Ignore safely
    } catch (e) {
      debugPrint("Ringtone stop error: $e");
    }
  }

  void _acceptCall() {
    setState(() {
      _isCallAccepted = true; 
    });
    
    _stopRingtoneSafe();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() => _callDuration++);
    });

    if (widget.recordAudio) {
      debugPrint("Started recording audio secretly...");
    }
  }

  void _declineCall() {
    _stopRingtoneSafe();
    Navigator.pop(context);
  }

  String _formatDuration(int seconds) {
    int m = seconds ~/ 60;
    int s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // 🚀 FAKE CONTACTS LIST
  void _showFakeContactsList() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C1E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6, minChildSize: 0.4, maxChildSize: 0.9, expand: false,
          builder: (context, scrollController) {
            final fakeContacts = ["Ami", "Baba", "Bhai", "Police Inspector", "Boss", "Home", "Driver"];
            return Column(
              children: [
                const SizedBox(height: 12),
                Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(10))),
                const SizedBox(height: 16),
                Text('Contacts', style: GoogleFonts.inter(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const Divider(color: Colors.white24, height: 30),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: fakeContacts.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        leading: const CircleAvatar(backgroundColor: Colors.white12, child: Icon(Icons.person, color: Colors.white70)),
                        title: Text(fakeContacts[index], style: GoogleFonts.inter(color: Colors.white, fontSize: 16)),
                        onTap: () => Navigator.pop(context), 
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // 🚀 REAL IPHONE STYLE RESPONSIVE KEYPAD
  void _showKeypad() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C1E).withOpacity(0.95), // Thora sa glass effect
      isScrollControlled: true, // Zaroori hai taake half screen control kar sakein
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        final keys = [
          {'num': '1', 'alpha': ''}, {'num': '2', 'alpha': 'A B C'}, {'num': '3', 'alpha': 'D E F'},
          {'num': '4', 'alpha': 'G H I'}, {'num': '5', 'alpha': 'J K L'}, {'num': '6', 'alpha': 'M N O'},
          {'num': '7', 'alpha': 'P Q R S'}, {'num': '8', 'alpha': 'T U V'}, {'num': '9', 'alpha': 'W X Y Z'},
          {'num': '*', 'alpha': ''}, {'num': '0', 'alpha': '+'}, {'num': '#', 'alpha': ''},
        ];
        
        return SizedBox(
          // 🌟 THE FIX: Exactly 60% of the screen height (Bilkul Asli phone jaisa)
          height: MediaQuery.of(context).size.height * 0.65,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 20),
              
              // GridView se Overflow kabhi nahi hoga
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(), // Keypad scroll nahi hota
                    itemCount: keys.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 1.1, // Aspect ratio button ko gol (round) rakhegi
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 20,
                    ),
                    itemBuilder: (context, index) {
                      return _buildKeypadButton(keys[index]['num']!, keys[index]['alpha']!);
                    },
                  ),
                ),
              ),
              
              // Hide Button
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                  decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20)),
                  child: Text('Hide', style: GoogleFonts.inter(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500)),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        );
      }
    );
  }

  Widget _buildKeypadButton(String num, String alpha) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Automatically screen ke hisab se chota/bara hoga
        double size = constraints.maxWidth < constraints.maxHeight ? constraints.maxWidth : constraints.maxHeight;
        return Center(
          child: Container(
            width: size, height: size,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.15)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(num, style: GoogleFonts.inter(color: Colors.white, fontSize: size * 0.45, fontWeight: FontWeight.w400, height: 1.1)),
                if (alpha.isNotEmpty) Text(alpha, style: GoogleFonts.inter(color: Colors.white54, fontSize: size * 0.12, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        );
      }
    );
  }

  // ==========================================
  // 🌟 PIXEL-PERFECT UI (No Overflow Guaranteed)
  // ==========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E), 
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const SizedBox(height: 30),
                      
                      // Caller Info Header
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _isCallAccepted ? _formatDuration(_callDuration) : "mobile", 
                          style: GoogleFonts.inter(fontSize: 16, color: Colors.white54, fontWeight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.callerName, 
                            style: GoogleFonts.inter(fontSize: 36, fontWeight: FontWeight.w400, color: Colors.white),
                          ),
                        ),
                      ),

                      // Magic Spacer: Yeh automatically bachi hui screen ki jagah le lega
                      const Expanded(child: SizedBox(height: 20)),

                      // Active Call Grid 
                      if (_isCallAccepted) _buildActiveCallGrid(),

                      const Expanded(child: SizedBox(height: 20)),

                      // Bottom Buttons
                      Padding(
                        padding: const EdgeInsets.only(bottom: 40, left: 40, right: 40),
                        child: _isCallAccepted 
                            ? _buildHangUpButton() 
                            : Row(                 
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _buildIOSButton(icon: Icons.call_end, label: "Decline", color: const Color(0xFFFF3B30), onTap: _declineCall),
                                  _buildIOSButton(icon: Icons.call, label: "Accept", color: const Color(0xFF34C759), onTap: _acceptCall),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // --- iPhone UI Widgets ---

  Widget _buildIOSButton({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(width: 75, height: 75, decoration: BoxDecoration(shape: BoxShape.circle, color: color), child: Icon(icon, color: Colors.white, size: 36)),
        ),
        const SizedBox(height: 12),
        FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: GoogleFonts.inter(color: Colors.white, fontSize: 16))),
      ],
    );
  }

  Widget _buildHangUpButton() {
    return GestureDetector(
      onTap: _declineCall, 
      child: Container(width: 75, height: 75, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFF3B30)), child: const Icon(Icons.call_end, color: Colors.white, size: 36)),
    );
  }

  Widget _buildActiveCallGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildGridIcon(icon: Icons.mic_off_outlined, label: "mute", isActive: _isMuted, onTap: () => setState(() => _isMuted = !_isMuted)),
              _buildGridIcon(icon: Icons.dialpad, label: "keypad", onTap: _showKeypad), // 👈 KEYPAD TRIGGER
              _buildGridIcon(icon: Icons.volume_up_outlined, label: "audio", isActive: _isSpeakerOn, onTap: () => setState(() => _isSpeakerOn = !_isSpeakerOn)),
            ],
          ),
          const SizedBox(height: 30), 
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildGridIcon(icon: Icons.add, label: "add call", onTap: _showFakeContactsList), // 👈 CONTACTS TRIGGER
              _buildGridIcon(icon: Icons.videocam_outlined, label: "FaceTime", isDisabled: true),
              _buildGridIcon(icon: Icons.account_circle_outlined, label: "contacts", onTap: _showFakeContactsList), // 👈 CONTACTS TRIGGER
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGridIcon({required IconData icon, required String label, bool isDisabled = false, bool isActive = false, VoidCallback? onTap}) {
    Color bgColor = isActive ? Colors.white : (isDisabled ? Colors.transparent : Colors.white.withOpacity(0.15));
    Color iconColor = isActive ? Colors.black : (isDisabled ? Colors.white38 : Colors.white);
    Color textColor = isDisabled ? Colors.white38 : Colors.white;

    return GestureDetector(
      onTap: isDisabled ? null : onTap,
      child: Column(
        children: [
          Container(width: 70, height: 70, decoration: BoxDecoration(shape: BoxShape.circle, color: bgColor), child: Icon(icon, color: iconColor, size: 34)),
          const SizedBox(height: 8),
          FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: GoogleFonts.inter(color: textColor, fontSize: 14))),
        ],
      ),
    );
  }
}