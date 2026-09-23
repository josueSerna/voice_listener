import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_listener/voice_listener.dart';

void main() {
  testWidgets('muestra el botón configurable de pulsación para hablar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: VoiceListenerButton(
          parser: VoiceParser(lotteries: const [Lottery(name: 'Bogota')]),
          icon: Icons.record_voice_over,
          color: Colors.purple,
        ),
      ),
    );

    expect(find.byIcon(Icons.record_voice_over), findsOneWidget);
    expect(
      find.bySemanticsLabel('Mantén presionado para hablar'),
      findsOneWidget,
    );
  });

  testWidgets('bloquea la escucha al deslizar hacia arriba', (tester) async {
    final states = <VoiceListenerButtonState>[];
    final repository = _FakeVoiceRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: VoiceListenerButton(
          voiceListener: VoiceListenerService(repository: repository),
          parser: VoiceParser(lotteries: const [Lottery(name: 'Bogota')]),
          onStateChanged: states.add,
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.mic)),
    );
    await tester.pump();
    await gesture.moveBy(const Offset(0, -80));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    expect(states, contains(VoiceListenerButtonState.lockedListening));
    expect(repository.isListening, isTrue);
  });
}

class _FakeVoiceRepository implements VoiceRepository {
  @override
  bool isListening = false;

  @override
  Future<bool> initialize() async => true;

  @override
  Future<void> startListening({
    required void Function(VoiceResult result) onResult,
  }) async {
    isListening = true;
  }

  @override
  Future<void> stopListening() async {
    isListening = false;
  }
}
