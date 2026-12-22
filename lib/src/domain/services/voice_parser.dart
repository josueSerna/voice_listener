import '../entities/lottery.dart';
import '../entities/voice_command.dart';
import '../entities/voice_result.dart';

class VoiceParser {
  static const _numberWordPattern =
      r'(?:cero|uno|un|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciseis|dieciséis|diecisiete|dieciocho|diecinueve|veinte|treinta|cuarenta|cincuenta|sesenta|setenta|ochenta|noventa|cien|ciento|doscientos|trescientos|cuatrocientos|quinientos|seiscientos|setecientos|ochocientos|novecientos)';
  static const _amountPattern =
      '(?:[\\d.,]+|$_numberWordPattern|mil|millon(?:es)?|billon(?:es)?)'
      '(?:\\s+(?:y\\s+)?(?:[\\d.,]+|$_numberWordPattern|mil|millon(?:es)?|billon(?:es)?))*';
  static const _numberPattern =
      '(?:[.,\\d]+(?:\\s+[.,\\d]+){0,2}|$_numberWordPattern'
      '(?:\\s+(?:y\\s+)?$_numberWordPattern){0,9})';

  final List<Lottery> lotteries;
  late final RegExp _editPattern;
  late final RegExp _commandPattern;
  late final RegExp _combinedCommandPattern;
  late final Map<String, String> _canonicalNames;

  VoiceParser({required List<Lottery> lotteries})
    : lotteries = List.unmodifiable(lotteries) {
    _canonicalNames = {
      for (final lottery in this.lotteries)
        _normalize(lottery.name): lottery.name,
    };
    final names = _canonicalNames.keys.map(RegExp.escape).join('|');

    _editPattern = RegExp(
      '^edita\\s+($names)\\s*,?\\s+numero\\s+($_numberPattern)\\s*,?\\s+precio\\s+($_amountPattern)'
      '\\s+por\\s+($names)\\s*,?\\s+numero\\s+($_numberPattern)\\s*,?\\s+precio\\s+($_amountPattern)'
      r'$',
    );
    _commandPattern = RegExp(
      '^(?:(elimina|eliminar|borra|borrar)\\s+)?'
      '($names)\\s*,?\\s+numero\\s+($_numberPattern)\\s*,?\\s+precio\\s+($_amountPattern)'
      r'$',
    );
    _combinedCommandPattern = RegExp(
      '($names)\\s*,?\\s+numero\\s+combinado\\s+($_numberPattern)'
      '\\s*,?\\s+precio\\s+($_amountPattern)'
      r'$',
    );
  }

  VoiceCommand? parse(VoiceResult result) {
    print(
      '[VoiceParser] entrada: text="${result.text}", '
      'isFinal=${result.isFinal}',
    );
    final text = _normalize(result.text);
    print('[VoiceParser] normalizado: "$text"');
    print('[VoiceParser] editPattern: ${_editPattern.pattern}');
    print('[VoiceParser] commandPattern: ${_commandPattern.pattern}');
    print('[VoiceParser] combinedPattern: ${_combinedCommandPattern.pattern}');
    final editMatch = _editPattern.firstMatch(text);
    if (editMatch != null) {
      print('[VoiceParser] coincidencia: editar');
      print('[VoiceParser] grupos editar: ${_groups(editMatch)}');
      return _createEditCommand(editMatch);
    }

    final combinedMatch = _combinedCommandPattern.firstMatch(text);
    if (combinedMatch != null) {
      print('[VoiceParser] coincidencia: combinado');
      print('[VoiceParser] grupos combinado: ${_groups(combinedMatch)}');
      final numberText = combinedMatch.group(2)!;
      final number = _parseNumber(numberText);
      final amount = _parseAmount(combinedMatch.group(3)!);
      print(
        '[VoiceParser] combinado convertido: numberText="$numberText", '
        'number=$number, amount=${combinedMatch.group(3)} -> $amount',
      );
      if (number == null || amount == null) {
        print('[VoiceParser] null: combinado con conversión inválida');
        return null;
      }

      return VoiceCommand(
        action: VoiceCommandAction.add,
        lottery: _canonicalNames[combinedMatch.group(1)!]!,
        number: number,
        numberText: _numberText(numberText, number),
        amount: amount,
        isCombined: true,
      );
    }

    final match = _commandPattern.firstMatch(text);
    if (match == null) {
      print('[VoiceParser] null: ningún patrón coincide');
      return null;
    }

    print('[VoiceParser] coincidencia: guardar/eliminar');
    print('[VoiceParser] grupos comando: ${_groups(match)}');
    final numberText = match.group(3)!;
    final action = _parseAction(match.group(1));
    final number = _parseNumber(numberText);
    final amount = _parseAmount(match.group(4)!);
    print(
      '[VoiceParser] convertido: action=$action, numberText="$numberText", '
      'number=$number, amountText="${match.group(4)}", amount=$amount',
    );
    if (number == null || amount == null) {
      print('[VoiceParser] null: número o precio inválido');
      return null;
    }

    final command = VoiceCommand(
      action: action,
      lottery: _canonicalNames[match.group(2)!]!,
      number: number,
      numberText: _numberText(numberText, number),
      amount: amount,
      isCombined: false,
    );
    print(
      '[VoiceParser] comando creado: lottery=${command.lottery}, '
      'number=${command.number}, amount=${command.amount}, '
      'isCombined=${command.isCombined}',
    );
    return command;
  }

  List<String?> _groups(RegExpMatch match) {
    return List.generate(match.groupCount, (index) => match.group(index + 1));
  }

  String errorMessageFor(VoiceResult result) {
    final text = _normalize(result.text);
    if (text.startsWith('elimina ') ||
        text.startsWith('eliminar ') ||
        text.startsWith('borra ') ||
        text.startsWith('borrar ')) {
      return 'No entendí la eliminación. Di: elimina lotería, número y precio.';
    }
    if (text.startsWith('edita ')) {
      return 'No entendí la edición. Di: edita registro anterior por registro nuevo.';
    }
    return 'No entendí. Di: lotería, número y precio.';
  }

  VoiceCommand? _createEditCommand(RegExpMatch match) {
    final previousNumberText = match.group(2)!;
    final previousNumber = _parseNumber(previousNumberText);
    final previousAmount = _parseAmount(match.group(3)!);
    final newNumberText = match.group(5)!;
    final newNumber = _parseNumber(newNumberText);
    final newAmount = _parseAmount(match.group(6)!);
    print(
      '[VoiceParser] editar convertido: previousNumberText="$previousNumberText", '
      'previousNumber=$previousNumber, previousAmount=$previousAmount, '
      'newNumberText="$newNumberText", newNumber=$newNumber, '
      'newAmount=$newAmount',
    );

    if (previousNumber == null ||
        previousAmount == null ||
        newNumber == null ||
        newAmount == null) {
      print('[VoiceParser] null: edición con conversión inválida');
      return null;
    }

    final command = VoiceCommand(
      action: VoiceCommandAction.edit,
      lottery: _canonicalNames[match.group(4)!]!,
      number: newNumber,
      numberText: _numberText(newNumberText, newNumber),
      amount: newAmount,
      isCombined: false,
      previousLottery: _canonicalNames[match.group(1)!]!,
      previousNumber: previousNumber,
      previousNumberText: _numberText(previousNumberText, previousNumber),
      previousAmount: previousAmount,
      previousIsCombined: false,
    );
    print('[VoiceParser] comando editar creado: $command');
    return command;
  }

  String _normalize(String text) {
    final normalizedText = text
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    print('[VoiceParser] _normalize salida: "$normalizedText"');
    return normalizedText;
  }

  int? _parseNumber(String value) {
    print('[VoiceParser] _parseNumber entrada: "$value"');
    final digits = value.replaceAll(RegExp(r'[\s.,]'), '');
    final numericValue = int.tryParse(digits);
    if (numericValue != null) {
      print('[VoiceParser] _parseNumber numérico: $numericValue');
      return numericValue;
    }

    final words = value.trim().split(RegExp(r'\s+'));
    var total = 0;
    var current = 0;
    for (final word in words) {
      if (word == 'y') {
        print('[VoiceParser] _parseNumber ignora conjunción "y"');
        continue;
      }

      final small = _smallNumberWords[word];
      if (small != null) {
        print('[VoiceParser] _parseNumber palabra pequeña: $word=$small');
        current += small;
        continue;
      }

      final tens = _tensNumberWords[word];
      if (tens != null) {
        print('[VoiceParser] _parseNumber decena: $word=$tens');
        current += tens;
        continue;
      }

      final hundreds = _hundredsNumberWords[word];
      if (hundreds != null) {
        print('[VoiceParser] _parseNumber centena: $word=$hundreds');
        total += (current == 0 ? 1 : current) * hundreds;
        current = 0;
      }
    }

    final parsed = total + current;
    print('[VoiceParser] _parseNumber palabras resultado: $parsed');
    return parsed == 0 && !words.contains('cero') ? null : parsed;
  }

  String _numberText(String value, int parsed) {
    final digits = value.replaceAll(RegExp(r'[\s.,]'), '');
    if (int.tryParse(digits) != null) {
      return digits;
    }

    final words = value.trim().split(RegExp(r'\s+'));
    final leadingZeros = words.takeWhile((word) => word == 'cero').length;
    return leadingZeros > 0
        ? '${'0' * leadingZeros}${parsed == 0 ? '' : parsed}'
        : parsed.toString();
  }

  static const _smallNumberWords = <String, int>{
    'cero': 0,
    'un': 1,
    'uno': 1,
    'una': 1,
    'dos': 2,
    'tres': 3,
    'cuatro': 4,
    'cinco': 5,
    'seis': 6,
    'siete': 7,
    'ocho': 8,
    'nueve': 9,
    'diez': 10,
    'once': 11,
    'doce': 12,
    'trece': 13,
    'catorce': 14,
    'quince': 15,
    'dieciseis': 16,
    'dieciséis': 16,
    'diecisiete': 17,
    'dieciocho': 18,
    'diecinueve': 19,
  };

  static const _tensNumberWords = <String, int>{
    'veinte': 20,
    'treinta': 30,
    'cuarenta': 40,
    'cincuenta': 50,
    'sesenta': 60,
    'setenta': 70,
    'ochenta': 80,
    'noventa': 90,
  };

  static const _hundredsNumberWords = <String, int>{
    'cien': 100,
    'ciento': 100,
    'doscientos': 200,
    'trescientos': 300,
    'cuatrocientos': 400,
    'quinientos': 500,
    'seiscientos': 600,
    'setecientos': 700,
    'ochocientos': 800,
    'novecientos': 900,
  };

  VoiceCommandAction _parseAction(String? action) {
    return action == null ? VoiceCommandAction.add : VoiceCommandAction.delete;
  }

  double? _parseAmount(String value) {
    print('[VoiceParser] _parseAmount entrada: "$value"');
    final normalized = value.trim();
    if (normalized.contains(' ')) {
      final blocks = normalized.split(RegExp(r'\s+'));
      if (blocks.every((block) => RegExp(r'^[\d.,]+$').hasMatch(block))) {
        final parsed = double.tryParse(
          blocks.map((block) => block.replaceAll(RegExp(r'[.,]'), '')).join(),
        );
        print(
          '[VoiceParser] _parseAmount bloques numéricos: $blocks -> $parsed',
        );
        return parsed;
      }
    }
    if (RegExp(r'[a-z]').hasMatch(normalized)) {
      final parsed = _parseSpanishAmount(normalized);
      print('[VoiceParser] _parseAmount español resultado: $parsed');
      return parsed;
    }

    final scaleMatch = RegExp(
      r'^([\d.,]+|uno|un|una)\s+(mil\s+millones|mil|millon(?:es)?|billon(?:es)?)$',
    ).firstMatch(normalized);

    if (scaleMatch != null) {
      final base = _parseNumericPart(scaleMatch.group(1)!);
      final scale = switch (scaleMatch.group(2)) {
        'mil' => 1000,
        'millon' || 'millones' => 1000000,
        'billon' || 'billones' => 1000000000000,
        'mil millones' => 1000000000,
        _ => 1,
      };
      return base == null ? null : base * scale;
    }

    return _parseNumericPart(normalized);
  }

  double? _parseSpanishAmount(String value) {
    print('[VoiceParser] _parseSpanishAmount entrada: "$value"');
    final words = value.split(RegExp(r'\s+'));
    var total = 0.0;
    var group = <String>[];
    var largestScale = 1;
    var index = 0;

    while (index < words.length) {
      final word = words[index];
      print(
        '[VoiceParser] amount token: word="$word", total=$total, group=$group',
      );

      if (word == 'mil' &&
          index + 1 < words.length &&
          (words[index + 1] == 'millon' || words[index + 1] == 'millones')) {
        final groupValue = _parseSpanishGroup(group);
        if (groupValue == null) {
          return null;
        }

        total += (groupValue == 0 ? 1 : groupValue) * 1000000000;
        largestScale = 1000000000;
        group = <String>[];
        index += 2;
        continue;
      }

      final scale = switch (word) {
        'mil' => 1000,
        'millon' || 'millones' => 1000000,
        'billon' || 'billones' => 1000000000000,
        _ => null,
      };

      if (scale == null) {
        group.add(word);
        index++;
        continue;
      }

      final groupValue = _parseSpanishGroup(group);
      if (groupValue == null) {
        return null;
      }

      final multiplier = groupValue == 0 ? 1 : groupValue;
      total += multiplier * scale;
      largestScale = scale > largestScale ? scale : largestScale;
      group = <String>[];
      index++;
    }

    final remainder = _parseSpanishGroup(group);
    if (remainder == null) {
      return null;
    }

    // In everyday speech, "dos millones quinientos" means 2,500,000.
    // Explicit "mil" is already applied while walking the tokens above.
    final hasMillionScale = largestScale >= 1000000;
    final hasExplicitThousand = words.contains('mil');
    final scaledRemainder =
        hasMillionScale && !hasExplicitThousand && remainder >= 100;
    total += scaledRemainder ? remainder * 1000 : remainder;

    final parsed = total;
    print('[VoiceParser] _parseSpanishAmount resultado: $parsed');
    return parsed;
  }

  double? _parseSpanishGroup(List<String> words) {
    if (words.isEmpty) {
      return 0;
    }

    var total = 0.0;
    var current = 0.0;
    for (final word in words) {
      if (word == 'y') {
        continue;
      }

      final value = _parseAmountNumberToken(word);
      if (value == null) {
        return null;
      }
      current += value;
    }

    total += current;
    return total;
  }

  double? _parseAmountNumberToken(String word) {
    final numericValue = double.tryParse(word.replaceAll(',', '.'));
    if (numericValue != null) {
      return numericValue;
    }

    return (_smallNumberWords[word] ??
            _tensNumberWords[word] ??
            _hundredsNumberWords[word])
        ?.toDouble();
  }

  double? _parseNumericPart(String value) {
    if (value == 'un' || value == 'uno' || value == 'una') {
      return 1;
    }

    if (RegExp(r'^\d{1,3}(?:[.,]\d{3})+$').hasMatch(value) ||
        RegExp(r'^\d+(?:[.,]\d{3}){2,}$').hasMatch(value)) {
      return double.tryParse(value.replaceAll(RegExp(r'[.,]'), ''));
    }

    return double.tryParse(value.replaceAll(',', '.'));
  }
}
