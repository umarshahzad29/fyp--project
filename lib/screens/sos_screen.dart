import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  int _countdown = 5;
  bool _sosCancelled = false;
  bool _sosActivated = false;
  String? _sosEventKey;
  Timer? _locationTimer;
  Timer? _countdownTimer;
  String _triggerMethod = 'button';

  final _auth = FirebaseAuth.instance;
  final _database = FirebaseDatabase.instanceFor(
    app: FirebaseDatabase.instance.app,
    databaseURL:
        'https://city-guard-cd511-default-rtdb.asia-southeast1.firebasedatabase.app',
  );

  late final String _accountSid;
  late final String _authToken;
  late final String _twilioNumber;

  @override
  void initState() {
    super.initState();
    _loadTwilioCredentials();
    _startCountdown();
  }

  void _loadTwilioCredentials() {
    _accountSid = dotenv.env['TWILIO_ACCOUNT_SID'] ?? '';
    _authToken = dotenv.env['TWILIO_AUTH_TOKEN'] ?? '';
    _twilioNumber = dotenv.env['TWILIO_PHONE'] ?? '';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _getTriggerMethod();
  }

  void _getTriggerMethod() {
    if (!mounted) return;
    try {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (args != null && args.containsKey('triggerMethod')) {
        _triggerMethod = args['triggerMethod'] ?? 'button';
      }
    } catch (e) {
      _triggerMethod = 'button';
    }
  }

  void _startCountdown() {
    int totalSteps = 5;
    _countdownTimer = Timer.periodic(
      const Duration(milliseconds: 500),
      (timer) {
        if (_sosCancelled) {
          timer.cancel();
          return;
        }
        if (mounted) {
          setState(() {
            _countdown = totalSteps - timer.tick;
          });
        }
        if (timer.tick >= totalSteps) {
          timer.cancel();
          if (!_sosCancelled && mounted) {
            _activateSOS();
          }
        }
      },
    );
  }

  Future<void> _activateSOS() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    setState(() => _sosActivated = true);

    final ref = _database.ref('sos_events/$uid').push();
    _sosEventKey = ref.key;
    await ref.set({
      'timestamp': DateTime.now().toIso8601String(),
      'status': 'active',
      'triggerMethod': _triggerMethod,
    });

    await _startLocationTracking(uid);
    await _sendAlertsToContacts(uid);
  }

  Future<void> _startLocationTracking(String uid) async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    _saveLocation(uid);

    _locationTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!_sosCancelled && _sosActivated) _saveLocation(uid);
    });
  }

  Future<void> _saveLocation(String uid) async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      await _database.ref('live_location/$uid').set({
        'latitude': position.latitude,
        'longitude': position.longitude,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      // ignore
    }
  }

  Future<void> _sendAlertsToContacts(String uid) async {
    try {
      final snapshot = await _database.ref('emergency_contacts/$uid').get();
      if (!snapshot.exists) return;

      final data = Map<String, dynamic>.from(snapshot.value as Map);
      
      String locationText = 'Location unavailable';
      try {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        );
        locationText =
            'https://maps.google.com/?q=${position.latitude},${position.longitude}';
      } catch (e) {
        // ignore
      }

      for (final entry in data.values) {
        final contact = Map<String, dynamic>.from(entry as Map);
        final phone = contact['phone']?.toString() ?? '';

        if (phone.isNotEmpty) {
          await _sendTwilioSms(phone, locationText);
          await _sendWhatsApp(phone, locationText);
        }
      }
    } catch (e) {
      // ignore
    }
  }

  Future<void> _sendTwilioSms(String toNumber, String locationText) async {
    try {
      final message =
          'EMERGENCY ALERT! CityGuard+ SOS activated. Location: $locationText';
      
      final url = Uri.parse(
          'https://api.twilio.com/2010-04-01/Accounts/$_accountSid/Messages.json');

      await http.post(
        url,
        headers: {
          'Authorization':
              'Basic ${base64Encode(utf8.encode('$_accountSid:$_authToken'))}',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'From': _twilioNumber,
          'To': toNumber,
          'Body': message,
        },
      );
    } catch (e) {
      // ignore
    }
  }

  Future<void> _sendWhatsApp(String phone, String locationText) async {
    try {
      final message =
          'EMERGENCY! CityGuard+ SOS activated. Location: $locationText';
      final encodedMessage = Uri.encodeComponent(message);
      final whatsappUrl = 'https://wa.me/$phone?text=$encodedMessage';

      if (await canLaunchUrl(Uri.parse(whatsappUrl))) {
        await launchUrl(Uri.parse(whatsappUrl),
            mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      // ignore
    }
  }

  Future<void> _cancelSOS() async {
    setState(() => _sosCancelled = true);
    _countdownTimer?.cancel();
    _locationTimer?.cancel();

    if (_sosEventKey != null) {
      final uid = _auth.currentUser?.uid;
      if (uid != null) {
        await _database.ref('sos_events/$uid/$_sosEventKey').update({
          'status': _sosActivated ? 'completed' : 'cancelled',
        });
        if (_sosActivated) {
          await _database.ref('live_location/$uid').remove();
        }
      }
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _locationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE53935),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.white,
                size: 100,
              ),
              const SizedBox(height: 20),
              Text(
                _sosActivated ? 'SOS SENT' : 'SOS ACTIVATING',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _sosActivated
                    ? 'Alerts sent via SMS & WhatsApp'
                    : 'Sending alerts to emergency contacts...',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: Colors.white70, fontSize: 16),
              ),
              const SizedBox(height: 40),
              if (!_sosActivated)
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                  ),
                  child: Center(
                    child: Text(
                      '$_countdown',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 60,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              if (_sosActivated)
                const Icon(
                  Icons.check_circle_outline,
                  color: Colors.white,
                  size: 120,
                ),
              const SizedBox(height: 20),
              Text(
                _sosActivated ? 'Stay safe' : 'Cancel within countdown',
                style:
                    const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: 200,
                height: 52,
                child: ElevatedButton(
                  onPressed: _cancelSOS,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFFE53935),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _sosActivated ? 'Close' : 'Cancel SOS',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}