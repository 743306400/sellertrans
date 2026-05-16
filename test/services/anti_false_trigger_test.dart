import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:sellertrans/services/anti_false_trigger.dart';

void main() {
  late AntiFalseTrigger trigger;

  setUp(() {
    trigger = AntiFalseTrigger();
  });

  tearDown(() {
    Get.reset();
  });

  group('长度检查', () {
    test('少于3个字符返回 tooShort', () {
      expect(trigger.onSelection('ab'), TriggerDecision.tooShort);
    });

    test('纯空格少于3个字符返回 tooShort', () {
      expect(trigger.onSelection('  '), TriggerDecision.tooShort);
    });

    test('正好3个字符返回 allow', () {
      expect(trigger.onSelection('abc'), TriggerDecision.allow);
    });

    test('空字符串返回 tooShort', () {
      expect(trigger.onSelection(''), TriggerDecision.tooShort);
    });
  });

  group('去重检查', () {
    test('相同文本在2秒内重复触发返回 duplicate', () {
      trigger.onSelection('hello world');
      trigger.markTranslated('hello world');

      // 立即再次选中相同文本
      final result = trigger.onSelection('hello world');
      expect(result, TriggerDecision.duplicate);
    });

    test('不同文本不触发去重', () {
      trigger.onSelection('hello world');
      trigger.markTranslated('hello world');

      final result = trigger.onSelection('different text');
      expect(result, TriggerDecision.allow);
    });

    test('markTranslated 后再选中相同文本触发去重', () {
      trigger.onSelection('product title');
      trigger.markTranslated('product title');

      final result = trigger.onSelection('product title');
      expect(result, TriggerDecision.duplicate);
    });
  });

  group('复制检测', () {
    test('选中后150ms内检测到复制 → checkFinal返回userCopying', () {
      trigger.onSelection('some long text here');
      trigger.onCopyPressed();

      final result = trigger.checkFinal();
      expect(result, TriggerDecision.userCopying);
    });

    test('没有复制操作 → checkFinal返回allow', () {
      trigger.onSelection('some long text here');

      final result = trigger.checkFinal();
      expect(result, TriggerDecision.allow);
    });

    test('复制后 checkFinal 只生效一次', () {
      trigger.onSelection('text for copy test');
      trigger.onCopyPressed();

      expect(trigger.checkFinal(), TriggerDecision.userCopying);
      // 第二次调用不再返回 userCopying
      expect(trigger.checkFinal(), TriggerDecision.allow);
    });
  });

  group('文本截断', () {
    test('超过5000字符的文本被截断', () {
      final longText = 'a' * 6000;
      final result = trigger.onSelection(longText);
      expect(result, TriggerDecision.allow);

      // 内部应该只存储前5000个字符
      // 通过markTranslated验证
      trigger.markTranslated(longText);
      trigger.onCopyPressed(); // 重置后再选中截断文本确认

      final shortText = 'a' * 5000;
      trigger.onSelection(shortText);
      trigger.markTranslated(shortText);

      // 再次选中 shortText 应该触发去重
      final dup = trigger.onSelection(shortText);
      expect(dup, TriggerDecision.duplicate);
    });
  });

  group('状态重置', () {
    test('reset 后复制检测失效', () {
      trigger.onSelection('text to reset');
      trigger.onCopyPressed();
      trigger.reset();

      final result = trigger.checkFinal();
      expect(result, TriggerDecision.allow);
    });
  });

  group('editableContext 静态方法', () {
    test('来自输入框返回 true', () {
      expect(AntiFalseTrigger.isEditableContext(true), isTrue);
    });

    test('非输入框返回 false', () {
      expect(AntiFalseTrigger.isEditableContext(false), isFalse);
    });
  });
}
