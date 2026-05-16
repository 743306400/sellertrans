import 'package:get/get.dart';

import 'popup_controller.dart';

class PopupBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => PopupController());
  }
}
