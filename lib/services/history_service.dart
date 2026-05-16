import 'package:get/get.dart';

import '../model/history_entity.dart';
import 'database_service.dart';

class HistoryService extends GetxService {
  static HistoryService get to => Get.find();

  final RxList<HistoryItem> items = RxList<HistoryItem>();

  @override
  void onInit() {
    loadHistory();
    super.onInit();
  }

  Future<void> loadHistory() async {
    final db = DatabaseService.to.db;
    final rows = await db.query(
      'translation_history',
      orderBy: 'created_at DESC',
      limit: 50,
    );
    items.assignAll(rows.map((r) => HistoryItem.fromMap(r)));
  }

  Future<void> add(HistoryItem item) async {
    final db = DatabaseService.to.db;
    item.createdAt = DateTime.now().toIso8601String();
    await db.insert('translation_history', item.toMap());
    await loadHistory();
  }

  Future<void> clear() async {
    final db = DatabaseService.to.db;
    await db.delete('translation_history');
    items.clear();
  }
}
