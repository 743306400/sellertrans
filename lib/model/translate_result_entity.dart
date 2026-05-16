import 'term_entity.dart';

class TranslateResult {
  String translatedText;
  List<Term> matchedTerms;

  TranslateResult({
    required this.translatedText,
    this.matchedTerms = const [],
  });
}

class TitleGenResult {
  String planA;
  String planB;
  String planC;
  List<String> bulletPoints;

  TitleGenResult({
    required this.planA,
    required this.planB,
    required this.planC,
    required this.bulletPoints,
  });
}
