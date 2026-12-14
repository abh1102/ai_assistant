import 'package:get/get.dart';

import '../../modules/assistant/controllers/assistant_controller.dart';
import '../../modules/settings/controllers/preferences_controller.dart';
import '../../services/local_store.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(LocalStore(), permanent: true);
    Get.put(PreferencesController(Get.find<LocalStore>()), permanent: true);
    Get.put(AssistantController(), permanent: true);
  }
}
