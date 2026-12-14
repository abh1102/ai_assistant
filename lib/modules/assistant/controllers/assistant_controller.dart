import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';

import '../../../app/routes/app_routes.dart';
import '../../../models/assistant_command.dart';
import '../../../models/chat_message.dart';
import '../../../models/user_preferences.dart';
import '../../../services/command_parser.dart';
import '../../../services/local_store.dart';
import '../../../services/native_ride_service.dart';
import '../../../services/speech_service.dart';
import '../../settings/controllers/preferences_controller.dart';

class AssistantController extends GetxController {
  final SpeechService _speechService = SpeechService();
  final CommandParser _commandParser = CommandParser();
  final NativeRideService _nativeRideService = NativeRideService();
  final LocalStore _localStore = Get.find<LocalStore>();
  final PreferencesController _preferencesController =
      Get.find<PreferencesController>();
  final isConversationLoaded = false.obs;
  final isProcessingCommand = false.obs;
  final pendingVehicleCommand = Rxn<AssistantCommand>();
  final pendingProviderConfirmation = RxnString();
  late final Future<void> _restoreFuture;
  AssistantCommand? _awaitingDestinationCommand;
  String? _pendingProviderDestination;
  String? _lastRideDestination;
  final TextEditingController textController = TextEditingController();
  final ScrollController scrollController = ScrollController();
  final isListening = false.obs;
  final soundLevel = 0.0.obs;
  final assistantStatus = 'Ready'.obs;
  final messages = <ChatMessage>[
    const ChatMessage(
      text:
          'Good evening. I’m ready to help. Where would you like to go, or what would you like me to do?',
      sender: ChatMessageSender.assistant,
    ),
  ].obs;

  @override
  void onInit() {
    super.onInit();
    _restoreFuture = _restoreConversation();
  }

  @override
  void onClose() {
    _speechService.cancelListening();
    textController.dispose();
    scrollController.dispose();
    super.onClose();
  }

  Future<void> _restoreConversation() async {
    final savedMessages = await _localStore.loadConversation();
    if (savedMessages.isNotEmpty) messages.assignAll(savedMessages);
    isConversationLoaded.value = true;
  }

  Future<void> sendText() async {
    if (isProcessingCommand.value) return;
    final text = textController.text.trim();
    if (text.isEmpty) return;
    textController.clear();
    isProcessingCommand.value = true;
    assistantStatus.value = 'Processing';
    try {
      if (isListening.value) await stopVoiceInput();
      await processCommand(text);
    } finally {
      isProcessingCommand.value = false;
      if (!isListening.value) assistantStatus.value = 'Ready';
    }
  }

  Future<void> processCommand(String input) async {
    final text = input.trim();
    if (text.isEmpty) return;
    await _restoreFuture;
    await _preferencesController.ensureLoaded();

    messages.add(ChatMessage(text: text, sender: ChatMessageSender.user));
    _scrollToLatest();
    await _saveConversation();

    final command = _commandParser.parse(text);
    if (command.intent == AssistantIntent.cancelTask) {
      pendingVehicleCommand.value = null;
      pendingProviderConfirmation.value = null;
      _pendingProviderDestination = null;
      _awaitingDestinationCommand = null;
      if (Get.currentRoute == AppRoutes.rideComparison) Get.back();
      await addAssistantMessage(
        'The current AIRA task was cancelled. If you already switched to a provider app, AIRA cannot cancel a ride there.',
      );
      return;
    }

    final providerAwaitingApproval = pendingProviderConfirmation.value;
    if (providerAwaitingApproval != null) {
      if (RegExp(
        r'^\s*(ok|okay|yes|confirm|open it)\b',
      ).hasMatch(text.toLowerCase())) {
        await _launchSelectedProvider(providerAwaitingApproval);
      } else {
        await addAssistantMessage(
          'Say or type “OK” to open ${_providerLabel(providerAwaitingApproval)}, or “cancel” to stop.',
        );
      }
      return;
    }

    final pendingVehicle = pendingVehicleCommand.value;
    if (pendingVehicle != null) {
      final selectedVehicle = _vehicleFromReply(text);
      if (selectedVehicle != null) {
        await _completeVehicleSelection(pendingVehicle, selectedVehicle);
        return;
      }
    }

    final destinationCommand = _awaitingDestinationCommand;
    if (destinationCommand != null) {
      _awaitingDestinationCommand = null;
      await _prepareRide(destinationCommand.copyWith(destination: text));
      return;
    }

    switch (command.intent) {
      case AssistantIntent.cancelTask:
        return;
      case AssistantIntent.openProvider:
        await _openProvider(command.provider!);
      case AssistantIntent.bookRide:
      case AssistantIntent.compareFares:
        await _prepareRide(command);
      case AssistantIntent.unsupported:
        await addAssistantMessage(
          'I couldn’t match that to a supported local command. Try “Book a bike to [destination]”, “Compare bike fares to [destination]”, or “Open Uber”.',
        );
    }
  }

  Future<void> selectVehicle(VehicleType vehicleType) async {
    if (isProcessingCommand.value) return;
    final pending = pendingVehicleCommand.value;
    if (pending == null) return;

    isProcessingCommand.value = true;
    assistantStatus.value = 'Processing';
    try {
      messages.add(
        ChatMessage(
          text: _vehicleLabel(vehicleType, _preferencesController.current),
          sender: ChatMessageSender.user,
        ),
      );
      await _saveConversation();
      await _completeVehicleSelection(pending, vehicleType);
    } finally {
      isProcessingCommand.value = false;
      assistantStatus.value = 'Ready';
    }
  }

  Future<void> _completeVehicleSelection(
    AssistantCommand pending,
    VehicleType selectedVehicle,
  ) async {
    pendingVehicleCommand.value = null;
    final selected = pending.copyWith(vehicleType: selectedVehicle);
    if (selected.destination == null) {
      _awaitingDestinationCommand = selected;
      await addAssistantMessage(
        'Where would you like to go? You can type or say any destination.',
      );
      return;
    }
    await _prepareRide(selected);
  }

  VehicleType? _vehicleFromReply(String input) {
    final value = input.toLowerCase();
    if (RegExp(r'\b(bike|bicycle|scooter)\b').hasMatch(value)) {
      return VehicleType.bike;
    }
    if (RegExp(r'\b(auto|tuk[- ]?tuk)\b').hasMatch(value)) {
      return VehicleType.auto;
    }
    if (RegExp(r'\b(cab|car|taxi)\b').hasMatch(value)) {
      return VehicleType.cab;
    }
    return null;
  }

  Future<void> sendQuickAction(String text) async {
    textController.text = text;
    await sendText();
  }

  Future<void> _openProvider(String provider) async {
    try {
      if (provider == 'uber') {
        await _nativeRideService.openUber();
      } else {
        await _nativeRideService.openProviderApp(provider);
      }
      await addAssistantMessage(
        'I opened ${_providerLabel(provider)}. AIRA does not receive fare or booking status from the provider app.',
      );
    } on PlatformException catch (error) {
      await addAssistantMessage(
        error.code == 'provider_not_installed'
            ? 'Uber is not available on this device.'
            : 'Could not open Uber: ${error.message ?? error.code}.',
      );
    }
  }

  Future<void> requestProviderHandoff(
    String provider,
    String destination,
  ) async {
    pendingProviderConfirmation.value = provider;
    _pendingProviderDestination = destination;
    await addAssistantMessage(
      '${_providerLabel(provider)} is selected from the manually entered results. Say or type “OK” to open it. AIRA will not book or pay for a ride.',
    );
  }

  Future<void> cancelPendingProviderHandoff() async {
    pendingProviderConfirmation.value = null;
    _pendingProviderDestination = null;
    await addAssistantMessage('Provider handoff cancelled.');
  }

  Future<void> confirmPendingProviderHandoff() async {
    final provider = pendingProviderConfirmation.value;
    if (provider == null || isProcessingCommand.value) return;
    isProcessingCommand.value = true;
    assistantStatus.value = 'Processing';
    try {
      await _launchSelectedProvider(provider);
    } finally {
      isProcessingCommand.value = false;
      assistantStatus.value = 'Ready';
    }
  }

  Future<void> _launchSelectedProvider(String provider) async {
    final destination = _pendingProviderDestination ?? '';
    pendingProviderConfirmation.value = null;
    _pendingProviderDestination = null;
    try {
      await _nativeRideService.launchProviderRide(provider, destination);
      await addAssistantMessage(
        provider == 'uber'
            ? 'Uber was opened with the destination. Review the current fare and category there; AIRA cannot verify booking status.'
            : '${_providerLabel(provider)} was opened. Enter the same trip details there; AIRA cannot verify fare or booking status.',
      );
    } on PlatformException catch (error) {
      await addAssistantMessage(
        error.code == 'provider_not_installed'
            ? '${_providerLabel(provider)} is not installed or cannot be opened.'
            : 'Could not open ${_providerLabel(provider)}: ${error.message ?? error.code}.',
      );
    }
  }

  Future<void> _prepareRide(AssistantCommand command) async {
    final saved = _preferencesController.current;
    if (command.intent == AssistantIntent.bookRide &&
        command.vehicleType == null) {
      pendingVehicleCommand.value = command;
      await addAssistantMessage(
        'What type of ride would you like: bike, auto, or cab?',
      );
      return;
    }

    var destination = _resolveDestination(command.destination, saved);
    if (destination == null && command.intent == AssistantIntent.compareFares) {
      destination = _lastRideDestination;
    }
    if (destination == null || destination.trim().isEmpty) {
      final action = command.intent == AssistantIntent.compareFares
          ? 'compare fares'
          : 'prepare a ride';
      await addAssistantMessage(
        'Where would you like to go? I need a destination to $action.',
      );
      return;
    }

    _lastRideDestination = destination;
    final resolved = command.copyWith(destination: destination);
    await addAssistantMessage(
      'I can prepare a user-confirmed handoff for a ${_vehicleLabel(resolved.vehicleType, saved)} ride to $destination. Live fares and ETAs are unavailable because no provider quote API is configured.',
    );
    await Get.toNamed(AppRoutes.rideComparison, arguments: resolved);
  }

  String? _resolveDestination(String? destination, UserPreferences saved) {
    if (destination == null) return null;
    final value = destination.trim();
    switch (value.toLowerCase()) {
      case 'my office':
      case 'office':
        return saved.officeLocation.isEmpty ? null : saved.officeLocation;
      case 'my home':
      case 'home':
        return saved.homeLocation.isEmpty ? null : saved.homeLocation;
      default:
        return value;
    }
  }

  String _vehicleLabel(VehicleType? vehicle, UserPreferences saved) {
    switch (vehicle?.name ?? saved.vehicleType) {
      case 'cab':
        return 'cab';
      case 'auto':
        return 'auto';
      default:
        return 'bike';
    }
  }

  String _providerLabel(String provider) {
    if (provider.isEmpty) return 'this provider';
    return '${provider[0].toUpperCase()}${provider.substring(1)}';
  }

  Future<void> addAssistantMessage(String text) async {
    messages.add(ChatMessage(text: text, sender: ChatMessageSender.assistant));
    _scrollToLatest();
    await _saveConversation();
  }

  Future<void> _saveConversation() async {
    await _localStore.saveConversation(messages.toList());
  }

  Future<void> toggleVoiceInput() async {
    if (isListening.value) {
      await stopVoiceInput();
      return;
    }

    final permission = await _speechService.ensurePermission();
    if (permission == SpeechPermissionResult.permanentlyDenied) {
      _showError(
        'Microphone permission is blocked. Enable it in app settings.',
        actionLabel: 'Settings',
        action: openAppSettings,
      );
      return;
    }
    if (permission != SpeechPermissionResult.granted) {
      _showError('Microphone permission is required to use voice input.');
      return;
    }

    final initialized = await _speechService.initialize(
      onError: (message) {
        isListening.value = false;
        assistantStatus.value = 'Ready';
        _showError(_voiceErrorMessage(message));
      },
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          isListening.value = false;
          assistantStatus.value = 'Ready';
        }
      },
    );
    if (!initialized || !_speechService.isAvailable) {
      _showError(
        'Speech recognition is unavailable on this device or language service.',
      );
      return;
    }

    isListening.value = true;
    assistantStatus.value = 'Listening';
    await _speechService.startListening(
      onResult: (recognizedText) {
        if (recognizedText.trim().isNotEmpty) {
          textController.text = recognizedText;
          textController.selection = TextSelection.fromPosition(
            TextPosition(offset: textController.text.length),
          );
        }
      },
      onSoundLevel: (level) => soundLevel.value = level,
    );
  }

  Future<void> stopVoiceInput() async {
    await _speechService.stopListening();
    isListening.value = false;
    soundLevel.value = 0;
    assistantStatus.value = 'Ready';
  }

  void _showError(
    String message, {
    String? actionLabel,
    Future<bool> Function()? action,
  }) {
    Get.snackbar(
      'Voice input',
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      mainButton: actionLabel == null
          ? null
          : TextButton(
              onPressed: () => action?.call(),
              child: Text(actionLabel),
            ),
    );
  }

  String _voiceErrorMessage(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('network')) {
      return 'Speech recognition needs an available network connection.';
    }
    if (lower.contains('timeout') || lower.contains('no match')) {
      return 'No speech was detected. Tap the microphone and try again.';
    }
    if (lower.contains('audio')) {
      return 'The microphone could not be accessed.';
    }
    return 'Speech recognition stopped: $message';
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }
}
