import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import 'ios_incoming_call.dart'; 

class FakeCallSetupScreen extends StatefulWidget {
  const FakeCallSetupScreen({super.key});

  @override
  State<FakeCallSetupScreen> createState() => _FakeCallSetupScreenState();
}

class _FakeCallSetupScreenState extends State<FakeCallSetupScreen> {
  int _selectedPresetIndex = 0; 
  String _selectedTiming = 'Now'; 
  bool _recordAudio = true;
  
  final TextEditingController _customCallerController = TextEditingController();
  final TextEditingController _minController = TextEditingController(text: '00');
  final TextEditingController _secController = TextEditingController(text: '30');

  @override
  void dispose() {
    _customCallerController.dispose();
    _minController.dispose();
    _secController.dispose();
    super.dispose();
  }

  // 🚀 BULLETPROOF LOGIC: CALL START FUNCTION
  void _triggerFakeCall() {
    // 1. Caller ka naam set karein
    String finalCallerName = "Unknown";
    if (_customCallerController.text.isNotEmpty) {
      finalCallerName = _customCallerController.text;
    } else if (_selectedPresetIndex == 0) {
      finalCallerName = "Ami";
    } else if (_selectedPresetIndex == 1) {
      finalCallerName = "Police Inspector";
    }

    // 2. Time calculate karein
    int delaySeconds = 0;
    if (_selectedTiming == '1min') delaySeconds = 60;
    else if (_selectedTiming == '5min') delaySeconds = 300;
    else if (_selectedTiming == 'Custom') {
      int m = int.tryParse(_minController.text) ?? 0;
      int s = int.tryParse(_secController.text) ?? 0;
      delaySeconds = (m * 60) + s;
    }

    // 🌟 THE FIX: Navigator ko memory mein save karein
    final navigator = Navigator.of(context);

    // 3. User ko notification dikhayen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text('Fake call in $delaySeconds seconds...', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
          ],
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );

    // 4. Setup screen foran band kar dein (Home par le jayen)
    navigator.pop();

    // 5. Timer chala kar iPhone Screen khol dein (Ab ye background me chalega)
    Future.delayed(Duration(seconds: delaySeconds), () {
      navigator.push(
        MaterialPageRoute(
          builder: (context) => IOSIncomingCallScreen(
            callerName: finalCallerName,
            recordAudio: _recordAudio,
          ),
        ),
      );
    });
  }

  // ==========================================
  // 🌸 PREMIUM UI DESIGN (PIXEL-PERFECT)
  // ==========================================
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
      ),
      body: Stack(
        children: [
          Positioned(top: -100, left: -50, child: _buildGlow(const Color(0xFFFDA4AF), 300)),
          Positioned(top: 300, right: -100, child: _buildGlow(const Color(0xFFD8B4FE), 250)),
          
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10), // Padding thori adjust ki for smaller phones
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  
                  _buildSectionTitle('Quick Presets', Icons.bolt_rounded),
                  const SizedBox(height: 12),
                  _buildQuickPresets(),
                  const SizedBox(height: 20),
                  
                  _buildCustomCallerInput(),
                  const SizedBox(height: 28),
                  
                  _buildSectionTitle('Call Timing', Icons.timer_outlined),
                  const SizedBox(height: 12),
                  _buildCallTimingGrid(),
                  
                  if (_selectedTiming == 'Custom') ...[
                    const SizedBox(height: 16),
                    _buildCustomTimeInputs(),
                  ],
                  
                  const SizedBox(height: 28),
                  _buildRecordToggleCard(),
                  
                  const SizedBox(height: 40), 
                  _buildPremiumStartButton(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET BUILDERS ---
  Widget _buildGlow(Color color, double size) {
    return Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.15)), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80), child: const SizedBox()));
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(children: [Icon(icon, size: 20, color: const Color(0xFFFDA4AF)), const SizedBox(width: 8), Text(title, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF334155)))]);
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start, 
      children: [
        FittedBox(fit: BoxFit.scaleDown, child: Text('Fake Caller', style: GoogleFonts.playfairDisplay(fontSize: 34, fontWeight: FontWeight.w800, color: const Color(0xFF1E293B)))), 
        Text('جعلی کالر آئی ڈی', style: GoogleFonts.notoNastaliqUrdu(fontSize: 16, color: const Color(0xFF94A3B8), height: 1.5))
      ]
    );
  }

  Widget _buildQuickPresets() {
    return Column(children: [_buildPresetCard(index: 0, title: 'Ami (Mother)', urduTitle: 'امی', icon: Icons.face_3_rounded), const SizedBox(height: 12), _buildPresetCard(index: 1, title: 'Police Inspector', urduTitle: 'پولیس انسپکٹر', icon: Icons.local_police_rounded)]);
  }

  Widget _buildPresetCard({required int index, required String title, required String urduTitle, required IconData icon}) {
    bool isSelected = _selectedPresetIndex == index;
    return GestureDetector(
      onTap: () => setState(() { _selectedPresetIndex = index; _customCallerController.clear(); }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250), 
        padding: const EdgeInsets.all(14), 
        decoration: BoxDecoration(color: isSelected ? const Color(0xFFFDA4AF).withOpacity(0.1) : Colors.white.withOpacity(0.7), borderRadius: BorderRadius.circular(20), border: Border.all(color: isSelected ? const Color(0xFFE11D48) : Colors.white, width: 2), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))]), 
        child: Row(
          children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: isSelected ? const Color(0xFFE11D48).withOpacity(0.1) : const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: isSelected ? const Color(0xFFE11D48) : const Color(0xFF94A3B8))), 
            const SizedBox(width: 12), 
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, 
                children: [
                  FittedBox(fit: BoxFit.scaleDown, child: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15, color: isSelected ? const Color(0xFFE11D48) : const Color(0xFF1E293B)))), 
                  Text(urduTitle, style: GoogleFonts.notoNastaliqUrdu(fontSize: 12, color: isSelected ? const Color(0xFFE11D48).withOpacity(0.8) : const Color(0xFF94A3B8)))
                ]
              )
            ), 
            if (isSelected) const Icon(Icons.check_circle_rounded, color: Color(0xFFE11D48))
          ]
        )
      ),
    );
  }

  Widget _buildCustomCallerInput() {
    return Container(
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white, width: 2), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))]), 
      child: TextField(
        controller: _customCallerController, 
        onChanged: (val) { if(val.isNotEmpty && _selectedPresetIndex != -1) setState(() => _selectedPresetIndex = -1); }, 
        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B)), 
        decoration: InputDecoration(labelText: 'Or Custom Caller Name', labelStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontWeight: FontWeight.w500), hintText: 'e.g. Boss, Brother', prefixIcon: const Icon(Icons.edit_outlined, color: Color(0xFFFDA4AF)), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14))
      )
    );
  }

  Widget _buildCallTimingGrid() {
    final timings = ['Now', '1min', '5min', 'Custom'];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for(String time in timings)
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedTiming = time), 
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200), 
                margin: const EdgeInsets.symmetric(horizontal: 4), 
                padding: const EdgeInsets.symmetric(vertical: 12), 
                decoration: BoxDecoration(color: _selectedTiming == time ? const Color(0xFFE11D48) : Colors.white.withOpacity(0.8), borderRadius: BorderRadius.circular(16), border: Border.all(color: _selectedTiming == time ? const Color(0xFFE11D48) : Colors.white, width: 2), boxShadow: _selectedTiming == time ? [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))] : []), 
                alignment: Alignment.center, 
                child: FittedBox(
                  fit: BoxFit.scaleDown, 
                  child: Text(time, style: GoogleFonts.poppins(fontWeight: _selectedTiming == time ? FontWeight.bold : FontWeight.w500, color: _selectedTiming == time ? Colors.white : const Color(0xFF64748B), fontSize: 13))
                )
              )
            )
          )
      ],
    );
  }

  Widget _buildCustomTimeInputs() {
    return Container(
      padding: const EdgeInsets.all(16), 
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.6), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white, width: 2)), 
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center, 
        children: [
          Expanded(child: _buildTimeInputField('Minutes', _minController)), 
          const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text(':', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8)))), 
          Expanded(child: _buildTimeInputField('Seconds', _secController))
        ]
      )
    );
  }

  Widget _buildTimeInputField(String label, TextEditingController controller) {
    return Column(
      children: [
        Container(
          height: 50, // Fixed height to prevent overflow
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE2E8F0))), 
          child: TextField(
            controller: controller, 
            keyboardType: TextInputType.number, 
            textAlign: TextAlign.center, 
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)], 
            style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B)), 
            decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.zero)
          )
        ), 
        const SizedBox(height: 6), 
        FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF64748B), fontWeight: FontWeight.w500)))
      ]
    );
  }

  Widget _buildRecordToggleCard() {
    return Container(
      padding: const EdgeInsets.all(16), 
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white, width: 2), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))]), 
      child: Row(
        children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.mic_rounded, color: Color(0xFF94A3B8))), 
          const SizedBox(width: 12), 
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, 
              children: [
                FittedBox(fit: BoxFit.scaleDown, child: Text('Record Audio', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15, color: const Color(0xFF1E293B)))), 
                FittedBox(fit: BoxFit.scaleDown, child: Text('Saves securely to evidence log', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF64748B))))
              ]
            )
          ), 
          Switch.adaptive(value: _recordAudio, onChanged: (val) => setState(() => _recordAudio = val), activeColor: Colors.white, activeTrackColor: const Color(0xFFE11D48))
        ]
      )
    );
  }

  Widget _buildPremiumStartButton() {
    return Container(
      height: 60, 
      decoration: BoxDecoration(boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))]),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE11D48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)), elevation: 0),
        onPressed: _triggerFakeCall, 
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center, 
          children: [
            const Icon(Icons.call_rounded, color: Colors.white, size: 22), 
            const SizedBox(width: 10), 
            FittedBox(fit: BoxFit.scaleDown, child: Text('START FAKE CALL', style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 1.0)))
          ]
        ),
      ),
    );
  }
}