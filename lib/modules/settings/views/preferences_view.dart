import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';

class PreferencesView extends StatelessWidget {
  const PreferencesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: Get.back,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsTile(
            icon: Icons.person_outline_rounded,
            title: 'Preferences',
            subtitle: 'Locations, vehicle type and ride preferences',
            onTap: () => Get.toNamed(AppRoutes.ridePreferences),
          ),
          _SettingsTile(
            icon: Icons.smart_toy_outlined,
            title: 'Automation',
            subtitle: 'Confirmation and task behavior',
            onTap: () => Get.toNamed(AppRoutes.automation),
          ),
          _SettingsTile(
            icon: Icons.apps_rounded,
            title: 'App integrations',
            subtitle: 'Uber, Rapido and Ola availability',
            onTap: () => Get.toNamed(AppRoutes.integrations),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF11182E),
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFF1D2744),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF67D4FF)),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
