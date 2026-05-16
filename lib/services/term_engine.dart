import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../log/log_manager.dart';
import '../model/term_entity.dart';
import 'database_service.dart';

/// 术语匹配结果
class TermMatch {
  final Term term;
  final String placeholder;

  TermMatch({required this.term, required this.placeholder});
}

class TermEngine extends GetxService {
  static TermEngine get to => Get.find();

  /// 所有已加载术语（内存缓存）
  final List<Term> _allTerms = <Term>[];
  List<Term> get allTerms => List.unmodifiable(_allTerms);

  /// 用户术语（用于快速查询）
  final RxList<Term> userTerms = RxList<Term>();

  @override
  void onInit() {
    loadTerms();
    super.onInit();
  }

  /// 从数据库加载所有启用的术语到内存
  Future<void> loadTerms() async {
    final db = DatabaseService.to.db;
    final rows = await db.query('terms', where: 'is_enabled = 1');
    _allTerms.clear();
    _allTerms.addAll(rows.map((r) => Term.fromMap(r)));
    userTerms.assignAll(_allTerms.where((t) => t.source == 'user'));
    LogManager.info('Terms loaded: ${_allTerms.length} total, ${userTerms.length} user');
  }

  /// 测试用：直接注入术语列表，绕过数据库
  @visibleForTesting
  void setTermsForTest(List<Term> terms) {
    _allTerms.clear();
    _allTerms.addAll(terms);
    userTerms.assignAll(_allTerms.where((t) => t.source == 'user'));
  }

  /// 核心：在文本中匹配术语，返回替换后的文本 + 匹配列表
  TermMatchResult preprocess(String text) {
    final matches = <_MatchItem>[];

    for (final term in _allTerms) {
      int idx = 0;
      while (idx < text.length) {
        idx = text.indexOf(term.sourceText, idx);
        if (idx == -1) break;
        matches.add(_MatchItem(
          term: term,
          start: idx,
          end: idx + term.sourceText.length,
        ));
        idx++;
      }
    }

    if (matches.isEmpty) {
      return TermMatchResult(text: text, matches: []);
    }

    // 优先级排序：source 升序(user=0, builtin=1), 长度降序, 位置升序
    matches.sort((a, b) {
      final aPriority = a.term.source == 'user' ? 0 : 1;
      final bPriority = b.term.source == 'user' ? 0 : 1;
      if (aPriority != bPriority) return aPriority.compareTo(bPriority);
      final lenDiff = b.term.sourceText.length - a.term.sourceText.length;
      if (lenDiff != 0) return lenDiff;
      return a.start.compareTo(b.start);
    });

    // 贪心选取不重叠的匹配
    final selected = <_MatchItem>[];
    final used = <int>{};
    for (final m in matches) {
      final range = Set<int>.from(Iterable.generate(m.end - m.start, (i) => m.start + i));
      if (used.intersection(range).isNotEmpty) continue;
      selected.add(m);
      used.addAll(range);
    }

    // 按位置降序替换（避免偏移问题）
    selected.sort((a, b) => b.start.compareTo(a.start));
    final resultMatches = <TermMatch>[];
    var replacement = text;

    for (var i = 0; i < selected.length; i++) {
      final m = selected[i];
      final placeholder = '{term_$i}';
      replacement = replacement.replaceRange(m.start, m.end, placeholder);
      resultMatches.insert(
        0,
        TermMatch(term: m.term, placeholder: placeholder),
      );
    }

    return TermMatchResult(text: replacement, matches: resultMatches);
  }

  /// 还原占位符
  String restore(String text, List<TermMatch> matches) {
    var result = text;
    for (final m in matches) {
      result = result.replaceAll(m.placeholder, m.term.targetText);
    }
    return result;
  }

  // ── 用户术语 CRUD ──

  Future<void> addTerm(Term term) async {
    final db = DatabaseService.to.db;
    final now = DateTime.now().toIso8601String();
    term.source = 'user';
    term.createdAt = now;
    term.updatedAt = now;
    final id = await db.insert('terms', term.toMap());
    term.id = id;
    _allTerms.add(term);
    userTerms.add(term);
  }

  Future<void> updateTerm(Term term) async {
    final db = DatabaseService.to.db;
    term.updatedAt = DateTime.now().toIso8601String();
    await db.update('terms', term.toMap(), where: 'id = ?', whereArgs: [term.id]);

    final idx = _allTerms.indexWhere((t) => t.id == term.id);
    if (idx != -1) {
      _allTerms[idx] = term;
    }
    final uIdx = userTerms.indexWhere((t) => t.id == term.id);
    if (term.isEnabled) {
      if (uIdx == -1) {
        userTerms.add(term);
      } else {
        userTerms[uIdx] = term;
      }
    } else {
      if (uIdx != -1) {
        userTerms.removeAt(uIdx);
      }
    }
  }

  Future<void> deleteTerm(int id) async {
    final db = DatabaseService.to.db;
    await db.delete('terms', where: 'id = ?', whereArgs: [id]);
    _allTerms.removeWhere((t) => t.id == id);
    userTerms.removeWhere((t) => t.id == id);
  }

  /// 导入术语（批量），返回导入数量
  Future<int> importTerms(List<Term> terms) async {
    final db = DatabaseService.to.db;
    final now = DateTime.now().toIso8601String();
    var count = 0;
    for (final term in terms) {
      term.source = 'user';
      term.createdAt = now;
      term.updatedAt = now;
      final map = term.toMap();
      await db.rawInsert(
        'INSERT OR REPLACE INTO terms (id, source_text, target_text, source_lang, '
        'target_lang, category, source, is_enabled, platforms, notes, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          map['id'], map['source_text'], map['target_text'], map['source_lang'],
          map['target_lang'], map['category'], map['source'], map['is_enabled'],
          map['platforms'], map['notes'], map['created_at'], map['updated_at'],
        ],
      );
      count++;
    }
    await loadTerms();
    return count;
  }

  /// 导出用户术语
  List<Term> exportTerms() {
    return _allTerms.where((t) => t.source == 'user').toList();
  }

  /// 搜索术语
  List<Term> search(String keyword) {
    final kw = keyword.toLowerCase();
    return _allTerms.where((t) {
      return t.sourceText.toLowerCase().contains(kw) ||
          t.targetText.toLowerCase().contains(kw);
    }).toList();
  }
}

/// 内部匹配项
class _MatchItem {
  final Term term;
  final int start;
  final int end;

  _MatchItem({required this.term, required this.start, required this.end});
}

/// 预处理结果：替换后的文本 + 匹配的术语列表
class TermMatchResult {
  final String text;
  final List<TermMatch> matches;

  TermMatchResult({required this.text, required this.matches});
}
