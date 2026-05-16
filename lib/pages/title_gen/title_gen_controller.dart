import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/title_gen_service.dart';
import '../../utils/constants.dart';

class TitleGenController extends GetxController {
  var descriptionController = TextEditingController();

  var selectedPlatform = PlatformType.amazon.obs;
  var selectedMarket = MarketType.us.obs;
  var selectedStyle = '正式'.obs;

  var isGenerating = false.obs;
  var result = Rxn<TitleGenResult>();
  var errorMessage = Rxn<String>();

  @override
  void onInit() {
    final args = Get.arguments;
    if (args is Map<String, dynamic> && args['sourceText'] != null) {
      descriptionController.text = args['sourceText'] as String;
    }
    super.onInit();
  }

  Future<void> generate() async {
    final desc = descriptionController.text.trim();
    if (desc.isEmpty) {
      errorMessage.value = 'please_input_text'.tr;
      return;
    }

    isGenerating.value = true;
    errorMessage.value = null;
    result.value = null;

    try {
      final r = await TitleGenService.to.generate(
        description: desc,
        platform: selectedPlatform.value,
        market: selectedMarket.value,
        style: selectedStyle.value,
      );
      result.value = r;
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isGenerating.value = false;
    }
  }

  @override
  void onClose() {
    descriptionController.dispose();
    super.onClose();
  }
}
