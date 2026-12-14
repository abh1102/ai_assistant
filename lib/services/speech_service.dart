import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechService {
  SpeechService();

  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;

  bool get isListening => _speech.isListening;
  bool get isAvailable => _speech.isAvailable;

  Future<SpeechPermissionResult> ensurePermission() async {
    final status = await Permission.microphone.status;
    if (status.isGranted) {
      return SpeechPermissionResult.granted;
    }

    if (status.isPermanentlyDenied) {
      return SpeechPermissionResult.permanentlyDenied;
    }

    final result = await Permission.microphone.request();
    if (result.isGranted) {
      return SpeechPermissionResult.granted;
    }
    if (result.isPermanentlyDenied) {
      return SpeechPermissionResult.permanentlyDenied;
    }
    return SpeechPermissionResult.denied;
  }

  Future<bool> initialize({
    required void Function(String message) onError,
    required void Function(String status) onStatus,
  }) async {
    if (_initialized) return isAvailable;

    _initialized = await _speech.initialize(
      onError: (error) => onError(error.errorMsg),
      onStatus: onStatus,
    );
    return _initialized;
  }

  Future<void> startListening({
    required void Function(String recognizedText) onResult,
    required void Function(double level) onSoundLevel,
  }) {
    return _speech.listen(
      onResult: (result) => onResult(result.recognizedWords),
      onSoundLevelChange: onSoundLevel,
      listenOptions: SpeechListenOptions(
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
        cancelOnError: true,
      ),
    );
  }

  Future<void> stopListening() => _speech.stop();
  Future<void> cancelListening() => _speech.cancel();
}

enum SpeechPermissionResult { granted, denied, permanentlyDenied }
