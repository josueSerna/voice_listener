class LotteryRecord {
  final String lottery;
  final int number;
  final String numberText;
  final double amount;

  const LotteryRecord({
    required this.lottery,
    required this.number,
    this.numberText = '',
    required this.amount,
  });
}
