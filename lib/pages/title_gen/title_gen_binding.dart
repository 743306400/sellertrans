import 'package:get/get.dart';

import 'title_gen_controller.dart';

class TitleGenBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => TitleGenController());
  }
}
