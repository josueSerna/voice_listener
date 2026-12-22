import 'package:flutter/material.dart';
import 'package:voice_listener/voice_listener.dart';

void main() {
  runApp(const VoiceListenerExampleApp());
}

class VoiceListenerExampleApp extends StatelessWidget {
  const VoiceListenerExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Voice Listener Example',
      home: const VoiceListenerPage(),
    );
  }
}

class VoiceListenerPage extends StatefulWidget {
  const VoiceListenerPage({super.key});

  @override
  State<VoiceListenerPage> createState() => _VoiceListenerPageState();
}

class _VoiceListenerPageState extends State<VoiceListenerPage> {
  static const _lotteries = [
    Lottery(name: 'Bogota'),
    Lottery(name: 'Boyaca'),
    Lottery(name: 'Cauca'),
    Lottery(name: 'Cruz Roja'),
    Lottery(name: 'Cundinamarca'),
    Lottery(name: 'Huila'),
    Lottery(name: 'Manizales'),
    Lottery(name: 'Medellin'),
    Lottery(name: 'Meta'),
    Lottery(name: 'Quindio'),
    Lottery(name: 'Risaralda'),
    Lottery(name: 'Santander'),
    Lottery(name: 'Tolima'),
    Lottery(name: 'Valle'),
  ];

  final VoiceParser _voiceParser = VoiceParser(lotteries: _lotteries);
  final LotteryRecordStore _recordStore = LotteryRecordStore();
  String _status = 'Mantén presionado para hablar';
  VoiceCommand? _command;

  void _handleCommand(VoiceCommand command) {
    String? errorMessage;

    setState(() {
      _command = command;
      errorMessage = _applyCommand(command);
    });

    if (errorMessage != null) {
      throw VoiceCommandRejectedException(errorMessage!);
    }
  }

  void _handleButtonState(VoiceListenerButtonState state) {
    if (!mounted) {
      return;
    }

    setState(() {
      _status = switch (state) {
        VoiceListenerButtonState.idle => 'Mantén presionado para hablar',
        VoiceListenerButtonState.listening => 'Escuchando...',
        VoiceListenerButtonState.lockedListening => 'Escucha bloqueada',
        VoiceListenerButtonState.processing => 'Procesando...',
        VoiceListenerButtonState.success => 'Registro procesado',
        VoiceListenerButtonState.error => 'Frase no válida',
      };
    });
  }

  String? _applyCommand(VoiceCommand command) {
    switch (command.action) {
      case VoiceCommandAction.add:
        final added = _recordStore.add(
          LotteryRecord(
            lottery: command.lottery,
            number: command.number,
            numberText: command.numberText,
            amount: command.amount,
          ),
        );
        if (!added) {
          return 'Este registro ya existe';
        }
        _status = 'Registro guardado';
      case VoiceCommandAction.delete:
        final removed = _recordStore.remove(
          LotteryRecord(
            lottery: command.lottery,
            number: command.number,
            numberText: command.numberText,
            amount: command.amount,
          ),
        );
        _status = removed ? 'Registro eliminado' : 'Registro no encontrado';
      case VoiceCommandAction.edit:
        final edited = _recordStore.edit(
          previous: LotteryRecord(
            lottery: command.previousLottery!,
            number: command.previousNumber!,
            numberText:
                command.previousNumberText ?? command.previousNumber.toString(),
            amount: command.previousAmount!,
          ),
          replacement: LotteryRecord(
            lottery: command.lottery,
            number: command.number,
            numberText: command.numberText,
            amount: command.amount,
          ),
        );
        _status = edited ? 'Registro editado' : 'No se pudo editar el registro';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Voice Listener Example')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _status,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              VoiceListenerButton(
                parser: _voiceParser,
                color: Colors.blue,
                listeningColor: Colors.red,
                processingColor: Colors.orange,
                successColor: Colors.green,
                icon: Icons.mic,
                onCommand: _handleCommand,
                onStateChanged: _handleButtonState,
              ),
              const SizedBox(height: 32),
              const Text(
                'Frases recomendadas',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Guardar: "Risaralda, numero 24, precio 3000"\n'
                'Eliminar: "elimina Risaralda, numero 24, precio 3000"\n'
                'Editar: "edita Bogota numero 24 precio 15 por '
                'Bogota numero 25 precio 15,000"',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              const Text(
                'Loterías: Bogotá, Boyacá, Cauca, Cruz Roja, Cundinamarca, '
                'Huila, Manizales, Medellín, Meta, Quindío, Risaralda, '
                'Santander, Tolima y Valle.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 32),
              const Text(
                'Resultado interpretado',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              if (_command != null) ...[
                Text(
                  'Lotería: ${_command!.lottery}',
                  style: const TextStyle(fontSize: 22),
                ),
                Text(
                  'Número: ${_command!.numberText.isNotEmpty ? _command!.numberText : _command!.number}',
                  style: const TextStyle(fontSize: 22),
                ),
                Text(
                  'Precio: ${AmountFormatter.format(_command!.amount)}',
                  style: const TextStyle(fontSize: 22),
                ),
                Text(
                  'Combinado: ${_command!.isCombined}',
                  style: const TextStyle(fontSize: 22),
                ),
              ] else
                const Text(
                  'Aún no hay un comando válido',
                  style: TextStyle(fontSize: 18),
                ),
              const SizedBox(height: 32),
              const Text(
                'Registros',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (_recordStore.records.isEmpty)
                const Text('No hay registros guardados')
              else
                ..._recordStore.records.map(
                  (record) => Text(
                    '${record.lottery} | Número: ${record.numberText.isNotEmpty ? record.numberText : record.number} | '
                    'Precio: ${AmountFormatter.format(record.amount)}',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
