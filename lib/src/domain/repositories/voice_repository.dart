import 'package:voice_listener/src/domain/entities/voice_result.dart';

abstract interface class VoiceRepository {
  Future<bool> initialize();

  Future<void> startListening({
    required void Function(VoiceResult result) onResult,
  });

  Future<void> stopListening();

  bool get isListening;
}
