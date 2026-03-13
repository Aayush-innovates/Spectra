import 'package:speech_to_text/speech_to_text.dart';

/// Wrapper around [SpeechToText] for easy use in the app.
class SpeechService {
  final SpeechToText _stt = SpeechToText();
  bool _isInitialized = false;

  bool get isListening => _stt.isListening;
  bool get isAvailable => _isInitialized;

  Future<bool> initialize() async {
    if (_isInitialized) return true;
    _isInitialized = await _stt.initialize(
      onError: (error) {
        print('STT Initialization Error: ${error.errorMsg}');
      },
      onStatus: (status) {
        print('STT Status: $status');
      },
    );
    return _isInitialized;
  }

  /// Starts listening for speech. Calls [onResult] with each recognized phrase.
  ///
  /// [localeId] can be a locale string like `'de-DE'` for German.
  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
    String? localeId,
  }) async {
    if (!_isInitialized) await initialize();
    if (!_isInitialized) return;

    await _stt.listen(
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      localeId: localeId,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 5), // Increased from 3s
      partialResults: true,
      cancelOnError: false,
    );
  }

  Future<void> stopListening() async {
    await _stt.stop();
  }

  Future<void> cancel() async {
    await _stt.cancel();
  }

  void dispose() {
    _stt.cancel();
  }
}

/// Maps UI-friendly language names to BLE command language strings and STT locales.
class LanguageHelper {
  static const Map<String, _LanguageInfo> languages = {
    'English': _LanguageInfo(bleTag: 'English', locale: 'en-US'),
    'German': _LanguageInfo(bleTag: 'German', locale: 'de-DE'),
    'Spanish': _LanguageInfo(bleTag: 'Spanish', locale: 'es-ES'),
    'French': _LanguageInfo(bleTag: 'French', locale: 'fr-FR'),
    'Hindi': _LanguageInfo(bleTag: 'Hindi', locale: 'hi-IN'),
    'Japanese': _LanguageInfo(bleTag: 'Japanese', locale: 'ja-JP'),
  };

  static List<String> get names => languages.keys.toList();

  static String bleTag(String name) =>
      languages[name]?.bleTag ?? name;

  static String? locale(String name) =>
      languages[name]?.locale;
}

class _LanguageInfo {
  final String bleTag;
  final String locale;
  const _LanguageInfo({required this.bleTag, required this.locale});
}
