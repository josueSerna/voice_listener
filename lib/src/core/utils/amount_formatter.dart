import 'package:intl/intl.dart';

class AmountFormatter {
  static final _formatter = NumberFormat.decimalPattern('es_CO');

  static String format(double amount) {
    return amount == amount.roundToDouble()
        ? _formatter.format(amount.toInt())
        : _formatter.format(amount);
  }
}
