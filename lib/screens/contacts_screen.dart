import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 🌟 NEW: For input validation
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/settings_provider.dart';

class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key});

  @override
  ConsumerState<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends ConsumerState<ContactsScreen> {
  // 🌟 Asli Database se aane wale contacts
  List<Map<String, dynamic>> _contacts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchContacts(); // App open hote hi cloud se contacts mangwao
  }

  // 🌟 FETCH FROM SUPABASE
  Future<void> _fetchContacts() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final data = await Supabase.instance.client
          .from('trusted_contacts')
          .select()
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _contacts = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching contacts: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 🌟 ADD TO SUPABASE
  Future<void> _addContactToDB(String name, String relation, String phone) async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    final formattedPhone = '+92$phone'; // 🌟 Auto-Prefix added here

    try {
      final newContact = {
        'user_id': userId,
        'name': name,
        'relationship': relation.isEmpty ? 'Contact' : relation,
        'phone': formattedPhone, // Saved cleanly with +92
        'alerts_enabled': true,
      };

      final response = await Supabase.instance.client
          .from('trusted_contacts')
          .insert(newContact)
          .select()
          .single();

      setState(() {
        _contacts.insert(0, response); // Naya contact sab se upar dikhao
      });
    } catch (e) {
      debugPrint('Error adding contact: $e');
    }
  }

  // 🌟 DELETE FROM SUPABASE
  Future<void> _deleteContactFromDB(String id, int index) async {
    try {
      setState(() {
        _contacts.removeAt(index); // UI se foran ghayab karo (Fast UX)
      });
      await Supabase.instance.client.from('trusted_contacts').delete().eq('id', id);
    } catch (e) {
      debugPrint('Error deleting contact: $e');
      _fetchContacts(); // Agar delete fail ho toh wapas load kar lo
    }
  }

  // 🌟 UPDATE TOGGLE IN SUPABASE
  Future<void> _toggleAlertInDB(String id, int index, bool value) async {
    setState(() {
      _contacts[index]['alerts_enabled'] = value;
    });

    try {
      await Supabase.instance.client
          .from('trusted_contacts')
          .update({'alerts_enabled': value})
          .eq('id', id);
    } catch (e) {
      debugPrint('Error updating toggle: $e');
    }
  }

  void _confirmDelete(int index, String id, String name) {
    final isUrdu = ref.read(settingsProvider).language == 'اردو (Urdu)';

    showDialog(
      context: context,
      builder: (context) {
        return Directionality(
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
            elevation: 20,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: isUrdu ? Alignment.topLeft : Alignment.topRight,
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
                        child: const Icon(Icons.close_rounded, size: 20, color: Color(0xFF64748B)),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE11D48).withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person_remove_rounded, size: 36, color: Color(0xFFE11D48)),
                  ),
                  const SizedBox(height: 20),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      AppTranslator.t(ref, 'Remove Contact?'), 
                      style: AppTranslator.getFontStyle(ref, fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B), isTitle: true),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppTranslator.t(ref, 'Are you sure you want to delete $name? They will no longer receive your emergency alerts.'),
                    textAlign: TextAlign.center,
                    style: AppTranslator.getFontStyle(ref, color: const Color(0xFF64748B), fontSize: 14, fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        _deleteContactFromDB(id, index);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE11D48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: Text(AppTranslator.t(ref, 'Yes, Remove'), style: AppTranslator.getFontStyle(ref, color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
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

  void _showAddContactDialog() {
    final nameController = TextEditingController();
    final relationController = TextEditingController();
    final phoneController = TextEditingController();
    final isUrdu = ref.read(settingsProvider).language == 'اردو (Urdu)';

    showDialog(
      context: context,
      builder: (context) {
        return Directionality(
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
            insetPadding: const EdgeInsets.all(20),
            elevation: 20,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(AppTranslator.t(ref, 'Add Trusted Contact'), style: AppTranslator.getFontStyle(ref, fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B), isTitle: true)),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
                          child: const Icon(Icons.close_rounded, size: 20, color: Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(AppTranslator.t(ref, 'Add someone who will receive alerts.'), style: AppTranslator.getFontStyle(ref, color: const Color(0xFF94A3B8), fontSize: 13, fontWeight: FontWeight.w400)),
                  const SizedBox(height: 24),
                  
                  _buildPremiumTextField(nameController, 'Name *', Icons.person_outline_rounded),
                  const SizedBox(height: 16),
                  _buildPremiumTextField(relationController, 'Relationship', Icons.favorite_border_rounded),
                  const SizedBox(height: 16),
                  _buildPremiumTextField(phoneController, 'Phone Number *', Icons.phone_outlined, isPhone: true),
                  
                  const SizedBox(height: 24),
                  
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.05),
                      border: Border.all(color: const Color(0xFF10B981).withOpacity(0.2)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_user_rounded, color: Color(0xFF10B981), size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            AppTranslator.t(ref, 'This contact will get SMS & location.'),
                            style: AppTranslator.getFontStyle(ref, color: const Color(0xFF059669), fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        final name = nameController.text.trim();
                        final phone = phoneController.text.trim();

                        // 🌟 STRICT VALIDATION ENGINE
                        if (name.isEmpty || phone.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text('Please fill all required fields ✨', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                            backgroundColor: const Color(0xFFE11D48),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ));
                          return;
                        }

                        if (phone.length != 10 || !phone.startsWith('3')) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text('Invalid Number! Start with 3 and enter 10 digits 🌸', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                            backgroundColor: const Color(0xFFE11D48),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ));
                          return;
                        }

                        _addContactToDB(name, relationController.text, phone);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE11D48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: Text(AppTranslator.t(ref, 'Save Contact'), style: AppTranslator.getFontStyle(ref, color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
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

  Widget _buildPremiumTextField(TextEditingController controller, String label, IconData icon, {bool isPhone = false}) {
    return TextField(
      controller: controller,
      keyboardType: isPhone ? TextInputType.phone : TextInputType.text,
      maxLength: isPhone ? 10 : null, // 🌟 Max 10 digits allowed
      inputFormatters: isPhone ? [FilteringTextInputFormatter.digitsOnly] : null, // 🌟 Only numbers allowed
      style: GoogleFonts.inter(color: const Color(0xFF1E293B), fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        counterText: "", // Hide max length counter
        labelText: AppTranslator.t(ref, label),
        labelStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 14),
        // 🌟 Auto +92 Prefix Display
        prefixIcon: isPhone 
            ? Padding(
                padding: const EdgeInsets.only(left: 16, right: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('+92', style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFFE11D48))),
                  ],
                ),
              )
            : Icon(icon, color: const Color(0xFF94A3B8), size: 20),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE11D48), width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(vertical: 18),
        hintText: isPhone ? '3001234567' : null,
        hintStyle: GoogleFonts.inter(color: const Color(0xFFCBD5E1)),
      ),
    );
  }

  LinearGradient _getAvatarGradient(int index) {
    final gradients = [
      const LinearGradient(colors: [Color(0xFFE11D48), Color(0xFFBE123C)]),
      const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)]),
      const LinearGradient(colors: [Color(0xFF0EA5E9), Color(0xFF0284C7)]),
      const LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFD97706)]),
    ];
    return gradients[index % gradients.length];
  }

  String _getInitials(String name) {
    List<String> parts = name.split(' ');
    if (parts.length > 1 && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?';
  }

  @override
  Widget build(BuildContext context) {
    final isUrdu = ref.watch(settingsProvider).language == 'اردو (Urdu)';

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFFCF8F8),
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(isUrdu ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded, color: const Color(0xFF1E293B)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Stack(
          children: [
            Positioned(top: -50, right: -50, child: _buildGlow(const Color(0xFFFDA4AF), 250)),
            Positioned(top: 300, left: -100, child: _buildGlow(const Color(0xFFD8B4FE), 300)),
            
            SafeArea(
              child: _isLoading 
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFE11D48)))
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 96),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(),
                        _buildInfoBanner(), // 🌟 SMART UX BANNER ADDED HERE
                        _buildAddContactButton(),
                        _buildContactsList(),
                        _buildBottomInfo(),
                      ],
                    ),
                  ),
            ),
          ],
        ),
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

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppTranslator.t(ref, 'Trusted Contacts'), 
              style: AppTranslator.getFontStyle(ref, fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B), isTitle: true)
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppTranslator.t(ref, 'People who have your back.'),
            style: AppTranslator.getFontStyle(ref, fontSize: 14, color: const Color(0xFF64748B), fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  // 🌟 NEW ELEGANT UX BANNER (Designed for female appeal: Soft Rose, Glassmorphism, ✨)
  Widget _buildInfoBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF1F2), Color(0xFFFCE7F3)], // Soft feminine rose/pink tones
          begin: Alignment.topLeft, 
          end: Alignment.bottomRight
        ),
        border: Border.all(color: const Color(0xFFFBCFE8), width: 1.5),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.15), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: const Color(0xFFFDA4AF).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))],
            ),
            child: const Icon(Icons.auto_awesome_rounded, size: 22, color: Color(0xFFE11D48)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Smart Alert System ✨', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15, color: const Color(0xFFBE123C))),
                const SizedBox(height: 6),
                Text(
                  'Due to WhatsApp privacy, the auto-message opens for your 1st contact only so you can forward it easily. Don\'t worry, our Native SMS alerts are sent to ALL contacts automatically in the background! 🌸',
                  style: GoogleFonts.inter(color: const Color(0xFF9F1239).withOpacity(0.85), fontSize: 12, fontWeight: FontWeight.w500, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddContactButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: GestureDetector(
        onTap: _showAddContactDialog,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFE11D48), Color(0xFFBE123C)]),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: const Color(0xFFE11D48).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                child: const Icon(Icons.add_rounded, size: 20, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    AppTranslator.t(ref, 'Add Trusted Contact'), 
                    style: AppTranslator.getFontStyle(ref, fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactsList() {
    if (_contacts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32.0),
        child: Center(
          child: Text(
            AppTranslator.t(ref, 'No contacts added yet. Add someone you trust.'),
            textAlign: TextAlign.center,
            style: AppTranslator.getFontStyle(ref, color: const Color(0xFF94A3B8), fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.people_alt_rounded, size: 18, color: Color(0xFF94A3B8)),
              const SizedBox(width: 8),
              Text('${_contacts.length} ${AppTranslator.t(ref, 'Contacts Saved')}', style: AppTranslator.getFontStyle(ref, fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF64748B))),
            ],
          ),
          const SizedBox(height: 16),
          ..._contacts.asMap().entries.map((entry) {
            int idx = entry.key;
            Map<String, dynamic> contact = entry.value;
            return _buildContactCard(contact, idx);
          }),
        ],
      ),
    );
  }

  Widget _buildContactCard(Map<String, dynamic> contact, int index) {
    bool isEnabled = contact['alerts_enabled'] ?? true;
    String id = contact['id'];
    String name = contact['name'] ?? 'Unknown';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        border: Border.all(color: Colors.white, width: 2),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    gradient: _getAvatarGradient(index),
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: _getAvatarGradient(index).colors.first.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Center(
                    child: Text(
                      _getInitials(name),
                      style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name, 
                              style: AppTranslator.getFontStyle(ref, fontSize: 17, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B)),
                              maxLines: 1, 
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (index == 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(color: const Color(0xFFE11D48), borderRadius: BorderRadius.circular(8)),
                              child: Text("1st", style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                            ),
                          ]
                        ],
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
                        child: Text(
                          contact['relationship'] ?? 'Contact', 
                          style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.phone_rounded, size: 14, color: Color(0xFF94A3B8)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              contact['phone'] ?? '', 
                              style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w500),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  children: [
                    Switch.adaptive(
                      value: isEnabled,
                      onChanged: (val) => _toggleAlertInDB(id, index, val),
                      activeColor: Colors.white, 
                      activeTrackColor: const Color(0xFF10B981), 
                      inactiveTrackColor: const Color(0xFFE2E8F0),
                    ),
                    Text(
                      isEnabled ? AppTranslator.t(ref, 'Alerts ON') : AppTranslator.t(ref, 'Alerts OFF'),
                      style: AppTranslator.getFontStyle(ref, color: isEnabled ? const Color(0xFF10B981) : const Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (isEnabled) ...[
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.2), shape: BoxShape.circle),
                    child: const Icon(Icons.check_rounded, size: 12, color: Color(0xFF10B981)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppTranslator.t(ref, 'Ready to receive alerts'),
                      style: AppTranslator.getFontStyle(ref, color: const Color(0xFF059669), fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ] else ...[
                  const Icon(Icons.notifications_off_rounded, size: 16, color: Color(0xFF94A3B8)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppTranslator.t(ref, 'Emergency alerts disabled'),
                      style: AppTranslator.getFontStyle(ref, color: const Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
                GestureDetector(
                  onTap: () => _confirmDelete(index, id, name),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: const Color(0xFFE11D48).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        const Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFE11D48)),
                        const SizedBox(width: 4),
                        Text(AppTranslator.t(ref, 'Remove'), style: AppTranslator.getFontStyle(ref, color: const Color(0xFFE11D48), fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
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

  Widget _buildBottomInfo() {
    if (_contacts.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.all(24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_done_rounded, size: 14, color: Color(0xFFCBD5E1)),
          const SizedBox(width: 8),
          Text(
            AppTranslator.t(ref, 'Securely backed up to cloud'),
            style: AppTranslator.getFontStyle(ref, color: const Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}