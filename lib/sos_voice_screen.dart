import 'package:flutter/material.dart';
import 'dart:async'; // Timer ke liye

class SosVoiceScreen extends StatefulWidget {
  @override
  _SosVoiceScreenState createState() => _SosVoiceScreenState();
}

class _SosVoiceScreenState extends State<SosVoiceScreen> {
  Timer? _sosTimer;
  int _countdown = 10;
  bool _isSosActive = false;
  String _recognizedText = "Listening...";

  // Ye function Vosk ke result aane par call hoga
  // Aapko Vosk ka text is function mein bhejna hoga
  void processSpokenText(String text) {
    setState(() {
      _recognizedText = text;
    });

    // Har lafz ko chota kar lein taake match karne mein asani ho
    String spoken = text.toLowerCase();

    // 1. SOS TRIGGER CONDITIONS (Jaise hi inme se koi lafz sune)
    if (spoken.contains("help") || 
        spoken.contains("emergency") || 
        spoken.contains("jaldi")) {
      
      // Agar pehle se timer nahi chal raha, toh chalu karo
      if (!_isSosActive) {
        _startSosCountdown();
      }
    }

    // 2. CANCEL CONDITIONS (Agar ghalti se trigger ho gaya ho)
    if (spoken.contains("theek") || 
        spoken.contains("cancel") || 
        spoken.contains("fine")) {
      
      // Agar timer chal raha hai, toh usey foran rok do
      if (_isSosActive) {
        _cancelSos();
      }
    }
  }

  // Timer Start Karne ka function
  void _startSosCountdown() {
    setState(() {
      _isSosActive = true;
      _countdown = 10;
    });

    print("🚨 SOS TRIGGERED! 10 second timer started...");

    _sosTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        if (_countdown > 0) {
          _countdown--;
        } else {
          // 10 Second Poore ho gaye!
          _sosTimer?.cancel();
          _executeRealSOS(); 
        }
      });
    });
  }

  // Timer Cancel Karne ka function
  void _cancelSos() {
    _sosTimer?.cancel();
    setState(() {
      _isSosActive = false;
      _countdown = 10;
    });
    print("✅ SOS Cancelled by user.");
    
    // Aap yahan koi choti si 'Beep' sound play kar sakte hain confirmation ke liye
  }

  // Asal SOS bhejne ka function
  void _executeRealSOS() {
    setState(() {
      _isSosActive = false;
    });
    print("🚀 REAL SOS SENT! Sending Location and Messages...");
    // Yahan aap apna location bhejne ya message karne ka asal code likhenge
  }

  @override
  void dispose() {
    _sosTimer?.cancel(); // Screen band hone par timer zaroor kill karein
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Voice SOS Active")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Vosk Hears: $_recognizedText",
              style: TextStyle(fontSize: 18, fontStyle: FontStyle.italic),
            ),
            SizedBox(height: 50),
            if (_isSosActive)
              Column(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.red, size: 80),
                  Text(
                    "Sending SOS in $_countdown seconds!",
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.red),
                  ),
                  Text("Say 'Cancel' or 'Mai theek hu' to stop.")
                ],
              )
            else
              Column(
                children: [
                  Icon(Icons.mic, color: Colors.green, size: 80),
                  Text("Listening for 'Help' or 'Emergency'...", style: TextStyle(fontSize: 18)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}