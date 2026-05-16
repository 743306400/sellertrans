class HistoryItem {
  int? id;
  String sourceText;
  String translatedText;
  String sourceLang;
  String targetLang;
  String? matchedTerms;   // JSON: [3,15,42]
  String type;            // 'translate' | 'title_gen'
  String? createdAt;

  HistoryItem({
    this.id,
    required this.sourceText,
    required this.translatedText,
    this.sourceLang = 'zh',
    this.targetLang = 'en',
    this.matchedTerms,
    this.type = 'translate',
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'source_text': sourceText,
      'translated_text': translatedText,
      'source_lang': sourceLang,
      'target_lang': targetLang,
      'matched_terms': matchedTerms,
      'type': type,
      'created_at': createdAt ?? DateTime.now().toIso8601String(),
    };
  }

  factory HistoryItem.fromMap(Map<String, dynamic> map) {
    return HistoryItem(
      id: map['id'] as int?,
      sourceText: map['source_text'] as String,
      translatedText: map['translated_text'] as String,
      sourceLang: (map['source_lang'] as String?) ?? 'zh',
      targetLang: (map['target_lang'] as String?) ?? 'en',
      matchedTerms: map['matched_terms'] as String?,
      type: (map['type'] as String?) ?? 'translate',
      createdAt: map['created_at'] as String?,
    );
  }
}
