import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:sellertrans/services/term_engine.dart';
import 'package:sellertrans/model/term_entity.dart';

Term _makeTerm({
  required String source,
  required String target,
  String src = 'builtin',
  int? id,
}) {
  return Term(
    id: id ?? source.hashCode,
    sourceText: source,
    targetText: target,
    source: src,
    isEnabled: true,
    createdAt: DateTime.now().toIso8601String(),
    updatedAt: DateTime.now().toIso8601String(),
  );
}

void main() {
  late TermEngine engine;

  setUp(() {
    // 直接实例化，不通过 Get.put，避免 onInit → loadTerms → DatabaseService
    engine = TermEngine();
  });

  tearDown(() {
    Get.reset();
  });

  group('preprocess - 无匹配', () {
    test('空术语库返回原文', () {
      engine.setTermsForTest([]);
      final result = engine.preprocess('包邮免费送货');

      expect(result.text, '包邮免费送货');
      expect(result.matches, isEmpty);
    });

    test('术语库有词但不匹配', () {
      engine.setTermsForTest([
        _makeTerm(source: '清仓', target: 'Clearance sale'),
        _makeTerm(source: '爆款', target: 'Best seller'),
      ]);
      final result = engine.preprocess('这是一件好商品');

      expect(result.text, '这是一件好商品');
      expect(result.matches, isEmpty);
    });
  });

  group('preprocess - 单个匹配', () {
    test('内置术语精确匹配', () {
      engine.setTermsForTest([
        _makeTerm(source: '包邮', target: 'Free shipping'),
      ]);
      final result = engine.preprocess('这件商品包邮');

      expect(result.text, '这件商品{term_0}');
      expect(result.matches.length, 1);
      expect(result.matches[0].term.sourceText, '包邮');
      expect(result.matches[0].term.targetText, 'Free shipping');
      expect(result.matches[0].placeholder, '{term_0}');
    });

    test('用户术语精确匹配', () {
      engine.setTermsForTest([
        _makeTerm(
            source: '加购', target: 'Add to cart', src: 'user'),
      ]);
      final result = engine.preprocess('请加购此商品');

      expect(result.text, '请{term_0}此商品');
      expect(result.matches.length, 1);
      expect(result.matches[0].term.source, 'user');
    });
  });

  group('preprocess - 多个匹配', () {
    test('多个非重叠术语全部匹配', () {
      engine.setTermsForTest([
        _makeTerm(source: '包邮', target: 'Free shipping'),
        _makeTerm(source: '现货', target: 'In stock'),
      ]);
      final result = engine.preprocess('此商品现货，全国包邮');

      // 占位符已替换原文，检查匹配数量
      expect(result.matches.length, 2);
      // 还原后语义正确
      final restored = engine.restore(result.text, result.matches);
      expect(restored, contains('In stock'));
      expect(restored, contains('Free shipping'));
    });

    test('每出现一次都独立匹配', () {
      engine.setTermsForTest([
        _makeTerm(source: '包邮', target: 'Free shipping'),
      ]);
      final result = engine.preprocess('包邮商品，全部包邮');

      // "包邮" 出现两次，从右往左替换: 右边→{term_0}, 左边→{term_1}
      expect(result.text, '{term_1}商品，全部{term_0}');
      expect(result.matches.length, 2);
    });
  });

  group('preprocess - 优先级', () {
    test('用户术语优先于内置术语(重叠时)', () {
      engine.setTermsForTest([
        _makeTerm(
            source: '好评返现',
            target: 'Cashback for review',
            src: 'builtin'),
        _makeTerm(
            source: '好评返现',
            target: 'Incentivized review',
            src: 'user'),
      ]);
      final result = engine.preprocess('我们提供好评返现服务');

      // 用户术语优先级更高 → targetText 是用户版的
      final matched = result.matches.where((m) => m.term.sourceText == '好评返现');
      expect(matched.length, 1);
      expect(matched.first.term.targetText, 'Incentivized review');
    });

    test('长术语优先于短术语(重叠时)', () {
      engine.setTermsForTest([
        _makeTerm(source: '跨境', target: 'Cross border'),
        _makeTerm(source: '跨境物流', target: 'International shipping'),
      ]);
      final result = engine.preprocess('我们提供跨境物流服务');

      // "跨境物流" 更长，应优先匹配
      expect(result.text, '我们提供{term_0}服务');
      expect(result.matches.length, 1);
      expect(result.matches[0].term.sourceText, '跨境物流');
    });

    test('用户短术语与内置长术语重叠 → 用户优先', () {
      engine.setTermsForTest([
        _makeTerm(
            source: '七天无理由',
            target: '7-day unconditional return',
            src: 'builtin'),
        _makeTerm(
            source: '七天无理由退货',
            target: '7-day free return',
            src: 'user'),
      ]);
      final result = engine.preprocess('支持七天无理由退货政策');

      // 用户术语优先,即使也有内置匹配
      final matched = result.matches.where((m) => m.term.sourceText.contains('七天'));
      expect(matched.length, 1);
      expect(matched.first.term.source, 'user');
    });
  });

  group('restore - 占位符还原', () {
    test('单个占位符还原', () {
      final matches = [
        TermMatch(
          term: _makeTerm(source: '包邮', target: 'Free shipping'),
          placeholder: '{term_0}',
        ),
      ];
      final result = engine.restore('此商品{term_0}', matches);

      expect(result, '此商品Free shipping');
    });

    test('多个占位符还原', () {
      final matches = [
        TermMatch(
          term: _makeTerm(source: '包邮', target: 'Free shipping'),
          placeholder: '{term_0}',
        ),
        TermMatch(
          term: _makeTerm(source: '现货', target: 'In stock'),
          placeholder: '{term_1}',
        ),
      ];
      final result = engine.restore('{term_0}{term_1}', matches);

      expect(result, 'Free shippingIn stock');
    });

    test('无匹配的占位符保持不变', () {
      final result = engine.restore('hello {unknown} world', []);
      expect(result, 'hello {unknown} world');
    });
  });

  group('preprocess + restore 往返', () {
    test('完整往返：原文 → 预处理 → 还原 → 回到原文含义', () {
      engine.setTermsForTest([
        _makeTerm(
            source: '七天无理由',
            target: '7-day return policy',
            src: 'builtin'),
        _makeTerm(
            source: '包邮', target: 'Free shipping', src: 'builtin'),
        _makeTerm(
            source: '加购', target: 'Add to cart', src: 'user'),
      ]);

      final text = '本商品支持七天无理由退货，全国包邮，点击加购';
      final preprocessed = engine.preprocess(text);

      // 应该有3个匹配
      expect(preprocessed.matches.length, 3);

      // 还原
      final restored = engine.restore(preprocessed.text, preprocessed.matches);

      expect(restored, contains('7-day return policy'));
      expect(restored, contains('Free shipping'));
      expect(restored, contains('Add to cart'));
      // 确保占位符全部被替换
      expect(restored, isNot(contains('{term_')));
    });
  });

  group('边界情况', () {
    test('术语在文本开头', () {
      engine.setTermsForTest([
        _makeTerm(source: '包邮', target: 'Free shipping'),
      ]);
      final result = engine.preprocess('包邮商品推荐');

      expect(result.text, '{term_0}商品推荐');
    });

    test('术语在文本结尾', () {
      engine.setTermsForTest([
        _makeTerm(source: '包邮', target: 'Free shipping'),
      ]);
      final result = engine.preprocess('此商品包邮');

      expect(result.text, '此商品{term_0}');
    });

    test('特殊字符包围的术语', () {
      engine.setTermsForTest([
        _makeTerm(source: '清仓', target: 'Clearance sale'),
      ]);
      final result = engine.preprocess('【清仓】大甩卖！');

      expect(result.text, '【{term_0}】大甩卖！');
    });

    test('相邻术语', () {
      engine.setTermsForTest([
        _makeTerm(source: '包邮', target: 'Free shipping'),
        _makeTerm(source: '现货', target: 'In stock'),
      ]);
      final result = engine.preprocess('现货包邮');

      // 从右往左替换: 右边"包邮"→{term_0}, 左边"现货"→{term_1}
      expect(result.text, '{term_1}{term_0}');
      expect(result.matches.length, 2);
    });
  });
}
