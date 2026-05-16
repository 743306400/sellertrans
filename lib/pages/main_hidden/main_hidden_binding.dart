import 'package:get/get.dart';

import 'main_hidden_controller.dart';

class MainHiddenBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => MainHiddenController());
  }
}
