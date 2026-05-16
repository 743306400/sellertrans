class Term {
  int? id;
  String sourceText;
  String targetText;
  String sourceLang;
  String targetLang;
  String? category;
  String source;           // 'builtin' | 'user'
  bool isEnabled;
  String? platforms;       // JSON: ["amazon","shopee"]
  String? notes;
  String? createdAt;
  String? updatedAt;

  Term({
    this.id,
    required this.sourceText,
    required this.targetText,
    this.sourceLang = 'zh',
    this.targetLang = 'en',
    this.category,
    this.source = 'user',
    this.isEnabled = true,
    this.platforms,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'source_text': sourceText,
      'target_text': targetText,
      'source_lang': sourceLang,
      'target_lang': targetLang,
      'category': category,
      'source': source,
      'is_enabled': isEnabled ? 1 : 0,
      'platforms': platforms,
      'notes': notes,
      'created_at': createdAt ?? DateTime.now().toIso8601String(),
      'updated_at': updatedAt ?? DateTime.now().toIso8601String(),
    };
  }

  factory Term.fromMap(Map<String, dynamic> map) {
    return Term(
      id: map['id'] as int?,
      sourceText: map['source_text'] as String,
      targetText: map['target_text'] as String,
      sourceLang: (map['source_lang'] as String?) ?? 'zh',
      targetLang: (map['target_lang'] as String?) ?? 'en',
      category: map['category'] as String?,
      source: (map['source'] as String?) ?? 'user',
      isEnabled: (map['is_enabled'] as int?) == 1,
      platforms: map['platforms'] as String?,
      notes: map['notes'] as String?,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory Term.fromJson(Map<String, dynamic> json) {
    return Term(
      sourceText: json['source_text'] as String,
      targetText: json['target_text'] as String,
      sourceLang: (json['source_lang'] as String?) ?? 'zh',
      targetLang: (json['target_lang'] as String?) ?? 'en',
      category: json['category'] as String?,
      source: (json['source'] as String?) ?? 'user',
      isEnabled: json['is_enabled'] as bool? ?? true,
      platforms: json['platforms'] as String?,
      notes: json['notes'] as String?,
    );
  }
}
