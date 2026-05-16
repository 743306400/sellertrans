import 'package:get/get.dart';

import '../../model/history_entity.dart';
import '../../services/history_service.dart';

class HistoryController extends GetxController {
  final service = HistoryService.to;

  List<HistoryItem> get items => service.items;

  Future<void> clearHistory() async {
    await service.clear();
  }
}
