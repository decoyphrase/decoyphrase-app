import 'package:get/get.dart';
import 'text_generator_controller.dart';

class TextGeneratorBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TextGeneratorController>(() => TextGeneratorController());
  }
}
