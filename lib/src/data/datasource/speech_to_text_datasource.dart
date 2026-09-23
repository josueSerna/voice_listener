import 'package:speech_to_text/speech_to_text.dart';

class SpeechToTextDatasource {
  final SpeechToText _speechToText;
  void Function(String text, bool isFinal)? _onResult;

  SpeechToTextDatasource({SpeechToText? speechToText})
    : _speechToText = speechToText ?? SpeechToText();

  Future<bool> initialize() async {
    return await _speechToText.initialize();
  }

  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
  }) async {
    _onResult = onResult;
    await _speechToText.listen(
      listenOptions: SpeechListenOptions(
        localeId: 'es_ES',
        pauseFor: const Duration(seconds: 5),
        listenFor: const Duration(seconds: 30),
        partialResults: true,
        listenMode: ListenMode.dictation,
        contextualPhrases: [
          'Bogotá',
          'Boyacá',
          'Cauca',
          'Cruz Roja',
          'Cundinamarca',
          'Huila',
          'Manizales',
          'Medellín',
          'Meta',
          'Quindío',
          'Risaralda',
          'Santander',
          'Tolima',
          'Valle',
          'número',
          'precio',
          'mil',
          'millón',
          'millones',
          'un millón quinientos',
          'un millón quinientos mil',
          '1.500.000',
          '1500000',
          'edita',
          'elimina',
        ],
      ),
      onResult: (result) {
        _onResult?.call(result.recognizedWords, result.finalResult);
      },
    );
  }

  Future<void> stopListening() async {
    await _speechToText.stop();
  }

  bool get isListening => _speechToText.isListening;
}
