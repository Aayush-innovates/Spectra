import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/translation_history.dart';
import '../providers/ble_provider.dart';
import '../services/speech_service.dart';
import '../widgets/debug_panel.dart';

class TranslationScreen extends StatefulWidget {
  const TranslationScreen({super.key});

  @override
  State<TranslationScreen> createState() => _TranslationScreenState();
}

class _TranslationScreenState extends State<TranslationScreen>
    with SingleTickerProviderStateMixin {
  final SpeechService _speech = SpeechService();
  String _selectedLanguage = 'German';
  String _recognizedText = '';
  bool _isListening = false;
  final List<TranslationHistory> _history = [];

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.stop();
    _speech.initialize();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _speech.dispose();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stopListening();
      setState(() => _isListening = false);
      _pulseController.stop();
      _pulseController.reset();
    } else {
      setState(() {
        _isListening = true;
        _recognizedText = '';
      });
      _pulseController.repeat(reverse: true);

      await _speech.startListening(
        localeId: LanguageHelper.locale(_selectedLanguage),
        onResult: (text, isFinal) {
          if (!mounted) return;
          setState(() => _recognizedText = text);
          if (isFinal && text.isNotEmpty) {
            _sendTranslation(text);
          }
        },
      );
    }
  }

  Future<void> _sendTranslation(String text) async {
    final ble = context.read<BleProvider>();
    final langTag = LanguageHelper.bleTag(_selectedLanguage);
    await ble.sendTranslation(langTag, text);
    setState(() {
      _history.insert(
        0,
        TranslationHistory(
          originalText: text,
          targetLanguage: _selectedLanguage,
          timestamp: DateTime.now(),
        ),
      );
      _isListening = false;
    });
    _pulseController.stop();
    _pulseController.reset();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: const Color(0xFF0A0D1C),
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new,
                        color: Color(0xFF00E5FF), size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  title: const Text(
                    'Translation Mode',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Language selector
                        const Text(
                          'Target Language',
                          style: TextStyle(
                              color: Color(0xFF8891B4), fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1F35),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: const Color(0xFF00E5FF).withOpacity(0.4)),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedLanguage,
                              isExpanded: true,
                              dropdownColor: const Color(0xFF1A1F35),
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 15),
                              iconEnabledColor: const Color(0xFF00E5FF),
                              items: LanguageHelper.names
                                  .map((lang) => DropdownMenuItem(
                                        value: lang,
                                        child: Text(lang),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _selectedLanguage = v);
                                }
                              },
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Mic button
                        Center(
                          child: ScaleTransition(
                            scale: _isListening
                                ? _pulseAnimation
                                : const AlwaysStoppedAnimation(1.0),
                            child: GestureDetector(
                              onTap: _toggleListening,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: _isListening
                                        ? [
                                            Colors.redAccent,
                                            Colors.red.shade800
                                          ]
                                        : [
                                            const Color(0xFF00E5FF),
                                            const Color(0xFF0062FF),
                                          ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (_isListening
                                              ? Colors.redAccent
                                              : const Color(0xFF00E5FF))
                                          .withOpacity(0.45),
                                      blurRadius: 30,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  _isListening
                                      ? Icons.stop_rounded
                                      : Icons.mic,
                                  color: Colors.white,
                                  size: 48,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        Center(
                          child: Text(
                            _isListening
                                ? 'Listening… tap to stop'
                                : 'Tap to start listening',
                            style: const TextStyle(
                                color: Color(0xFF8891B4), fontSize: 13),
                          ),
                        ),

                        // Recognized text bubble
                        if (_recognizedText.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A1F35),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color:
                                      const Color(0xFF00E5FF).withOpacity(0.3)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Recognised',
                                    style: TextStyle(
                                        color: Color(0xFF8891B4),
                                        fontSize: 11)),
                                const SizedBox(height: 6),
                                Text(
                                  _recognizedText,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500),
                                ),
                                if (!_isListening) ...[
                                  const SizedBox(height: 12),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: ElevatedButton.icon(
                                      onPressed: () =>
                                          _sendTranslation(_recognizedText),
                                      icon: const Icon(Icons.send, size: 14),
                                      label: const Text('Send to Glasses'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF00E5FF),
                                        foregroundColor: Colors.black,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                        textStyle: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 32),

                        // History
                        if (_history.isNotEmpty) ...[
                          const Text(
                            'Translation History',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 12),
                          ..._history.map((h) => _HistoryCard(entry: h)),
                        ],

                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const DebugPanel(),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final TranslationHistory entry;
  const _HistoryCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F35),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF00E5FF).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.translate,
                color: Color(0xFF00E5FF), size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.originalText,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E5FF).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        entry.targetLanguage,
                        style: const TextStyle(
                            color: Color(0xFF00E5FF), fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat('HH:mm:ss').format(entry.timestamp),
                      style: const TextStyle(
                          color: Color(0xFF8891B4), fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
