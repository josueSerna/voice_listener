class VoiceCommand {
  final VoiceCommandAction action;
  final String lottery;
  final int number;
  final String numberText;
  final double amount;
  final bool isCombined;
  final String? previousLottery;
  final int? previousNumber;
  final String? previousNumberText;
  final double? previousAmount;
  final bool previousIsCombined;

  const VoiceCommand({
    required this.action,
    required this.lottery,
    required this.number,
    this.numberText = '',
    required this.amount,
    this.isCombined = false,
    this.previousLottery,
    this.previousNumber,
    this.previousNumberText,
    this.previousAmount,
    this.previousIsCombined = false,
  });
}

enum VoiceCommandAction { add, delete, edit }
