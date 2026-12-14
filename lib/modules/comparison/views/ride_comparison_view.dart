import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_theme.dart';
import '../../../engine/fare_comparison_engine.dart';
import '../../../engine/task_orchestrator.dart';
import '../../../models/assistant_command.dart';
import '../../../models/automation_task.dart';
import '../../../models/coordinates.dart';
import '../../../models/ride_option.dart';
import '../../../services/location_service.dart';
import '../../../services/native_ride_service.dart';
import '../../assistant/controllers/assistant_controller.dart';

class RideComparisonView extends StatefulWidget {
  const RideComparisonView({super.key});

  @override
  State<RideComparisonView> createState() => _RideComparisonViewState();
}

class _RideComparisonViewState extends State<RideComparisonView> {
  static const _providers = <String, String>{
    'uber': 'Uber',
    'rapido': 'Rapido',
    'ola': 'Ola',
  };

  final TaskOrchestrator _taskOrchestrator = TaskOrchestrator(
    NativeRideService(),
  );
  final LocationService _locationService = LocationService();
  final FareComparisonEngine _comparisonEngine = FareComparisonEngine();
  final Map<String, TextEditingController> _fareControllers = {};
  final Map<String, TextEditingController> _currencyControllers = {};
  final Map<String, TextEditingController> _etaControllers = {};
  final Map<String, Future<bool>> _providerAvailability = {};
  final Map<String, RideOption> _fareOptions = {};
  final _pickupLatitudeController = TextEditingController();
  final _pickupLongitudeController = TextEditingController();
  final _destinationLatitudeController = TextEditingController();
  final _destinationLongitudeController = TextEditingController();

  late AutomationTask _task;
  TripCoordinates? _tripCoordinates;
  String? _coordinateError;
  String? _coordinateInputError;
  String? _fareInputError;
  bool _resolvingCoordinates = false;

  AssistantCommand get _command => Get.arguments as AssistantCommand;

  String get _vehicleCategory => _command.vehicleType?.name ?? 'bike';

  @override
  void initState() {
    super.initState();
    _task = AutomationTask(
      destination: _command.destination ?? '',
      vehicleType: _command.vehicleType,
    );
    for (final provider in _providers.keys) {
      _providerAvailability[provider] = _taskOrchestrator.isProviderAvailable(
        provider,
      );
      _fareControllers[provider] = TextEditingController();
      _currencyControllers[provider] = TextEditingController(text: 'INR');
      _etaControllers[provider] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final controller in _fareControllers.values) {
      controller.dispose();
    }
    for (final controller in _currencyControllers.values) {
      controller.dispose();
    }
    for (final controller in _etaControllers.values) {
      controller.dispose();
    }
    _pickupLatitudeController.dispose();
    _pickupLongitudeController.dispose();
    _destinationLatitudeController.dispose();
    _destinationLongitudeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final command = _command;
    final destination = command.destination ?? 'Destination not specified';
    final vehicle = switch (command.vehicleType) {
      VehicleType.bike => 'Bike',
      VehicleType.cab => 'Cab',
      VehicleType.auto => 'Auto',
      null => 'Preferred vehicle',
    };
    final ranked = _rankedFares();
    final fastest = _tripCoordinates == null
        ? const <RideOption>[]
        : _comparisonEngine.rankPickupTimes(
            _fareOptions.values,
            vehicleCategory: _vehicleCategory,
          );
    final commonCurrency = _commonCurrency();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride comparison'),
        leading: IconButton(
          tooltip: 'Back to chat',
          onPressed: Get.back,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(vehicle, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(
            'Destination: $destination',
            style: const TextStyle(color: Color(0xFFAAB3CC)),
          ),
          const SizedBox(height: 6),
          Text(
            'Task state: ${_task.state.name}',
            style: const TextStyle(color: AppTheme.cyan),
          ),
          const SizedBox(height: 14),
          const _InformationCard(
            title: 'Automatic provider quotes are not connected',
            message:
                'No authorized quote credentials are configured. Open each installed provider, use the same pickup, destination and vehicle category, then enter the fare and pickup ETA shown there. AIRA labels these as user-entered and never fabricates results.',
          ),
          const SizedBox(height: 12),
          _coordinatesCard(),
          const SizedBox(height: 16),
          const Text(
            'Providers',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final entry in _providers.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ProviderFareCard(
                providerId: entry.key,
                providerName: entry.value,
                vehicleCategory: vehicle,
                availability: _providerAvailability[entry.key]!,
                fareController: _fareControllers[entry.key]!,
                currencyController: _currencyControllers[entry.key]!,
                etaController: _etaControllers[entry.key]!,
                option: _fareOptions[entry.key],
                errorMessage: _fareInputError,
                onOpenApp: () => _openProvider(entry.key),
                onSaveFare: () => _saveFare(entry.key),
                onUnavailable: () => _markUnavailable(entry.key),
              ),
            ),
          const SizedBox(height: 8),
          if (_coordinateError != null)
            _InlineError(message: _coordinateError!),
          if (_coordinateInputError != null)
            _InlineError(message: _coordinateInputError!),
          if (_tripCoordinates == null)
            const _InlineError(
              message:
                  'Resolve or enter both pickup and destination coordinates before comparing prices. This ensures you are comparing the same trip.',
            ),
          if (_fareOptions.isNotEmpty) ...[
            const SizedBox(height: 12),
            _comparisonResults(ranked, fastest, commonCurrency),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _refreshComparison,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Refresh comparison'),
          ),
          const SizedBox(height: 8),
          const Text(
            'AIRA does not receive fares from Uber, Rapido, or Ola. Uber’s supported link passes the destination only; Rapido and Ola are opened generically and require you to enter the trip in their apps. No booking is placed by this screen.',
            style: TextStyle(color: Color(0xFFAAB3CC), height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _coordinatesCard() {
    return Card(
      color: const Color(0xFF11182E),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Trip coordinates',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            if (_tripCoordinates != null) ...[
              Text(
                'Pickup: ${_tripCoordinates!.pickup.formatted}',
                style: const TextStyle(color: Color(0xFFAAB3CC)),
              ),
              Text(
                'Destination: ${_tripCoordinates!.destination.formatted}',
                style: const TextStyle(color: Color(0xFFAAB3CC)),
              ),
            ] else
              const Text(
                'Location permission is requested only when you resolve coordinates.',
                style: TextStyle(color: Color(0xFFAAB3CC)),
              ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _resolvingCoordinates ? null : _resolveCoordinates,
              icon: _resolvingCoordinates
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded),
              label: const Text('Use current pickup and resolve destination'),
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Enter or adjust coordinates manually'),
              children: [
                _CoordinateFields(
                  pickupLatitude: _pickupLatitudeController,
                  pickupLongitude: _pickupLongitudeController,
                  destinationLatitude: _destinationLatitudeController,
                  destinationLongitude: _destinationLongitudeController,
                  onSave: _saveCoordinates,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _comparisonResults(
    List<RideOption> ranked,
    List<RideOption> fastest,
    String? commonCurrency,
  ) {
    final entries = _fareOptions.values
        .where((option) => option.available && option.fare != null)
        .toList();
    return Card(
      color: const Color(0xFF151D35),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Entered results',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (_tripCoordinates == null)
              const Text(
                'Results are not ranked until pickup and destination coordinates are set.',
                style: TextStyle(color: Color(0xFFFFD18A)),
              )
            else if (commonCurrency == null && entries.length > 1)
              const Text(
                'Prices use different currencies. Convert them to the same currency before ranking.',
                style: TextStyle(color: Color(0xFFFFD18A)),
              )
            else if (ranked.isNotEmpty)
              Text(
                'Cheapest entered fare: ${_providers[ranked.first.provider]} — ${ranked.first.currency} ${ranked.first.fare!.toStringAsFixed(2)}',
                style: const TextStyle(color: Color(0xFF77E0B0)),
              )
            else
              const Text(
                'No comparable fare has been entered yet.',
                style: TextStyle(color: Color(0xFFAAB3CC)),
              ),
            if (fastest.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Fastest entered pickup ETA: ${_providers[fastest.first.provider]} — ${fastest.first.estimatedPickupMinutes} min',
                style: const TextStyle(color: Color(0xFFAAB3CC)),
              ),
            ],
            const SizedBox(height: 10),
            for (final option in entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${_providers[option.provider]}: ${option.currency} ${option.fare!.toStringAsFixed(2)}',
                ),
                subtitle: Text(
                  'Manual entry · ${_formatTime(option.lastUpdatedAt)}'
                  '${option.estimatedPickupMinutes == null ? '' : ' · ETA ${option.estimatedPickupMinutes} min'}',
                ),
                trailing: OutlinedButton(
                  onPressed: () => _selectProvider(option.provider),
                  child: const Text('Select'),
                ),
              ),
            const SizedBox(height: 8),
            if (ranked.isNotEmpty)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _selectProvider(ranked.first.provider),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: Text(
                    'Select cheapest: ${_providers[ranked.first.provider]}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String? _commonCurrency() {
    final currencies = _fareOptions.values
        .where((option) => option.hasComparableFare)
        .map((option) => option.currency!.toUpperCase())
        .toSet();
    if (currencies.length == 1) return currencies.single;
    return null;
  }

  List<RideOption> _rankedFares() {
    if (_tripCoordinates == null) return const [];
    final currency = _commonCurrency();
    if (currency == null) return const [];
    return _comparisonEngine.rankReliableFares(
      _fareOptions.values,
      vehicleCategory: _vehicleCategory,
      currency: currency,
    );
  }

  Future<void> _resolveCoordinates() async {
    setState(() {
      _resolvingCoordinates = true;
      _coordinateError = null;
    });
    try {
      final coordinates = await _locationService.resolveTrip(
        _command.destination!,
      );
      if (!mounted) return;
      setState(() {
        _tripCoordinates = coordinates;
        _pickupLatitudeController.text = coordinates.pickup.latitude.toString();
        _pickupLongitudeController.text = coordinates.pickup.longitude
            .toString();
        _destinationLatitudeController.text = coordinates.destination.latitude
            .toString();
        _destinationLongitudeController.text = coordinates.destination.longitude
            .toString();
      });
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _coordinateError = error.toString();
        });
      }
    } finally {
      if (mounted) setState(() => _resolvingCoordinates = false);
    }
  }

  void _saveCoordinates() {
    final pickup = _parseCoordinates(
      _pickupLatitudeController.text,
      _pickupLongitudeController.text,
    );
    final destination = _parseCoordinates(
      _destinationLatitudeController.text,
      _destinationLongitudeController.text,
    );
    if (pickup == null || destination == null) {
      setState(() {
        _coordinateInputError =
            'Enter valid latitude and longitude for both locations.';
        _tripCoordinates = null;
      });
      return;
    }
    setState(() {
      _tripCoordinates = TripCoordinates(
        pickup: pickup,
        destination: destination,
      );
      _coordinateInputError = null;
      _coordinateError = null;
    });
  }

  Coordinates? _parseCoordinates(String latitude, String longitude) {
    final parsedLatitude = double.tryParse(latitude.trim());
    final parsedLongitude = double.tryParse(longitude.trim());
    if (parsedLatitude == null || parsedLongitude == null) return null;
    final coordinates = Coordinates(
      latitude: parsedLatitude,
      longitude: parsedLongitude,
    );
    return coordinates.isValid ? coordinates : null;
  }

  void _saveFare(String provider) {
    final fare = double.tryParse(_fareControllers[provider]!.text.trim());
    final currency = _currencyControllers[provider]!.text.trim().toUpperCase();
    final etaText = _etaControllers[provider]!.text.trim();
    final eta = etaText.isEmpty ? null : int.tryParse(etaText);
    if (fare == null ||
        fare <= 0 ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(currency)) {
      setState(() {
        _fareInputError = 'Enter a positive fare and a 3-letter currency code.';
      });
      return;
    }
    if (etaText.isNotEmpty && (eta == null || eta < 0)) {
      setState(() {
        _fareInputError = 'Enter a valid non-negative ETA in minutes.';
      });
      return;
    }
    setState(() {
      _fareInputError = null;
      _fareOptions[provider] = RideOption(
        provider: provider,
        vehicleCategory: _vehicleCategory,
        available: true,
        fareSource: FareSource.manual,
        fare: fare,
        currency: currency,
        estimatedPickupMinutes: eta,
        lastUpdatedAt: DateTime.now(),
      );
    });
  }

  void _markUnavailable(String provider) {
    setState(() {
      _fareInputError = null;
      _fareOptions[provider] = RideOption(
        provider: provider,
        vehicleCategory: _vehicleCategory,
        available: false,
        fareSource: FareSource.unavailable,
        lastUpdatedAt: DateTime.now(),
      );
    });
  }

  Future<void> _openProvider(String provider) async {
    try {
      await _taskOrchestrator.handoffToProvider(
        provider,
        _command.destination ?? '',
      );
    } on PlatformException catch (error) {
      Get.snackbar(
        'Could not open ${_providers[provider]}',
        error.message ?? error.code,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  Future<void> _selectProvider(String provider) async {
    try {
      if (!await _providerAvailability[provider]!) {
        Get.snackbar(
          '${_providers[provider]} is not installed',
          'Install the provider app or choose another available provider.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }
      await Get.find<AssistantController>().requestProviderHandoff(
        provider,
        _command.destination!,
      );
      if (mounted) Get.back();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() {
          _task = _task.copyWith(state: AutomationTaskState.failed);
        });
      }
      Get.snackbar(
        'Could not open ${_providers[provider]}',
        error.message ?? error.code,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  void _refreshComparison() {
    setState(() {});
    Get.snackbar(
      'Comparison refreshed',
      'AIRA re-ranked the fares entered by you. No provider API was queried.',
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  String _formatTime(DateTime? time) {
    if (time == null) return 'time unavailable';
    final local = time.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}

class _ProviderFareCard extends StatelessWidget {
  const _ProviderFareCard({
    required this.providerId,
    required this.providerName,
    required this.vehicleCategory,
    required this.availability,
    required this.fareController,
    required this.currencyController,
    required this.etaController,
    required this.option,
    required this.errorMessage,
    required this.onOpenApp,
    required this.onSaveFare,
    required this.onUnavailable,
  });

  final String providerId;
  final String providerName;
  final String vehicleCategory;
  final Future<bool> availability;
  final TextEditingController fareController;
  final TextEditingController currencyController;
  final TextEditingController etaController;
  final RideOption? option;
  final String? errorMessage;
  final VoidCallback onOpenApp;
  final VoidCallback onSaveFare;
  final VoidCallback onUnavailable;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF11182E),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF1D2744),
                  child: Text(
                    providerName.substring(0, 1),
                    style: const TextStyle(color: AppTheme.cyan),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    providerName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                FutureBuilder<bool>(
                  future: availability,
                  builder: (context, snapshot) => Text(
                    snapshot.connectionState != ConnectionState.done
                        ? 'Checking…'
                        : snapshot.data == true
                        ? 'Installed'
                        : 'Not detected',
                    style: const TextStyle(color: Color(0xFFAAB3CC)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$vehicleCategory · ${option?.available == false
                  ? 'Unavailable'
                  : option?.fare == null
                  ? 'No fare entered'
                  : '${option!.currency} ${option!.fare!.toStringAsFixed(2)}'}',
              style: const TextStyle(color: Color(0xFFAAB3CC)),
            ),
            if (option?.estimatedPickupMinutes != null)
              Text(
                'Pickup ETA: ${option!.estimatedPickupMinutes} min',
                style: const TextStyle(color: Color(0xFFAAB3CC)),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onOpenApp,
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(
                    providerId == 'uber'
                        ? 'Open with destination'
                        : 'Open app to check fare',
                  ),
                ),
                TextButton(
                  onPressed: onUnavailable,
                  child: const Text('Mark unavailable'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: fareController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Fare',
                      hintText: 'Enter app fare',
                      filled: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: currencyController,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 3,
                    decoration: const InputDecoration(
                      labelText: 'Currency',
                      counterText: '',
                      filled: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: etaController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'ETA min',
                      filled: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                onPressed: onSaveFare,
                child: const Text('Save manually observed fare'),
              ),
            ),
            if (option?.fareSource == FareSource.manual)
              const Text(
                'Source: manual · not independently verified',
                style: TextStyle(color: Color(0xFFAAB3CC), fontSize: 12),
              ),
            if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  errorMessage!,
                  style: const TextStyle(color: Color(0xFFFFB4AB)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CoordinateFields extends StatelessWidget {
  const _CoordinateFields({
    required this.pickupLatitude,
    required this.pickupLongitude,
    required this.destinationLatitude,
    required this.destinationLongitude,
    required this.onSave,
  });

  final TextEditingController pickupLatitude;
  final TextEditingController pickupLongitude;
  final TextEditingController destinationLatitude;
  final TextEditingController destinationLongitude;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _coordinateRow('Pickup', pickupLatitude, pickupLongitude),
        _coordinateRow(
          'Destination',
          destinationLatitude,
          destinationLongitude,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: onSave,
            child: const Text('Use these coordinates'),
          ),
        ),
      ],
    );
  }

  Widget _coordinateRow(
    String label,
    TextEditingController latitude,
    TextEditingController longitude,
  ) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: latitude,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: InputDecoration(labelText: '$label latitude'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: longitude,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: InputDecoration(labelText: '$label longitude'),
          ),
        ),
      ],
    );
  }
}

class _InformationCard extends StatelessWidget {
  const _InformationCard({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF151D35),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded, color: AppTheme.cyan),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    message,
                    style: const TextStyle(color: Color(0xFFAAB3CC)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(message, style: const TextStyle(color: Color(0xFFFFB4AB))),
    );
  }
}
