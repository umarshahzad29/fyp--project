import 'package:flutter/material.dart';
import '../trigger_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _shakeTrigger = TriggerSettings.shakeEnabled;
  bool _voiceTrigger = TriggerSettings.voiceEnabled;
  bool _doubleTapTrigger = TriggerSettings.doubleTapEnabled;
  final _keywordController = TextEditingController();

  @override
  void dispose() {
    _keywordController.dispose();
    super.dispose();
  }

  Future<void> _addKeyword() async {
    final word = _keywordController.text.trim().toLowerCase();
    if (word.isEmpty) return;
    if (TriggerSettings.voiceKeywords.contains(word)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keyword already exists')),
      );
      return;
    }
    setState(() {
      TriggerSettings.voiceKeywords.add(word);
    });
    _keywordController.clear();
    await TriggerSettings.saveSettings();
  }

  Future<void> _removeKeyword(String word) async {
    setState(() {
      TriggerSettings.voiceKeywords.remove(word);
    });
    await TriggerSettings.saveSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color(0xFFE53935),
        title: const Text(
          'Settings',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            const Text(
              'SOS Trigger Settings',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Enable or disable SOS triggers according to your preference',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            _buildTriggerTile(
              icon: Icons.vibration,
              title: 'Shake Trigger',
              subtitle: 'Activate SOS by shaking your phone',
              value: _shakeTrigger,
              onChanged: (val) async {
                setState(() {
                  _shakeTrigger = val;
                  TriggerSettings.shakeEnabled = val;
                });
                await TriggerSettings.saveSettings();
              },
            ),
            const SizedBox(height: 12),
            _buildTriggerTile(
              icon: Icons.mic_outlined,
              title: 'Voice Trigger',
              subtitle: 'Activate SOS using voice keywords',
              value: _voiceTrigger,
              onChanged: (val) async {
                setState(() {
                  _voiceTrigger = val;
                  TriggerSettings.voiceEnabled = val;
                });
                await TriggerSettings.saveSettings();
              },
            ),
            const SizedBox(height: 12),
            _buildTriggerTile(
              icon: Icons.touch_app_outlined,
              title: 'Double Tap Trigger',
              subtitle: 'Activate SOS by double tapping screen',
              value: _doubleTapTrigger,
              onChanged: (val) async {
                setState(() {
                  _doubleTapTrigger = val;
                  TriggerSettings.doubleTapEnabled = val;
                });
                await TriggerSettings.saveSettings();
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Voice Keywords',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'SOS will trigger when any of these words are detected',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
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
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _keywordController,
                          decoration: InputDecoration(
                            hintText: 'Add keyword e.g. "bachao"',
                            prefixIcon:
                                const Icon(Icons.record_voice_over),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: Color(0xFFE53935),
                                width: 2,
                              ),
                            ),
                          ),
                          onSubmitted: (_) => _addKeyword(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _addKeyword,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE53935),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: 16,
                            horizontal: 16,
                          ),
                        ),
                        child: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (TriggerSettings.voiceKeywords.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text(
                        'No keywords added yet',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          TriggerSettings.voiceKeywords.map((word) {
                        return Chip(
                          label: Text(word),
                          backgroundColor: const Color(0xFFE53935)
                              .withValues(alpha: 0.1),
                          labelStyle: const TextStyle(
                            color: Color(0xFFE53935),
                            fontWeight: FontWeight.w600,
                          ),
                          deleteIcon: const Icon(
                            Icons.close,
                            size: 16,
                            color: Color(0xFFE53935),
                          ),
                          onDeleted: () => _removeKeyword(word),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTriggerTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: SwitchListTile(
        secondary: CircleAvatar(
          backgroundColor:
              const Color(0xFFE53935).withValues(alpha: 0.1),
          child: Icon(icon, color: const Color(0xFFE53935)),
        ),
        title: Text(
          title,
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        value: value,
        activeThumbColor: const Color(0xFFE53935),
        onChanged: onChanged,
      ),
    );
  }
}