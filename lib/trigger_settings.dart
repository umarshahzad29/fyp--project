import 'package:shared_preferences/shared_preferences.dart';

class TriggerSettings {
  static bool shakeEnabled = true;
  static bool voiceEnabled = true;
  static bool doubleTapEnabled = true;
  static List<String> voiceKeywords = ['help', 'emergency', 'sos'];

  static Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    shakeEnabled = prefs.getBool('shakeEnabled') ?? true;
    voiceEnabled = prefs.getBool('voiceEnabled') ?? true;
    doubleTapEnabled = prefs.getBool('doubleTapEnabled') ?? true;
    voiceKeywords = prefs.getStringList('voiceKeywords') ??
        ['help', 'emergency', 'sos'];
  }

  static Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('shakeEnabled', shakeEnabled);
    await prefs.setBool('voiceEnabled', voiceEnabled);
    await prefs.setBool('doubleTapEnabled', doubleTapEnabled);
    await prefs.setStringList('voiceKeywords', voiceKeywords);
  }
}