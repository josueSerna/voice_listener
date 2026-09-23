import 'package:flutter_test/flutter_test.dart';
import 'package:voice_listener/voice_listener.dart';

void main() {
  test('rechaza el mismo número dentro de la misma lotería', () {
    final store = LotteryRecordStore();

    expect(
      store.add(
        const LotteryRecord(lottery: 'bogota', number: 24, amount: 50000),
      ),
      isTrue,
    );
    expect(
      store.add(
        const LotteryRecord(lottery: 'bogota', number: 24, amount: 40000),
      ),
      isFalse,
    );
    expect(
      store.add(
        const LotteryRecord(lottery: 'medellin', number: 24, amount: 40000),
      ),
      isTrue,
    );
  });

  test('permite editar el precio del mismo número', () {
    final store = LotteryRecordStore();
    const previous = LotteryRecord(
      lottery: 'bogota',
      number: 24,
      amount: 15000,
    );

    store.add(previous);

    expect(
      store.edit(
        previous: previous,
        replacement: const LotteryRecord(
          lottery: 'bogota',
          number: 24,
          amount: 50000,
        ),
      ),
      isTrue,
    );
    expect(store.records.single.amount, 50000);
  });
}
