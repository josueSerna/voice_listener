class VoiceCommandRejectedException implements Exception {
  final String message;

  const VoiceCommandRejectedException(this.message);

  @override
  String toString() => message;
}
