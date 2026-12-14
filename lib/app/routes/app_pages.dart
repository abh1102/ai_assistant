import 'package:get/get.dart';

import '../../modules/assistant/views/assistant_view.dart';
import '../../modules/history/views/history_view.dart';
import '../../modules/comparison/views/ride_comparison_view.dart';
import '../../modules/settings/views/preferences_view.dart';
import '../../modules/settings/views/settings_views.dart';
import 'app_routes.dart';

class AppPages {
  static const initial = AppRoutes.assistant;

  static final pages = <GetPage<dynamic>>[
    GetPage(name: AppRoutes.assistant, page: () => const AssistantView()),
    GetPage(name: AppRoutes.preferences, page: () => const PreferencesView()),
    GetPage(
      name: AppRoutes.ridePreferences,
      page: () => const RidePreferencesView(),
    ),
    GetPage(
      name: AppRoutes.rideComparison,
      page: () => const RideComparisonView(),
    ),
    GetPage(name: AppRoutes.history, page: () => const HistoryView()),
    GetPage(name: AppRoutes.automation, page: () => const AutomationView()),
    GetPage(name: AppRoutes.integrations, page: () => const IntegrationsView()),
  ];
}
