import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_theme.dart';
import '../controllers/preferences_controller.dart';
import '../../../services/native_ride_service.dart';

class AutomationView extends StatelessWidget {
  const AutomationView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Automation Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: Get.back,
        ),
      ),
      body: const SwitchListTile(
        title: Text('Require confirmation before ride handoff'),
        subtitle: Text(
          'Ride handoff always requires confirmation to keep booking user-controlled.',
        ),
        value: true,
        onChanged: null,
      ),
    );
  }
}

class RidePreferencesView extends GetView<PreferencesController> {
  const RidePreferencesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride Preferences'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: Get.back,
        ),
      ),
      body: Obx(() {
        if (!controller.isLoaded.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _PreferenceField(
              label: 'Home location',
              hint: 'e.g. Sector 21, Gurugram',
              controller: controller.homeController,
            ),
            _PreferenceField(
              label: 'Office location',
              hint: 'e.g. Cyber City',
              controller: controller.officeController,
            ),
            _PreferenceField(
              label: 'Default pickup',
              hint: 'Saved label only; Uber handoff uses your current location',
              controller: controller.pickupController,
            ),
            const SizedBox(height: 8),
            const Text('Preferred vehicle'),
            const SizedBox(height: 6),
            Obx(
              () => DropdownButtonFormField<String>(
                value: controller.vehicleType.value,
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: Color(0xFF11182E),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'bike', child: Text('Bike')),
                  DropdownMenuItem(value: 'cab', child: Text('Cab')),
                  DropdownMenuItem(value: 'auto', child: Text('Auto')),
                ],
                onChanged: (value) {
                  if (value != null) controller.vehicleType.value = value;
                },
              ),
            ),
            const SizedBox(height: 16),
            const Text('Preferred providers'),
            const SizedBox(height: 6),
            Obx(
              () => Wrap(
                spacing: 8,
                children: [
                  for (final provider in ['uber', 'rapido', 'ola'])
                    FilterChip(
                      label: Text(
                        provider[0].toUpperCase() + provider.substring(1),
                      ),
                      selected: controller.preferredProviders.contains(
                        provider,
                      ),
                      onSelected: (selected) =>
                          controller.toggleProvider(provider, selected),
                    ),
                ],
              ),
            ),
            _PreferenceField(
              label: 'Maximum ride budget',
              hint: 'Saved locally; cannot be enforced without live fare data',
              controller: controller.budgetController,
              keyboardType: TextInputType.number,
            ),
            _PreferenceField(
              label: 'Payment method label',
              hint: 'Label only; never enter credentials or card details',
              controller: controller.paymentLabelController,
            ),
            const SizedBox(height: 4),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.verified_user_outlined, color: AppTheme.cyan),
              title: Text('Ride handoff confirmation is always required'),
              subtitle: Text(
                'AIRA never places or pays for a ride automatically.',
              ),
            ),
            const SizedBox(height: 12),
            Obx(
              () => FilledButton.icon(
                onPressed: controller.isSaving.value ? null : controller.save,
                icon: controller.isSaving.value
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Save preferences'),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _PreferenceField extends StatelessWidget {
  const _PreferenceField({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: const Color(0xFF11182E),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}

class IntegrationsView extends StatelessWidget {
  const IntegrationsView({super.key});

  static final NativeRideService _nativeRideService = NativeRideService();
  static const _providers = <String, String>{
    'uber': 'Uber',
    'rapido': 'Rapido',
    'ola': 'Ola',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Integrations'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: Get.back,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Provider support',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          for (final provider in _providers.entries)
            FutureBuilder<bool>(
              future: _nativeRideService.isProviderAvailable(provider.key),
              builder: (context, snapshot) => ListTile(
                leading: Icon(
                  provider.key == 'rapido'
                      ? Icons.two_wheeler_rounded
                      : Icons.local_taxi_rounded,
                ),
                title: Text(provider.value),
                subtitle: Text(
                  snapshot.hasError
                      ? 'Availability check failed'
                      : snapshot.connectionState != ConnectionState.done
                      ? 'Checking installed app...'
                      : snapshot.data == true
                      ? provider.key == 'uber'
                            ? 'Destination handoff available; no live quotes'
                            : 'App launch available; enter trip manually; no live quotes'
                      : 'App not detected; no live quotes configured',
                ),
                trailing: const Icon(Icons.open_in_new_rounded),
                onTap: snapshot.data == true
                    ? () async {
                        try {
                          await _nativeRideService.openProviderApp(
                            provider.key,
                          );
                        } on PlatformException catch (error) {
                          Get.snackbar(
                            'Could not open ${provider.value}',
                            error.message ?? error.code,
                            snackPosition: SnackPosition.BOTTOM,
                          );
                        }
                      }
                    : null,
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'AIRA only enables provider capabilities backed by a verified integration. It never estimates or fabricates live prices.',
            style: TextStyle(color: Color(0xFFAAB3CC), height: 1.4),
          ),
        ],
      ),
    );
  }
}
