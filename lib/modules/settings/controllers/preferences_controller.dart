import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../models/user_preferences.dart';
import '../../../services/local_store.dart';

class PreferencesController extends GetxController {
  PreferencesController(this._store);

  final LocalStore _store;
  final isLoaded = false.obs;
  final isSaving = false.obs;
  final confirmationRequired = true.obs;
  final preferredProviders = <String>['uber', 'rapido', 'ola'].obs;
  UserPreferences current = const UserPreferences();

  final homeController = TextEditingController();
  final officeController = TextEditingController();
  final pickupController = TextEditingController();
  final budgetController = TextEditingController();
  final paymentLabelController = TextEditingController();
  final vehicleType = 'bike'.obs;
  late Future<void> _loading;

  @override
  void onInit() {
    super.onInit();
    _loading = load();
  }

  Future<void> ensureLoaded() => _loading;

  Future<void> load() async {
    current = await _store.loadPreferences();
    homeController.text = current.homeLocation;
    officeController.text = current.officeLocation;
    pickupController.text = current.defaultPickup;
    budgetController.text = current.maximumBudget;
    paymentLabelController.text = current.paymentMethodLabel;
    vehicleType.value = current.vehicleType;
    preferredProviders.assignAll(current.preferredProviders);
    confirmationRequired.value = current.confirmationRequired;
    isLoaded.value = true;
  }

  Future<void> save() async {
    isSaving.value = true;
    try {
      current = UserPreferences(
        homeLocation: homeController.text.trim(),
        officeLocation: officeController.text.trim(),
        defaultPickup: pickupController.text.trim(),
        vehicleType: vehicleType.value,
        preferredProviders: preferredProviders.toList(),
        maximumBudget: budgetController.text.trim(),
        paymentMethodLabel: paymentLabelController.text.trim(),
        confirmationRequired: true,
      );
      await _store.savePreferences(current);
      Get.snackbar(
        'Preferences saved',
        'Your preferences are stored on this device.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isSaving.value = false;
    }
  }

  void toggleProvider(String provider, bool selected) {
    if (selected) {
      if (!preferredProviders.contains(provider)) {
        preferredProviders.add(provider);
      }
    } else {
      preferredProviders.remove(provider);
    }
  }

  @override
  void onClose() {
    homeController.dispose();
    officeController.dispose();
    pickupController.dispose();
    budgetController.dispose();
    paymentLabelController.dispose();
    super.onClose();
  }
}
