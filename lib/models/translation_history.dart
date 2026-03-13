/// Represents a single entry in the translation history list.
class TranslationHistory {
  final String originalText;
  final String targetLanguage;
  final DateTime timestamp;

  const TranslationHistory({
    required this.originalText,
    required this.targetLanguage,
    required this.timestamp,
  });
}
