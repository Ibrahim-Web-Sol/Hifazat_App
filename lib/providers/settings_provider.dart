import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';

// ============================================================================
// 🚀 GLOBAL STATE MANAGEMENT (MODERN RIVERPOD NOTIFIER)
// ============================================================================

class SettingsState {
  final String aiSensitivity;
  final bool privacyMode;
  final String dataRetention;
  final bool notifications;
  final String language;
  final bool offlineSmsFallback; 

  SettingsState({
    this.aiSensitivity = 'Medium - Balanced',
    this.privacyMode = true,
    this.dataRetention = '7 days (Recommended)',
    this.notifications = true,
    this.language = 'English',
    this.offlineSmsFallback = true, 
  });

  SettingsState copyWith({
    String? aiSensitivity,
    bool? privacyMode,
    String? dataRetention,
    bool? notifications,
    String? language,
    bool? offlineSmsFallback,
  }) {
    return SettingsState(
      aiSensitivity: aiSensitivity ?? this.aiSensitivity,
      privacyMode: privacyMode ?? this.privacyMode,
      dataRetention: dataRetention ?? this.dataRetention,
      notifications: notifications ?? this.notifications,
      language: language ?? this.language,
      offlineSmsFallback: offlineSmsFallback ?? this.offlineSmsFallback,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  
  @override
  SettingsState build() {
    _loadSettings();
    return SettingsState(); 
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    state = SettingsState(
      aiSensitivity: prefs.getString('aiSensitivity') ?? 'Medium - Balanced',
      privacyMode: prefs.getBool('privacyMode') ?? true,
      dataRetention: prefs.getString('dataRetention') ?? '7 days (Recommended)',
      notifications: prefs.getBool('notifications') ?? true,
      language: prefs.getString('language') ?? 'English',
      offlineSmsFallback: prefs.getBool('offlineSmsFallback') ?? true, 
    );
  }

  Future<void> updateSensitivity(String value) async {
    state = state.copyWith(aiSensitivity: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('aiSensitivity', value);
  }

  Future<void> updatePrivacyMode(bool value) async {
    state = state.copyWith(privacyMode: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('privacyMode', value);
  }

  Future<void> updateDataRetention(String value) async {
    state = state.copyWith(dataRetention: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('dataRetention', value);
  }

  Future<void> updateNotifications(bool value) async {
    state = state.copyWith(notifications: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications', value);
  }

  // 🌟 FIX: Purane SettingsScreen mein hum setLanguage pukaar rahe the, iska naam wapis wohi rakh diya hai taake purana code na phatay
  Future<void> setLanguage(String value) async {
    state = state.copyWith(language: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', value); // Backward compatibility k liye key app_language rakhi hai
  }

  Future<void> updateOfflineSmsFallback(bool value) async {
    state = state.copyWith(offlineSmsFallback: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('offlineSmsFallback', value);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(() {
  return SettingsNotifier();
});

// ============================================================================
// 🌍 GLOBAL APP TRANSLATOR
// ============================================================================

class AppTranslator {
  static final Map<String, String> _urduTranslations = {
    'Settings': 'ترتیبات',
    'General': 'عمومی',
    'Trusted Contacts': 'قابل اعتماد رابطے',
    'Smart Protection': 'سمارٹ تحفظ',
    'Smart Sensitivity': 'سمارٹ حساسیت',
    'Privacy & Security': 'رازداری اور سیکیورٹی',
    'Privacy Mode': 'پرائیویسی موڈ',
    'Data Retention': 'ڈیٹا برقرار رکھنا',
    'Push Notifications': 'پش اطلاعات',
    'Language': 'زبان',
    'Help & Support': 'مدد اور معاونت',
    'Sign Out': 'لاگ آؤٹ',
    'Offline SMS Fallback': 'آف لائن ایس ایم ایس فیل بیک',
    'Send direct SMS when internet is unavailable': 'انٹرنیٹ نہ ہونے پر براہ راست ایس ایم ایس بھیجیں',
    'Emergency Call Active': 'ہنگامی کال فعال ہے',
    'End-to-End Encrypted': 'اینڈ ٹو اینڈ انکرپٹڈ',
    'Streaming live to trusted contacts...': 'قابل اعتماد رابطوں کو لائیو سٹریم ہو رہا ہے...',
    
    // Naye purane missing translations bhi add kar diye hain safety k liye
    'How sensitive the AI should be': 'مصنوعی ذہانت کتنی حساس ہونی چاہیے',
    'Low - Fewer alerts': 'کم - کم الرٹس',
    'Medium - Balanced': 'درمیانہ - متوازن',
    'High - Maximum protection': 'زیادہ - زیادہ سے زیادہ تحفظ',
    'Minimal data collection': 'کم سے کم ڈیٹا اکٹھا کرنا',
    'Auto-delete evidence after': 'کے بعد شواہد خود بخود حذف کریں',
    '3 days': '3 دن',
    '7 days (Recommended)': '7 دن (تجویز کردہ)',
    '14 days': '14 دن',
    '30 days': '30 دن',
    'Preferences': 'ترجیحات',
    'Receive alerts and updates': 'الرٹس اور اپ ڈیٹس حاصل کریں',
    'App interface language': 'ایپ انٹرفیس کی زبان',
    'Protection Active': 'تحفظ فعال ہے',
    'Privacy Policy': 'رازداری کی پالیسی',
    'Terms of Service': 'سروس کی شرائط',
    'End-to-End Encrypted • Secure AI Monitoring': 'اینڈ ٹو اینڈ انکرپٹڈ • محفوظ اے آئی مانیٹرنگ',
    'Secure Account': 'محفوظ اکاؤنٹ',
    'Connected Devices': 'منسلک آلات',
    'devices': 'آلات',
    'added': 'شامل ہیں',
    'Quick Tools': 'فوری ٹولز',
    'Safety Status': 'حفاظتی حیثیت',
    'Secure & Active': 'محفوظ اور فعال',
    'Action Required': 'کارروائی درکار ہے',
    'EMERGENCY SOS': 'ہنگامی ایس او ایس',
    'Video SOS': 'ویڈیو ایس او ایس',
    'Audio SOS': 'آڈیو ایس او ایس',
    'Fake Call': 'جعلی کال',
    'Live Map': 'لائیو نقشہ',
    'Analysis': 'تجزیہ',
    'Evidence': 'ثبوت',
    'Your digital guardian': 'آپ کا ڈیجیٹل محافظ',
  };

  static String t(WidgetRef ref, String text) {
    final lang = ref.watch(settingsProvider).language;
    if (lang == 'اردو (Urdu)' && _urduTranslations.containsKey(text)) {
      return _urduTranslations[text]!;
    }
    return text;
  }

  static TextStyle getFontStyle(WidgetRef ref, {required double fontSize, required FontWeight fontWeight, required Color color, bool isTitle = false}) {
    final lang = ref.watch(settingsProvider).language;
    if (lang == 'اردو (Urdu)') {
      return GoogleFonts.notoNastaliqUrdu(fontSize: fontSize - 2, fontWeight: fontWeight, color: color, height: 1.8);
    }
    return isTitle 
        ? GoogleFonts.playfairDisplay(fontSize: fontSize, fontWeight: fontWeight, color: color)
        : GoogleFonts.inter(fontSize: fontSize, fontWeight: fontWeight, color: color);
  }
}