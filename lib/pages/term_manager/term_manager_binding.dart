import 'package:get/get.dart';

import 'term_manager_controller.dart';

class TermManagerBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => TermManagerController());
  }
}
