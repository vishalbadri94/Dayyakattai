import 'package:flutter/material.dart';
import '../services/daayakattai_audio_service.dart';
import '../services/daayakattai_storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color _darkRed = Color(0xFF0C211C);
  static const Color _cardColor = Color(0xFF21483C);
  static const Color _gold = Color(0xFFD8BB83);
  static const Color _ivory = Color(0xFFF1E4C4);

  String _language = 'tamil';
  bool _soundEnabled = true;
  bool _voiceEnabled = true;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final lang = await DaayakattaiStorageService.getLanguage();
    final sound = await DaayakattaiStorageService.getSoundEnabled();
    final voice = await DaayakattaiStorageService.getVoiceEnabled();
    if (!mounted) return;
    setState(() {
      _language = lang;
      _soundEnabled = sound;
      _voiceEnabled = voice;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        backgroundColor: _darkRed,
        body: Center(child: CircularProgressIndicator(color: _gold)),
      );
    }

    return Scaffold(
      backgroundColor: _darkRed,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF173C32), Color(0xFF102A23), Color(0xFF0C211C)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                const Center(
                  child: Text(
                    'அமைப்புகள் / Settings',
                    style: TextStyle(
                      color: _gold,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Language Toggle
                _buildSectionCard(
                  title: 'மொழி / Language',
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _buildToggleChip(
                        label: 'தமிழ் (Tamil)',
                        isSelected: _language == 'tamil',
                        onTap: () async {
                          setState(() => _language = 'tamil');
                          await DaayakattaiStorageService.saveLanguage('tamil');
                        },
                      ),
                      const SizedBox(width: 12),
                      _buildToggleChip(
                        label: 'English',
                        isSelected: _language == 'english',
                        onTap: () async {
                          setState(() => _language = 'english');
                          await DaayakattaiStorageService.saveLanguage(
                              'english');
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Sound Toggle
                _buildSectionCard(
                  title: 'ஒலி / Sound',
                  child: SwitchListTile(
                    value: _soundEnabled,
                    onChanged: (val) async {
                      setState(() => _soundEnabled = val);
                      DaayakattaiAudioService.updatePreferences(
                          soundEnabled: val);
                      await DaayakattaiStorageService.setSoundEnabled(val);
                    },
                    title: const Text(
                      'ஒலி விளைவுகள் / Sound Effects',
                      style: TextStyle(color: _ivory, fontSize: 16),
                    ),
                    activeTrackColor: _gold,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const SizedBox(height: 16),

                // Voice Announcements Toggle
                _buildSectionCard(
                  title: 'குரல் அறிவிப்புகள் / Voice',
                  child: SwitchListTile(
                    value: _voiceEnabled,
                    onChanged: (val) async {
                      setState(() => _voiceEnabled = val);
                      DaayakattaiAudioService.updatePreferences(
                          voiceEnabled: val);
                      await DaayakattaiStorageService.setVoiceEnabled(val);
                    },
                    title: const Text(
                      'குரல் அறிவிப்புகள் / Voice Announcements',
                      style: TextStyle(color: _ivory, fontSize: 16),
                    ),
                    activeTrackColor: _gold,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const SizedBox(height: 16),

                // Credits
                _buildSectionCard(
                  title: 'பற்றி / About',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Traditional Tamil Heritage Board Game',
                        style: TextStyle(color: _ivory, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'தமிழ் பாரம்பரிய குடும்ப விளையாட்டு',
                        style: TextStyle(color: _ivory, fontSize: 16),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Daayakattai is an ancient board game from Tamil Nadu, '
                        'played for generations across families during festivals and gatherings.',
                        style: TextStyle(
                          color: _ivory.withValues(alpha: 0.7),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(Icons.info_outline,
                              color: _gold, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            'Version 1.0.0',
                            style: TextStyle(
                              color: _ivory.withValues(alpha: 0.5),
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _gold.withValues(alpha: 0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _gold,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          Material(type: MaterialType.transparency, child: child),
        ],
      ),
    );
  }

  Widget _buildToggleChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? _gold : const Color(0xFF214238),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? _gold : Colors.white24,
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? const Color(0xFF102A23) : Colors.white,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
