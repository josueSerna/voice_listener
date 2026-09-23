import '../entities/lottery_record.dart';

class LotteryRecordStore {
  final List<LotteryRecord> _records = [];

  List<LotteryRecord> get records => List.unmodifiable(_records);

  bool add(LotteryRecord record) {
    if (_containsNumber(record.lottery, record.number)) {
      return false;
    }

    _records.add(record);
    return true;
  }

  bool remove(LotteryRecord record) {
    final index = _records.indexWhere(
      (current) =>
          current.lottery == record.lottery &&
          current.number == record.number &&
          current.amount == record.amount,
    );

    if (index == -1) {
      return false;
    }

    _records.removeAt(index);
    return true;
  }

  bool edit({
    required LotteryRecord previous,
    required LotteryRecord replacement,
  }) {
    final index = _records.indexWhere(
      (current) =>
          current.lottery == previous.lottery &&
          current.number == previous.number &&
          current.amount == previous.amount,
    );

    if (index == -1 ||
        _containsNumberExcept(replacement.lottery, replacement.number, index)) {
      return false;
    }

    _records[index] = replacement;
    return true;
  }

  bool _containsNumber(String lottery, int number) {
    return _records.any(
      (record) => record.lottery == lottery && record.number == number,
    );
  }

  bool _containsNumberExcept(String lottery, int number, int excludedIndex) {
    for (var index = 0; index < _records.length; index++) {
      if (index != excludedIndex &&
          _records[index].lottery == lottery &&
          _records[index].number == number) {
        return true;
      }
    }

    return false;
  }
}
