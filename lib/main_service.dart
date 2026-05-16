import 'package:get/get.dart';

class MainService extends GetxService {
  /// 应用是否已初始化完成
  var isReady = false.obs;

  /// Pro 用户状态
  var isPro = false.obs;

  @override
  void onInit() {
    super.onInit();
    isReady.value = true;
  }

  /// 获取 Pro 状态（v1.0 通过本地激活码验证）
  Future<bool> checkProStatus() async {
    // TODO: v1.0 接入激活码验证
    return isPro.value;
  }
}
