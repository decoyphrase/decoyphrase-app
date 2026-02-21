import 'package:get/get.dart';
import 'mapping_maker_controller.dart';

class MappingMakerBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MappingMakerController>(() => MappingMakerController());
  }
}
