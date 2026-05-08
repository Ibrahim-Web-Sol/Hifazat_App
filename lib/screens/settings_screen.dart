import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; 

import '../theme/app_theme.dart';
import '../providers/settings_provider.dart'; 
import 'contacts_screen.dart';
import 'devices_screen.dart';
import 'help_support_screen.dart';
import 'privacy_policy_screen.dart';
import 'terms_of_service_screen.dart';
import 'auth_screen.dart'; 

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> with SingleTickerProviderStateMixin {
  // ==========================================
  // 🚀 STATE VARIABLES
  // ==========================================
  String _aiSensitivity = 'Medium - Balanced';
  bool _privacyMode = true;
  String _dataRetention = '7 days (Recommended)';
  bool _notifications = true;

  // 🌟 DYNAMIC USER DATA VARIABLES
  String _userName = "Loading...";
  String _userPhone = "Loading...";
  String? _userAvatarUrl;
  int _trustedContactsCount = 0;
  int _connectedDevicesCount = 1; 
  bool _isLoadingData = true;

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    
    _fetchRealTimeUserData(); 
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // ==========================================
  // 🌟 DYNAMIC DATA FETCHING LOGIC
  // ==========================================
  Future<void> _fetchRealTimeUserData() async {
    final user = Supabase.instance.client.auth.currentUser;
    
    if (user != null) {
      _userName = user.userMetadata?['full_name']?.toString() ?? 'Hifazat User';
      _userAvatarUrl = user.userMetadata?['avatar_url']?.toString() ?? user.userMetadata?['picture']?.toString();

      String rawEmail = user.email ?? '';
      if (user.phone != null && user.phone!.isNotEmpty) {
        _userPhone = user.phone!;
      } else if (rawEmail.contains('@hifazat.pk')) {
        String num = rawEmail.replaceAll('@hifazat.pk', '');
        _userPhone = num.startsWith('92') ? '+92 ${num.substring(2)}' : num;
      } else {
        _userPhone = rawEmail; 
      }

      try {
        final contactsResponse = await Supabase.instance.client
            .from('trusted_contacts')
            .select('id')
            .eq('user_id', user.id);
            
        _trustedContactsCount = contactsResponse is List ? contactsResponse.length : 0;
      } catch (e) {
        debugPrint("Data Fetch Error: $e");
      }
    }

    if (mounted) {
      setState(() {
        _isLoadingData = false;
      });
    }
  }

  // ==========================================
  // 🌸 AESTHETIC SELECTION SHEET
  // ==========================================
  void _showSelectionSheet(String titleKey, List<String> optionKeys, String currentValue, ValueChanged<String> onSelected) {
    bool isUrdu = ref.watch(settingsProvider).language == 'اردو (Urdu)';
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Directionality(
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            padding: const EdgeInsets.only(top: 24, left: 24, right: 24, bottom: 32),
            decoration: const BoxDecoration(
              color: Color(0xFFFFF1F2), // Blush background
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, -5))],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFFDA4AF), borderRadius: BorderRadius.circular(10)))),
                  const SizedBox(height: 24),
                  Text(AppTranslator.t(ref, titleKey), style: AppTranslator.getFontStyle(ref, fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519), isTitle: true)),
                  const SizedBox(height: 24),
                  
                  Flexible(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: optionKeys.map((optionKey) {
                          bool isSelected = optionKey == currentValue;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              // 🌟 THE FIX IS HERE: BorderSide.none ki jagah sirf null lagaya hai
                              border: isSelected ? Border.all(color: const Color(0xFFFDA4AF), width: 1.5) : null,
                              boxShadow: isSelected ? [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 4))] : [],
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              title: Text(
                                AppTranslator.t(ref, optionKey),
                                style: AppTranslator.getFontStyle(
                                  ref,
                                  fontSize: 15,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected ? const Color(0xFFE11D48) : const Color(0xFF4C0519),
                                ),
                              ),
                              trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: Color(0xFFE11D48)) : null,
                              onTap: () {
                                onSelected(optionKey);
                                Navigator.pop(context);
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // 🌸 ULTIMATE LUXURY UI BUILD
  // ==========================================
  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final isUrdu = settings.language == 'اردو (Urdu)';

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF1F2), // 🌸 Premium Blush Pink 
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(isUrdu ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded, color: const Color(0xFF4C0519)),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(AppTranslator.t(ref, 'Settings'), style: AppTranslator.getFontStyle(ref, fontSize: 26, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519), isTitle: true)),
          centerTitle: true,
        ),
        body: Stack(
          children: [
            Positioned(top: -100, left: isUrdu ? null : -50, right: isUrdu ? -50 : null, child: _buildGlow(const Color(0xFFFDA4AF), 350.0)),
            Positioned(top: 400, right: isUrdu ? null : -100, left: isUrdu ? -100 : null, child: _buildGlow(const Color(0xFFE11D48), 250.0)),

            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 50),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    _buildCenteredProfile(),
                    const SizedBox(height: 36),
                    
                    _buildSectionHeader('General'),
                    _buildSettingsGroup([
                      _buildNavTile(Icons.favorite_rounded, 'Trusted Contacts', const Color(0xFFE11D48), trailingText: '$_trustedContactsCount ${AppTranslator.t(ref, 'added')}', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactsScreen()))),
                      _buildDivider(isUrdu),
                      _buildNavTile(Icons.devices_rounded, 'Connected Devices', const Color(0xFF8B5CF6), trailingText: '$_connectedDevicesCount ${AppTranslator.t(ref, 'devices')}', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DevicesScreen()))),
                    ]),
                    
                    _buildSectionHeader('Smart Protection'),
                    _buildSettingsGroup([
                      _buildSelectionTile(
                        icon: Icons.shield_rounded, color: const Color(0xFF10B981),
                        title: 'Smart Sensitivity', subtitle: _aiSensitivity,
                        onTap: () => _showSelectionSheet('Smart Sensitivity', ['Low - Fewer alerts', 'Medium - Balanced', 'High - Maximum protection'], _aiSensitivity, (val) => setState(() => _aiSensitivity = val)),
                      ),
                    ]),

                    _buildSectionHeader('Privacy & Security'),
                    _buildSettingsGroup([
                      _buildToggleTile(
                        icon: Icons.lock_rounded, color: const Color(0xFFFDA4AF),
                        title: 'Privacy Mode', subtitle: 'Minimal data collection', value: _privacyMode,
                        onChanged: (val) => setState(() => _privacyMode = val),
                      ),
                      _buildDivider(isUrdu),
                      _buildSelectionTile(
                        icon: Icons.history_rounded, color: const Color(0xFF94A3B8),
                        title: 'Data Retention', subtitle: _dataRetention,
                        onTap: () => _showSelectionSheet('Data Retention', ['3 days', '7 days (Recommended)', '14 days', '30 days'], _dataRetention, (val) => setState(() => _dataRetention = val)),
                      ),
                    ]),

                    _buildSectionHeader('Preferences'),
                    _buildSettingsGroup([
                      _buildToggleTile(
                        icon: Icons.notifications_active_rounded, color: const Color(0xFFF59E0B),
                        title: 'Push Notifications', subtitle: 'Receive alerts and updates', value: _notifications,
                        onChanged: (val) => setState(() => _notifications = val),
                      ),
                      _buildDivider(isUrdu),
                      // 🌟 Offline SMS Fallback Option
                      _buildToggleTile(
                        icon: Icons.sms_failed_rounded, color: const Color(0xFF14B8A6),
                        title: 'Offline SMS Fallback', subtitle: 'Send direct SMS when internet is unavailable', value: settings.offlineSmsFallback,
                        onChanged: (val) {
                          ref.read(settingsProvider.notifier).updateOfflineSmsFallback(val);
                        },
                      ),
                      _buildDivider(isUrdu),
                      _buildSelectionTile(
                        icon: Icons.language_rounded, color: const Color(0xFF0EA5E9),
                        title: 'Language', subtitle: settings.language,
                        onTap: () => _showSelectionSheet('Language', ['English', 'اردو (Urdu)'], settings.language, (val) {
                          ref.read(settingsProvider.notifier).setLanguage(val);
                        }),
                      ),
                    ]),

                    const SizedBox(height: 32),
                    _buildNavTile(Icons.help_outline_rounded, 'Help & Support', const Color(0xFF4C0519), isStandAlone: true, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpSupportScreen()))),

                    const SizedBox(height: 50),
                    _buildAppInfo(),
                    const SizedBox(height: 32),
                    _buildSignOutButton(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- PREMIUM WIDGET BUILDERS ---

  Widget _buildGlow(Color color, double size) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.15)),
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80), child: const SizedBox()),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 36, right: 36, bottom: 12, top: 24),
      child: Text(
        AppTranslator.t(ref, title).toUpperCase(),
        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFFE11D48), letterSpacing: 1.5),
      ),
    );
  }

  Widget _buildCenteredProfile() {
    return Column(
      children: [
        Container(
          width: 110, height: 110,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.3), blurRadius: 30, offset: const Offset(0, 15))],
            border: Border.all(color: Colors.white, width: 4),
          ),
          child: _userAvatarUrl != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(55),
                  child: Image.network(
                    _userAvatarUrl!, 
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => _buildFallbackAvatar(),
                  ),
                )
              : _buildFallbackAvatar(),
        ),
        const SizedBox(height: 20),
        
        Text(_userName, style: GoogleFonts.playfairDisplay(fontSize: 26, fontWeight: FontWeight.w800, color: const Color(0xFF4C0519))),
        const SizedBox(height: 6),
        
        Text(_userPhone, style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF9F1239).withOpacity(0.8), fontWeight: FontWeight.w500)),
        const SizedBox(height: 20),
        
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFFECDD3), width: 1.5),
            boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(
                      color: _pulseController.value > 0.5 ? const Color(0xFF10B981) : const Color(0xFF10B981).withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                  );
                }
              ),
              const SizedBox(width: 8),
              Text(AppTranslator.t(ref, 'Protection Active'), style: AppTranslator.getFontStyle(ref, fontSize: 13, fontWeight: FontWeight.bold, color: const Color(0xFF059669))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFallbackAvatar() {
    return Container(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [Color(0xFFFDA4AF), Color(0xFFE11D48)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: const Center(
        child: Icon(Icons.person_rounded, size: 50, color: Colors.white), 
      ),
    );
  }

  Widget _buildSettingsGroup(List<Widget> children) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.12), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider(bool isUrdu) {
    return Divider(height: 1, indent: isUrdu ? 24.0 : 64.0, endIndent: isUrdu ? 64.0 : 24.0, color: const Color(0xFFFFF1F2), thickness: 1.5);
  }

  Widget _buildNavTile(IconData icon, String titleKey, Color color, {String? trailingText, bool isStandAlone = false, VoidCallback? onTap}) {
    bool isUrdu = ref.watch(settingsProvider).language == 'اردو (Urdu)';
    Widget tile = ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFFFF1F2), shape: BoxShape.circle, border: Border.all(color: const Color(0xFFFECDD3), width: 1)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(AppTranslator.t(ref, titleKey), style: AppTranslator.getFontStyle(ref, fontSize: 15, fontWeight: FontWeight.w600, color: const Color(0xFF4C0519))),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null) 
            _isLoadingData 
              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFDA4AF)))
              : Text(trailingText, style: AppTranslator.getFontStyle(ref, fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFFE11D48))),
          const SizedBox(width: 10),
          Icon(isUrdu ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: const Color(0xFFFDA4AF), size: 22),
        ],
      ),
      onTap: onTap,
    );

    if (isStandAlone) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.12), blurRadius: 20, offset: const Offset(0, 8))]),
        child: tile,
      );
    }
    return tile;
  }

  Widget _buildToggleTile({required IconData icon, required Color color, required String title, required String subtitle, required bool value, required ValueChanged<bool> onChanged}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFFFF1F2), shape: BoxShape.circle, border: Border.all(color: const Color(0xFFFECDD3), width: 1)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(AppTranslator.t(ref, title), style: AppTranslator.getFontStyle(ref, fontSize: 15, fontWeight: FontWeight.w600, color: const Color(0xFF4C0519))),
      subtitle: Text(AppTranslator.t(ref, subtitle), style: AppTranslator.getFontStyle(ref, fontSize: 12, fontWeight: FontWeight.w500, color: const Color(0xFF9F1239).withOpacity(0.7))),
      trailing: Switch.adaptive(
        value: value, 
        onChanged: onChanged,
        activeColor: Colors.white,
        activeTrackColor: const Color(0xFFE11D48), 
        inactiveTrackColor: const Color(0xFFFECDD3),
      ),
    );
  }

  Widget _buildSelectionTile({required IconData icon, required Color color, required String title, required String subtitle, required VoidCallback onTap}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFFFF1F2), shape: BoxShape.circle, border: Border.all(color: const Color(0xFFFECDD3), width: 1)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(AppTranslator.t(ref, title), style: AppTranslator.getFontStyle(ref, fontSize: 15, fontWeight: FontWeight.w600, color: const Color(0xFF4C0519))),
      subtitle: Text(AppTranslator.t(ref, subtitle), style: AppTranslator.getFontStyle(ref, fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF9F1239).withOpacity(0.7))),
      trailing: const Icon(Icons.unfold_more_rounded, color: Color(0xFFFDA4AF), size: 24),
      onTap: onTap,
    );
  }

  Widget _buildAppInfo() {
    return Column(
      children: [
        Text('HifazatApp v1.0.0', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFFE11D48))),
        const SizedBox(height: 6),
        Text(AppTranslator.t(ref, 'End-to-End Encrypted • Secure AI Monitoring'), style: AppTranslator.getFontStyle(ref, fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFF9F1239).withOpacity(0.7))),
        const SizedBox(height: 16),
        Wrap( 
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 8,
          children: [
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen())),
              child: Text(AppTranslator.t(ref, 'Privacy Policy'), style: AppTranslator.getFontStyle(ref, fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519)).copyWith(decoration: TextDecoration.underline, decorationColor: const Color(0xFFFDA4AF))),
            ),
            Text('•', style: GoogleFonts.inter(color: const Color(0xFFFDA4AF))),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsOfServiceScreen())),
              child: Text(AppTranslator.t(ref, 'Terms of Service'), style: AppTranslator.getFontStyle(ref, fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF4C0519)).copyWith(decoration: TextDecoration.underline, decorationColor: const Color(0xFFFDA4AF))),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSignOutButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 18),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFFE11D48),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: Color(0xFFFDA4AF), width: 1.5)),
        ),
        onPressed: () async {
          await Supabase.instance.client.auth.signOut();
          if (mounted) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const AuthScreen()),
              (route) => false,
            );
          }
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.logout_rounded, size: 22),
            const SizedBox(width: 10),
            Text(AppTranslator.t(ref, 'Sign Out'), style: AppTranslator.getFontStyle(ref, fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFFE11D48))),
          ],
        ),
      ),
    );
  }
}