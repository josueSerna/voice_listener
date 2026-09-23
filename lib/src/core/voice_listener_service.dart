import 'package:voice_listener/src/data/datasource/speech_to_text_datasource.dart';

import '../data/repositories/voice_repository_impl.dart';
import '../domain/entities/voice_result.dart';
import '../domain/repositories/voice_repository.dart';

class VoiceListenerService {
  final VoiceRepository _repository;

  bool _isInitialized = false;

  VoiceListenerService({VoiceRepository? repository})
    : _repository =
          repository ??
          VoiceRepositoryImpl(dataSource: SpeechToTextDatasource());

  Future<void> listen({
    required void Function(VoiceResult result) onResult,
  }) async {
    if (!_isInitialized) {
      final initialized = await _repository.initialize();

      if (!initialized) {
        return;
      }

      _isInitialized = true;
    }

    await _repository.startListening(onResult: onResult);
  }

  Future<void> stop() async {
    await _repository.stopListening();
  }

  bool get isListening => _repository.isListening;
}
