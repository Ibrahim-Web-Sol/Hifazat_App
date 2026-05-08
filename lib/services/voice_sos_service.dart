import 'dart:async';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class VoiceSOSService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isAvailable = false;
  bool _isFeatureActive = false; // Check karega ke switch ON hai ya OFF

  // Ye wo function hai jo trigger hone par SOS chalayega
  final VoidCallback onSOSTriggered;

  VoiceSOSService({required this.onSOSTriggered});

  // 1. Service ko Initialize karein
  Future<void> initialize() async {
    _isAvailable = await _speech.initialize(
      onStatus: (status) {
        debugPrint('STT Status: $status');
        // JADOO (TRICK): Jaise hi sunna band kare (done), usay dobara chala do!
        if ((status == 'done' || status == 'notListening') && _isFeatureActive) {
          _startListening();
        }
      },
      onError: (error) {
        debugPrint('STT Error: $error');
        // Agar error aaye tab bhi thori der baad dobara koshish kare
        if (_isFeatureActive) {
          Future.delayed(const Duration(seconds: 1), () => _startListening());
        }
      },
    );
  }

  // 2. Switch se On/Off karne ka function
  void toggleVoiceSOS(bool isActive) {
    _isFeatureActive = isActive;
    if (_isFeatureActive) {
      _startListening();
    } else {
      _speech.stop();
    }
  }

  // 3. Asli Listening Logic
  void _startListening() {
    if (!_isAvailable || _speech.isListening) return;

    _speech.listen(
      onResult: (result) {
        // Jo bhi bola gaya usay lower case mein convert kar lein
        String words = result.recognizedWords.toLowerCase();
        debugPrint("Sun raha hoon: $words");

        // 🚨 KWYWORDS MATCHING 🚨
        if (words.contains('help') || words.contains('bachao') || words.contains('bachaoo')) {
          debugPrint("🚨 VOICE SOS TRIGGERED! 🚨");
          
          _speech.stop(); // Temporarily stop taake 10 dafa SOS na bhej de
          _isFeatureActive = false; // Safe hone ke baad user khud dobara on karega
          
          onSOSTriggered(); // App ki main screen ko batao ke SOS chal gaya!
        }
      },
      // English model Roman Urdu (bachao) ko bhi thora bohut samajh leta hai
      localeId: 'en_US', 
      listenFor: const Duration(seconds: 30), 
      pauseFor: const Duration(seconds: 5),
      partialResults: true,
    );
  }
  
  void dispose() {
    _isFeatureActive = false;
    _speech.cancel();
  }
}