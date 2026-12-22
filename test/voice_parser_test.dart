import 'package:flutter_test/flutter_test.dart';
import 'package:voice_listener/voice_listener.dart';

final _lotteries = [
  const Lottery(name: 'Bogota'),
  const Lottery(name: 'Medellin'),
  const Lottery(name: 'Risaralda'),
];

void main() {
  test('interpreta un registro para guardar', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'Risaralda, numero 24, precio 3000',
        isFinal: true,
      ),
    );

    expect(command?.action, VoiceCommandAction.add);
    expect(command?.lottery, 'Risaralda');
    expect(command?.number, 24);
    expect(command?.amount, 3000);
    expect(command?.isCombined, isFalse);
  });

  test('concatena bloques y marca el número como combinado', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'Risaralda, numero combinado 24 84, precio 3000',
        isFinal: true,
      ),
    );

    expect(command?.number, 2484);
    expect(command?.isCombined, isTrue);
  });

  test('acepta bloques separados sin marcar combinado', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'Risaralda, numero 24 84, precio 3000',
        isFinal: true,
      ),
    );

    expect(command?.number, 2484);
    expect(command?.isCombined, isFalse);
  });

  test('eliminar acepta bloques separados sin marcar combinado', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'elimina Risaralda, numero 24 84, precio 3000',
        isFinal: true,
      ),
    );

    expect(command?.number, 2484);
    expect(command?.isCombined, isFalse);
  });

  test('interpreta una orden para eliminar', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'elimina Risaralda, numero 14, precio 3000',
        isFinal: true,
      ),
    );

    expect(command?.action, VoiceCommandAction.delete);
    expect(command?.lottery, 'Risaralda');
    expect(command?.number, 14);
    expect(command?.amount, 3000);
  });

  test('interpreta una orden para editar', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text:
            'edita Bogota numero 24 precio 15 por Bogota numero 25 precio 15,000',
        isFinal: true,
      ),
    );

    expect(command?.action, VoiceCommandAction.edit);
    expect(command?.previousLottery, 'Bogota');
    expect(command?.previousNumber, 24);
    expect(command?.previousAmount, 15);
    expect(command?.lottery, 'Bogota');
    expect(command?.number, 25);
    expect(command?.amount, 15000);
    expect(command?.isCombined, isFalse);
  });

  test('convierte precios expresados en miles', () {
    final parser = VoiceParser(lotteries: _lotteries);

    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 24 precio 15 mil',
              isFinal: true,
            ),
          )
          ?.amount,
      15000,
    );

    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 24 precio 50.000',
              isFinal: true,
            ),
          )
          ?.amount,
      50000,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 53 precio 2,400,350',
              isFinal: true,
            ),
          )
          ?.amount,
      2400350,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 54 precio 2.400.350',
              isFinal: true,
            ),
          )
          ?.amount,
      2400350,
    );
  });

  test('convierte millones, billones y mil millones', () {
    final parser = VoiceParser(lotteries: _lotteries);

    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 24 precio 15 millones',
              isFinal: true,
            ),
          )
          ?.amount,
      15000000,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 25 precio 2 billones',
              isFinal: true,
            ),
          )
          ?.amount,
      2000000000000,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 26 precio 3 mil millones',
              isFinal: true,
            ),
          )
          ?.amount,
      3000000000,
    );
  });

  test('interpreta número y precio expresados en palabras', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'Risaralda numero cuarenta precio un millon',
        isFinal: true,
      ),
    );

    expect(command?.number, 40);
    expect(command?.amount, 1000000);
    expect(command?.isCombined, isFalse);
  });

  test('interpreta cantidades completas después de un millón', () {
    final parser = VoiceParser(lotteries: _lotteries);

    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 41 precio un millon uno',
              isFinal: true,
            ),
          )
          ?.amount,
      1000001,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 42 precio dos millones trescientos mil',
              isFinal: true,
            ),
          )
          ?.amount,
      2300000,
    );

    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 43 precio un millon quinientos',
              isFinal: true,
            ),
          )
          ?.amount,
      1500000,
    );

    final rangeValues = <String, double>{
      'un millon uno': 1000001,
      'un millon novecientos noventa y nueve mil novecientos noventa y nueve':
          1999999,
      'dos millones quinientos mil': 2500000,
      'tres millones quinientos mil cuatrocientos': 3500400,
      'nueve millones novecientos noventa y nueve mil novecientos noventa y nueve':
          9999999,
    };

    for (final entry in rangeValues.entries) {
      final command = parser.parse(
        VoiceResult(
          text: 'Risaralda numero 70 precio ${entry.key}',
          isFinal: true,
        ),
      );
      expect(command?.amount, entry.value, reason: entry.key);
    }

    final allValues = <String, double>{
      'un millon': 1000000,
      'un millon uno': 1000001,
      'un millon dos': 1000002,
      'un millon quinientos': 1500000,
      'un millon quinientos mil': 1500000,
      'dos millones quinientos': 2500000,
      'tres millones 550': 3550000,
      'dos millones 800 mil 400': 2800400,
      'tres mil millones': 3000000000,
    };

    for (final entry in allValues.entries) {
      final command = parser.parse(
        VoiceResult(
          text: 'Risaralda numero 60 precio ${entry.key}',
          isFinal: true,
        ),
      );
      expect(command?.amount, entry.value, reason: entry.key);
    }
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 49 precio 2 millones quinientos',
              isFinal: true,
            ),
          )
          ?.amount,
      2500000,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 51 precio 2 millones quinientos',
              isFinal: true,
            ),
          )
          ?.amount,
      2500000,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 52 precio 2 millones 500',
              isFinal: true,
            ),
          )
          ?.amount,
      2500000,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 50 precio 3 500 400',
              isFinal: true,
            ),
          )
          ?.amount,
      3500400,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero cuarenta precio un millon quinientos mil',
              isFinal: true,
            ),
          )
          ?.amount,
      1500000,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 47 precio un millon quinientos mil',
              isFinal: true,
            ),
          )
          ?.amount,
      1500000,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 46 precio millon 500',
              isFinal: true,
            ),
          )
          ?.amount,
      1500000,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 44 precio tres millones 550',
              isFinal: true,
            ),
          )
          ?.amount,
      3550000,
    );
    expect(
      parser
          .parse(
            const VoiceResult(
              text: 'Risaralda numero 45 precio dos millones 800 mil 400',
              isFinal: true,
            ),
          )
          ?.amount,
      2800400,
    );
  });

  test('mantiene un precio literal de mil quinientos', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'Risaralda numero 48 precio 1,500',
        isFinal: true,
      ),
    );

    expect(command?.amount, 1500);
  });

  test('limpia puntos y comas del número reconocido', () {
    final parser = VoiceParser(lotteries: _lotteries);

    final command = parser.parse(
      const VoiceResult(
        text: 'Risaralda numero .100.000 precio 50.000',
        isFinal: true,
      ),
    );

    expect(command?.number, 100000);
    expect(command?.amount, 50000);
  });

  test('rechaza una lotería que no está en el catálogo', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'Amazonas, numero 24, precio 3000',
        isFinal: true,
      ),
    );

    expect(command, isNull);
  });

  test('rechaza una frase sin estructura completa', () {
    final command = VoiceParser(
      lotteries: _lotteries,
    ).parse(const VoiceResult(text: 'Risaralda 24 3000', isFinal: true));

    expect(command, isNull);
  });

  test('conserva ceros iniciales en números hablados', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'Risaralda, numero 0024, precio 3000',
        isFinal: true,
      ),
    );

    expect(command?.number, 24);
    expect(command?.numberText, '0024');
  });

  test('conserva ceros iniciales en bloques separados', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'Risaralda, numero 00 24, precio 3000',
        isFinal: true,
      ),
    );

    expect(command?.number, 24);
    expect(command?.numberText, '0024');
  });

  test('conserva un cero inicial individual', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'Risaralda, numero 024, precio 3000',
        isFinal: true,
      ),
    );

    expect(command?.number, 24);
    expect(command?.numberText, '024');
  });

  test('conserva ceros iniciales expresados en palabras', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'Risaralda, numero cero cero veinte y cuatro, precio 3000',
        isFinal: true,
      ),
    );

    expect(command?.number, 24);
    expect(command?.numberText, '0024');
  });

  test('conserva ceros en números compuestos', () {
    final command = VoiceParser(lotteries: _lotteries).parse(
      const VoiceResult(
        text: 'Risaralda, numero combinado 0 0 24, precio 3000',
        isFinal: true,
      ),
    );

    expect(command?.number, 24);
    expect(command?.numberText, '0024');
  });
}
