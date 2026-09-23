import 'package:voice_listener/src/data/datasource/speech_to_text_datasource.dart';

import '../../domain/entities/voice_result.dart';
import '../../domain/repositories/voice_repository.dart';

class VoiceRepositoryImpl implements VoiceRepository {
  final SpeechToTextDatasource _dataSource;

  VoiceRepositoryImpl({required this._dataSource});

  @override
  Future<bool> initialize() async {
    return await _dataSource.initialize();
  }

  @override
  Future<void> startListening({
    required void Function(VoiceResult result) onResult,
  }) async {
    await _dataSource.startListening(
      onResult: (text, isFinal) {
        final result = VoiceResult(text: text, isFinal: isFinal);

        onResult(result);
      },
    );
  }

  @override
  Future<void> stopListening() async {
    await _dataSource.stopListening();
  }

  @override
  bool get isListening => _dataSource.isListening;
}
