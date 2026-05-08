import 'package:flutter/material.dart';
import 'dart:async';

class ActiveCallScreen extends StatefulWidget {
  final String callerName;
  
  // Aap pichli screen se naam bhej sakte hain, default 'Unknown' hai
  ActiveCallScreen({this.callerName = "Home"}); 

  @override
  _ActiveCallScreenState createState() => _ActiveCallScreenState();
}

class _ActiveCallScreenState extends State<ActiveCallScreen> {
  Timer? _timer;
  int _seconds = 0;

  // Toggle States (On/Off)
  bool isMuted = false;
  bool isSpeakerOn = false;

  @override
  void initState() {
    super.initState();
    _startCallTimer();
  }

  // Call duration ka timer
  void _startCallTimer() {
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        _seconds++;
      });
    });
  }

  // Time ko MM:SS format mein dikhane ke liye
  String get _formattedTime {
    int minutes = _seconds ~/ 60;
    int remainingSeconds = _seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ---------------- FAKE MENUS ---------------- //

  // Fake Keypad Bottom Sheet
  void _showKeypad() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          height: 400,
          padding: EdgeInsets.all(20),
          child: GridView.count(
            crossAxisCount: 3,
            childAspectRatio: 1.5,
            children: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '*', '0', '#']
                .map((key) => Center(
                      child: Text(key, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.black87)),
                    ))
                .toList(),
          ),
        );
      },
    );
  }

  // Fake Contacts List
  void _showContacts() {
    List<String> fakeContacts = ["Ami", "Abu", "Bhai", "Police", "Ambulance", "Home"];
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      builder: (context) {
        return ListView.builder(
          itemCount: fakeContacts.length,
          itemBuilder: (context, index) {
            return ListTile(
              leading: CircleAvatar(backgroundColor: Colors.blueGrey, child: Icon(Icons.person, color: Colors.white)),
              title: Text(fakeContacts[index], style: TextStyle(fontSize: 18)),
              onTap: () {
                Navigator.pop(context); // Contact select karne par list band ho jaye
              },
            );
          },
        );
      },
    );
  }

  // ---------------- UI BUILDER ---------------- //

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF1C1C1E), // Original iPhone/Android dark call background
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(height: 50),
            // Caller Name
            Text(
              widget.callerName,
              style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w400),
            ),
            SizedBox(height: 10),
            // Call Timer
            Text(
              _formattedTime,
              style: TextStyle(color: Colors.white70, fontSize: 18),
            ),
            
            Spacer(),

            // Call Options Grid
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildCallButton(
                        icon: Icons.mic_off, 
                        label: "mute", 
                        isActive: isMuted, 
                        onTap: () => setState(() => isMuted = !isMuted)
                      ),
                      _buildCallButton(
                        icon: Icons.dialpad, 
                        label: "keypad", 
                        isActive: false, 
                        onTap: _showKeypad
                      ),
                      _buildCallButton(
                        icon: Icons.volume_up, 
                        label: "speaker", 
                        isActive: isSpeakerOn, 
                        onTap: () => setState(() => isSpeakerOn = !isSpeakerOn)
                      ),
                    ],
                  ),
                  SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildCallButton(
                        icon: Icons.add, 
                        label: "add call", 
                        isActive: false, 
                        onTap: _showContacts
                      ),
                      _buildCallButton(
                        icon: Icons.videocam, 
                        label: "FaceTime", 
                        isActive: false, 
                        onTap: () {}, // Fake, disabled logic
                        isDisabled: true
                      ),
                      _buildCallButton(
                        icon: Icons.account_circle, 
                        label: "contacts", 
                        isActive: false, 
                        onTap: _showContacts
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Spacer(),

            // End Call Button (Red)
            FloatingActionButton(
              onPressed: () {
                _timer?.cancel();
                Navigator.pop(context); // Call end aur wapas pichli screen par
              },
              backgroundColor: Colors.redAccent,
              child: Icon(Icons.call_end, size: 32, color: Colors.white),
              elevation: 0,
            ),
            SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  // Custom Button Builder for Call Options
  Widget _buildCallButton({
    required IconData icon, 
    required String label, 
    required bool isActive, 
    required VoidCallback onTap,
    bool isDisabled = false,
  }) {
    return GestureDetector(
      onTap: isDisabled ? null : onTap,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isActive ? Colors.white : (isDisabled ? Colors.white10 : Color(0xFF2C2C2E)),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 30,
              color: isActive ? Colors.black : (isDisabled ? Colors.white30 : Colors.white),
            ),
          ),
          SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: isDisabled ? Colors.white30 : Colors.white70, 
              fontSize: 14
            ),
          )
        ],
      ),
    );
  }
}