import 'package:get/get.dart';
import '../modules/auth/auth_controller.dart';
import '../modules/auth/auth_setup/auth_setup_view.dart';
import '../modules/auth/lock_screen/lock_screen_view.dart';
import '../modules/home/home_binding.dart';
import '../modules/home/home_view.dart';
import '../modules/mapping_maker/mapping_maker_binding.dart';
import '../modules/mapping_maker/mapping_maker_view.dart';
import '../modules/text_generator/text_generator_binding.dart';
import '../modules/text_generator/text_generator_view.dart';

// ignore_for_file: constant_identifier_names

part 'app_routes.dart';

/// GetX Pages configuration
class AppPages {
  AppPages._();

  static const INITIAL = Routes.AUTH_SETUP;

  static final routes = [
    GetPage(
      name: _Paths.AUTH_SETUP,
      page: () => const AuthSetupView(),
      binding: BindingsBuilder(() {
        Get.put(AuthController());
      }),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: _Paths.LOCK_SCREEN,
      page: () => const LockScreenView(),
      binding: BindingsBuilder(() {
        Get.put(AuthController());
      }),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: _Paths.HOME,
      page: () => const HomeView(),
      binding: HomeBinding(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: _Paths.MAPPING_MAKER,
      page: () => const MappingMakerView(),
      binding: MappingMakerBinding(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: _Paths.TEXT_GENERATOR,
      page: () => const TextGeneratorView(),
      binding: TextGeneratorBinding(),
      transition: Transition.noTransition,
    ),
  ];
}
