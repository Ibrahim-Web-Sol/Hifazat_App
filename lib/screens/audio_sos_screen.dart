import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class AudioSOSScreen extends StatefulWidget {
  const AudioSOSScreen({super.key});

  @override
  State<AudioSOSScreen> createState() => _AudioSOSScreenState();
}

class _AudioSOSScreenState extends State<AudioSOSScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    // 🌸 Elegant Pulse Animation for the main button
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // ==========================================
  // 🌸 PREMIUM AESTHETIC BOTTOM SHEET DIALER
  // ==========================================
  Future<void> _showContactsList() async {
    List<String> phonesToAlert = [];
    List<String> namesToAlert = []; // 🌟 Naya Variable Naam ke liye
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      phonesToAlert = prefs.getStringList('cached_contacts') ?? [];
      
      // 🌟 Yahan hum names fetch karne ki koshish kar rahe hain
      // Agar aapne backend/contacts_screen mein names save karwaye honge toh yahan aa jayenge
      namesToAlert = prefs.getStringList('cached_contact_names') ?? []; 
    } catch (e) {
      debugPrint("Fetch Error: $e");
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: const BoxDecoration(
            color: Color(0xFFFFF1F2), // 🌸 Soft Rose / Blush Pink Background
            borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, -5))],
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Elegant Drag Handle
                Container(
                  width: 40, height: 4, 
                  decoration: BoxDecoration(color: const Color(0xFFFDA4AF), borderRadius: BorderRadius.circular(10))
                ),
                const SizedBox(height: 24),
                
                Text(
                  "Emergency Contacts", 
                  style: GoogleFonts.playfairDisplay(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519))
                ),
                const SizedBox(height: 6),
                Text(
                  "Tap a contact to call immediately", 
                  style: GoogleFonts.inter(color: const Color(0xFF9F1239).withOpacity(0.8), fontSize: 14, fontWeight: FontWeight.w500)
                ),
                const SizedBox(height: 28),

                // 🌟 FIRST: SAVED CONTACTS (Upar aayenge)
                if (phonesToAlert.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Text("No trusted contacts found in memory.", style: GoogleFonts.inter(color: const Color(0xFFBE123C))),
                  )
                else
                  ...phonesToAlert.asMap().entries.map((entry) {
                    int index = entry.key;
                    String phone = entry.value;
                    
                    // 🌟 NAME LOGIC: Agar naam exist karta hai toh naam dikhao, warna default "Trusted Contact"
                    String contactName = (namesToAlert.length > index) 
                        ? namesToAlert[index] 
                        : "Trusted Contact ${index + 1}";

                    return _buildAestheticCallTile(
                      title: contactName, // 🌟 UI Update: Name is now the main title
                      phone: phone, 
                      icon: Icons.person_rounded, 
                      primaryColor: const Color(0xFFE11D48), // Rose Gold
                      bgColor: const Color(0xFFFFE4E6), 
                    );
                  }),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 20),
                  child: Divider(color: Color(0xFFFECDD3), thickness: 1.5),
                ),

                // 🌟 LAST: POLICE 15 (Sab se neeche aayega)
                _buildAestheticCallTile(
                  title: "Police Emergency", 
                  phone: "15", 
                  icon: Icons.local_police_rounded, 
                  primaryColor: const Color(0xFF4C0519), // Dark elegant red
                  bgColor: const Color(0xFFFDA4AF).withOpacity(0.3),
                ),

                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      }
    );
  }

  // 🌸 Beautiful Pill-Shaped Call Tile
  Widget _buildAestheticCallTile({required String title, required String phone, required IconData icon, required Color primaryColor, required Color bgColor}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.08), blurRadius: 15, offset: const Offset(0, 5))],
        border: Border.all(color: const Color(0xFFFECDD3), width: 1.5), // Soft border
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
          child: Icon(icon, color: primaryColor, size: 24),
        ),
        // 🌟 DESIGN ENHANCEMENT: Bold Name, Soft Number
        title: Text(
          title, 
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF4C0519))
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            phone, 
            style: GoogleFonts.inter(color: const Color(0xFF9F1239).withOpacity(0.8), fontWeight: FontWeight.w500, fontSize: 13, letterSpacing: 0.5)
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [primaryColor.withOpacity(0.8), primaryColor]),
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
          ),
          child: const Icon(Icons.call_rounded, color: Colors.white, size: 20),
        ),
        onTap: () async {
          Navigator.pop(context); // Close Bottom Sheet
          final Uri phoneUri = Uri.parse('tel:$phone');
          try {
            await launchUrl(phoneUri, mode: LaunchMode.externalApplication);
          } catch (e) {
            debugPrint("Dialer Error: $e");
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF1F2), // 🌸 Full screen elegant soft pink
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF4C0519)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          // Background Glow Effect
          Positioned(
            top: 100, right: -50,
            child: Container(
              width: 250, height: 250,
              decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFFDA4AF).withOpacity(0.3)),
              child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 50, sigmaY: 50), child: const SizedBox()),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text("Emergency Call", style: GoogleFonts.playfairDisplay(fontSize: 36, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519))),
                const SizedBox(height: 12),
                Text(
                  "Tap to open your trusted contacts\nand make a secure call.", 
                  textAlign: TextAlign.center, 
                  style: GoogleFonts.inter(color: const Color(0xFF9F1239), fontSize: 16, height: 1.4)
                ),
                const SizedBox(height: 70),
                
                // 🌸 PREMIUM CALL BUTTON
                GestureDetector(
                  onTap: _showContactsList,
                  child: ScaleTransition(
                    scale: _pulseAnimation,
                    child: Container(
                      width: 180, height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFDA4AF), Color(0xFFE11D48)], // Soft Pink to Rose Gold
                        ),
                        boxShadow: [
                          BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.3), blurRadius: 40, spreadRadius: 10, offset: const Offset(0, 10))
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 150, height: 150,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
                            ),
                          ),
                          const Icon(Icons.phone_in_talk_rounded, size: 70, color: Colors.white),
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
    );
  }
}