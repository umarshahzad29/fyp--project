import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../trigger_settings.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription? _accelerometerSubscription;
  DateTime? _lastShakeTime;
  static const double _shakeThreshold = 12.0;

  final SpeechToText _speech = SpeechToText();
  bool _speechAvailable = false;

  @override
  void initState() {
    super.initState();
    _startShakeDetection();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    _speechAvailable = await _speech.initialize();
    if (_speechAvailable && TriggerSettings.voiceEnabled && mounted) {
      _startListening();
    }
  }

  Future<void> _startListening() async {
    if (!_speechAvailable || !TriggerSettings.voiceEnabled || !mounted) return;
    await _speech.listen(
      onResult: (result) {
        final words = result.recognizedWords.toLowerCase();
        for (final keyword in TriggerSettings.voiceKeywords) {
          if (words.contains(keyword)) {
            _triggerSOS(triggerMethod: 'voice');
            break;
          }
        }
        if (result.finalResult) {
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted && TriggerSettings.voiceEnabled) {
              _startListening();
            }
          });
        }
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
    );
  }

  void _startShakeDetection() {
    _accelerometerSubscription =
        accelerometerEventStream().listen((AccelerometerEvent event) {
      if (!TriggerSettings.shakeEnabled) return;
      double acceleration =
          sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
      if (acceleration > _shakeThreshold) {
        final now = DateTime.now();
        if (_lastShakeTime == null ||
            now.difference(_lastShakeTime!).inSeconds > 3) {
          _lastShakeTime = now;
          _triggerSOS(triggerMethod: 'shake');
        }
      }
    });
  }

  void _triggerSOS({String triggerMethod = 'button'}) {
    if (mounted) {
      Navigator.pushNamed(
        context,
        '/sos',
        arguments: {'triggerMethod': triggerMethod},
      );
    }
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color(0xFFE53935),
        title: const Text(
          'CityGuard+',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await _speech.stop();
              _accelerometerSubscription?.cancel();
              if (mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: () async {
              await Navigator.pushNamed(context, '/settings');
              if (!mounted) return;
              if (TriggerSettings.voiceEnabled && _speechAvailable) {
                _startListening();
              } else {
                _speech.stop();
              }
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Text(
              'You are Protected',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Press the SOS button in an emergency',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 50),
            GestureDetector(
              onDoubleTap: TriggerSettings.doubleTapEnabled
                  ? () => _triggerSOS(triggerMethod: 'double_tap')
                  : null,
              onTap: () => _triggerSOS(triggerMethod: 'button'),
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFE53935),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE53935).withValues(alpha: 0.4),
                      blurRadius: 30,
                      spreadRadius: 10,
                    ),
                  ],
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.sos, color: Colors.white, size: 80),
                    Text(
                      'SOS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 50),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildQuickAction(
                  context,
                  icon: Icons.contacts,
                  label: 'Contacts',
                  onTap: () => Navigator.pushNamed(context, '/contacts'),
                ),
                _buildQuickAction(
                  context,
                  icon: Icons.history,
                  label: 'History',
                  onTap: () => Navigator.pushNamed(context, '/history'),
                ),
                _buildQuickAction(
                  context,
                  icon: Icons.settings,
                  label: 'Settings',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/settings');
                    if (!mounted) return;
                    if (TriggerSettings.voiceEnabled && _speechAvailable) {
                      _startListening();
                    } else {
                      _speech.stop();
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFFE53935), size: 36),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}