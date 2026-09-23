class VoiceCommand {
  final VoiceCommandAction action;
  final String lottery;
  final int number;
  final double amount;
  final bool isCombined;
  final String? previousLottery;
  final int? previousNumber;
  final double? previousAmount;
  final bool previousIsCombined;

  const VoiceCommand({
    required this.action,
    required this.lottery,
    required this.number,
    required this.amount,
    this.isCombined = false,
    this.previousLottery,
    this.previousNumber,
    this.previousAmount,
    this.previousIsCombined = false,
  });
}

enum VoiceCommandAction { add, delete, edit }
