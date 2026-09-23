import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/voice_listener_service.dart';
import '../../domain/entities/voice_command.dart';
import '../../domain/entities/voice_command_exception.dart';
import '../../domain/entities/voice_result.dart';
import '../../domain/services/voice_parser.dart';

enum VoiceListenerButtonState {
  idle,
  listening,
  lockedListening,
  processing,
  success,
  error,
}

class VoiceListenerButton extends StatefulWidget {
  final VoiceListenerService? voiceListener;
  final VoiceParser parser;
  final FutureOr<void> Function(VoiceCommand command)? onCommand;
  final Color color;
  final Color listeningColor;
  final Color processingColor;
  final Color successColor;
  final Color errorColor;
  final Color iconColor;
  final IconData icon;
  final double size;
  final String invalidCommandMessage;
  final String initializationErrorMessage;
  final Duration successDuration;
  final double lockDistance;
  final ValueChanged<VoiceListenerButtonState>? onStateChanged;

  const VoiceListenerButton({
    super.key,
    this.voiceListener,
    required this.parser,
    this.onCommand,
    this.color = Colors.blue,
    this.listeningColor = Colors.red,
    this.processingColor = Colors.orange,
    this.successColor = Colors.green,
    this.errorColor = Colors.red,
    this.iconColor = Colors.white,
    this.icon = Icons.mic,
    this.size = 72,
    this.invalidCommandMessage =
        'No entendí, vuelve a repetir. '
        'Usa: lotería, número y precio.',
    this.initializationErrorMessage = 'No se pudo iniciar el micrófono.',
    this.successDuration = const Duration(milliseconds: 1200),
    this.lockDistance = 60,
    this.onStateChanged,
  });

  @override
  State<VoiceListenerButton> createState() => _VoiceListenerButtonState();
}

class _VoiceListenerButtonState extends State<VoiceListenerButton> {
  late final VoiceListenerService _voiceListener;
  VoiceListenerButtonState _state = VoiceListenerButtonState.idle;
  VoiceResult? _lastResult;
  bool _isPressed = false;
  bool _isLocked = false;
  Offset? _pointerStartPosition;
  bool _stopRequested = false;
  Future<void>? _stopOperation;
  String? _errorMessage;
  Timer? _feedbackTimer;

  @override
  void initState() {
    super.initState();
    _voiceListener = widget.voiceListener ?? VoiceListenerService();
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _voiceListener.stop();
    super.dispose();
  }

  Future<void> _startListening() async {
    if (_state == VoiceListenerButtonState.processing ||
        _state == VoiceListenerButtonState.listening ||
        _state == VoiceListenerButtonState.lockedListening) {
      return;
    }

    if (_voiceListener.isListening) {
      await _stopNow();
    }

    _feedbackTimer?.cancel();
    _lastResult = null;
    _stopRequested = false;
    _isLocked = false;
    _errorMessage = null;
    _setState(VoiceListenerButtonState.listening);

    await _voiceListener.listen(
      onResult: (result) {
        _lastResult = result;
        if (result.isFinal && !_isPressed && !_isLocked) {
          unawaited(_processResult(result));
        }
      },
    );

    if (!mounted) {
      return;
    }

    if (_stopRequested || (!_isPressed && !_isLocked)) {
      await _stopNow();
      if (_lastResult == null && mounted) {
        _setState(VoiceListenerButtonState.idle);
      }
    } else if (!_voiceListener.isListening) {
      _errorMessage = widget.initializationErrorMessage;
      _setState(VoiceListenerButtonState.error);
    }
  }

  Future<void> _stopListening() async {
    if (_state != VoiceListenerButtonState.listening &&
        _state != VoiceListenerButtonState.lockedListening) {
      return;
    }

    _stopRequested = true;
    await _stopNow();

    final result = _lastResult;
    if (result != null && result.isFinal) {
      await _processResult(result);
    } else if (mounted && !_voiceListener.isListening) {
      _setState(VoiceListenerButtonState.idle);
    }
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_state == VoiceListenerButtonState.lockedListening) {
      _isLocked = false;
      unawaited(_stopListening());
      return;
    }

    if (_state != VoiceListenerButtonState.idle) {
      return;
    }

    _pointerStartPosition = event.position;
    _isPressed = true;
    unawaited(_startListening());
  }

  void _handlePointerMove(PointerMoveEvent event) {
    final startPosition = _pointerStartPosition;
    if (!_isPressed || startPosition == null || _isLocked) {
      return;
    }

    final movedUp = startPosition.dy - event.position.dy;
    if (movedUp >= widget.lockDistance) {
      _isPressed = false;
      _isLocked = true;
      _setState(VoiceListenerButtonState.lockedListening);
    }
  }

  void _handlePointerUp(PointerUpEvent event) {
    _pointerStartPosition = null;
    _isPressed = false;
    if (!_isLocked) {
      unawaited(_stopListening());
    }
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    _pointerStartPosition = null;
    _isPressed = false;
    if (!_isLocked) {
      unawaited(_stopListening());
    }
  }

  Future<void> _stopNow() async {
    final existingOperation = _stopOperation;
    if (existingOperation != null) {
      await existingOperation;
      return;
    }

    final operation = _voiceListener.stop();
    _stopOperation = operation;
    try {
      await operation;
    } finally {
      if (identical(_stopOperation, operation)) {
        _stopOperation = null;
      }
    }
  }

  Future<void> _processResult(VoiceResult result) async {
    if (!mounted || _state == VoiceListenerButtonState.processing) {
      return;
    }

    _setState(VoiceListenerButtonState.processing);
    await _stopNow();
    final command = widget.parser.parse(result);

    if (command == null) {
      await _showError(widget.parser.errorMessageFor(result));
      return;
    }

    try {
      await widget.onCommand?.call(command);
      _setState(VoiceListenerButtonState.success);
      _feedbackTimer = Timer(widget.successDuration, () {
        if (mounted) {
          _setState(VoiceListenerButtonState.idle);
        }
      });
    } catch (error) {
      await _showError(
        error is VoiceCommandRejectedException
            ? error.message
            : 'No se pudo procesar el registro.',
      );
    }
  }

  Future<void> _showError(String message) async {
    await _stopNow();
    _errorMessage = message;
    _setState(VoiceListenerButtonState.error);
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(widget.successDuration, () async {
      if (mounted) {
        await _stopNow();
        _setState(VoiceListenerButtonState.idle);
      }
    });
  }

  void _setState(VoiceListenerButtonState state) {
    if (!mounted) {
      return;
    }

    setState(() {
      _state = state;
    });
    widget.onStateChanged?.call(state);
  }

  Color get _backgroundColor {
    switch (_state) {
      case VoiceListenerButtonState.listening:
      case VoiceListenerButtonState.lockedListening:
        return widget.listeningColor;
      case VoiceListenerButtonState.processing:
        return widget.processingColor;
      case VoiceListenerButtonState.success:
        return widget.successColor;
      case VoiceListenerButtonState.error:
        return widget.errorColor;
      case VoiceListenerButtonState.idle:
        return widget.color;
    }
  }

  Widget get _buttonChild {
    switch (_state) {
      case VoiceListenerButtonState.processing:
        return SizedBox(
          width: widget.size * 0.38,
          height: widget.size * 0.38,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: widget.iconColor,
          ),
        );
      case VoiceListenerButtonState.success:
        return Icon(
          Icons.check,
          color: widget.iconColor,
          size: widget.size * 0.5,
        );
      case VoiceListenerButtonState.idle:
      case VoiceListenerButtonState.listening:
      case VoiceListenerButtonState.lockedListening:
      case VoiceListenerButtonState.error:
        return Icon(
          widget.icon,
          color: widget.iconColor,
          size: widget.size * 0.5,
        );
    }
  }

  String? get _feedbackMessage {
    if (_state == VoiceListenerButtonState.error) {
      return _errorMessage ?? widget.invalidCommandMessage;
    }
    if (_state == VoiceListenerButtonState.listening) {
      return 'Suelta para procesar o desliza hacia arriba para bloquear';
    }
    if (_state == VoiceListenerButtonState.lockedListening) {
      return 'Escucha bloqueada. Presiona para procesar';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Mantén presionado para hablar',
      button: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Listener(
            onPointerDown: _handlePointerDown,
            onPointerMove: _handlePointerMove,
            onPointerUp: _handlePointerUp,
            onPointerCancel: _handlePointerCancel,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: _backgroundColor,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: _buttonChild,
                ),
              ),
            ),
          ),
          if (_feedbackMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _feedbackMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _state == VoiceListenerButtonState.error
                    ? widget.errorColor
                    : null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
