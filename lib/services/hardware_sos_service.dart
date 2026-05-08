import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HardwareSOSService {
  final VoidCallback onSOSTriggered;
  
  // 🌟 NEW: Rapid Press Logic Variables
  int _pressCount = 0;
  Timer? _resetTimer;
  bool _isCoolingDown = false; // Spam roknay ke liye

  HardwareSOSService({required this.onSOSTriggered});

  // 🌟 START LISTENING
  void startListening() {
    HardwareKeyboard.instance.addHandler(_handleKey);
    debugPrint("🎛️ Hardware SOS Service Started (Listening for 5 Rapid Presses)");
  }

  // 🌟 STOP LISTENING (Memory leak se bachne ke liye)
  void stopListening() {
    HardwareKeyboard.instance.removeHandler(_handleKey);
    _resetTimer?.cancel();
    _pressCount = 0;
    debugPrint("🎛️ Hardware SOS Service Stopped");
  }

  // 🌟 KEY DETECTION ENGINE
  bool _handleKey(KeyEvent event) {
    // 1. Check karein ke Volume Up ya Volume Down press hua hai
    if (event.logicalKey == LogicalKeyboardKey.audioVolumeUp ||
        event.logicalKey == LogicalKeyboardKey.audioVolumeDown) {
      
      // 2. JAISE HI BUTTON DABAYA JAYE (KEY DOWN)
      if (event is KeyDownEvent) {
        if (_isCoolingDown) return false; // Agar abhi SOS gaya hai toh thori der hold karo

        _pressCount++;
        debugPrint("⏳ Volume Button Pressed: $_pressCount / 5");

        // Purana reset timer cancel karo kyunke naya press aa gaya hai
        _resetTimer?.cancel();

        // 3. AGAR 5 DAFA DUB GAYA HAI (SUCCESS)
        if (_pressCount >= 5) {
          debugPrint("🚨 5 RAPID PRESSES DETECTED: Triggering SOS!");
          
          _isCoolingDown = true; // Spam protection on
          _pressCount = 0;       // Count zero karo
          
          onSOSTriggered(); // 🌟 FIRE SOS!

          // 5 seconds ka cooldown taake ek hi dafa mein 10 SMS na chale jayen
          Future.delayed(const Duration(seconds: 5), () {
            _isCoolingDown = false;
          });
        } 
        // 4. AGAR 5 SE KAM HAI TOH TIMER START KARO (RESET)
        else {
          // User ke paas agla button dabane ke liye 2.5 seconds hain
          _resetTimer = Timer(const Duration(milliseconds: 2500), () {
            debugPrint("🛑 Time out! User stopped pressing. Resetting count to 0.");
            _pressCount = 0;
          });
        }
      } 
      
      // false isliye return kar rahe hain taake mobile ki normal volume up/down ki aawaz bhi kaam karti rahay
      return false; 
    }
    
    return false;
  }
}