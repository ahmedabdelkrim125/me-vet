import 'package:flutter/services.dart';

String formatQuantity(num value) => _trimZeros(value.toStringAsFixed(10));

String formatDecimal(num value) => _trimZeros(value.toStringAsFixed(2));

double roundQuantity(num value) => double.parse(value.toStringAsFixed(10));

double? parseDecimal(String text) =>
    double.tryParse(_normalizeDecimal(text).trim());

String _trimZeros(String text) {
  final trimmed = text.replaceFirst(RegExp(r'\.?0+$'), '');
  return trimmed == '-0' ? '0' : trimmed;
}

String _normalizeDecimal(String text) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  var result = text.replaceAll('٫', '.').replaceAll(',', '.');
  for (var i = 0; i < 10; i++) {
    result = result.replaceAll(arabic[i], '$i').replaceAll(persian[i], '$i');
  }
  return result;
}

class DecimalInputFormatter extends TextInputFormatter {
  static final _pattern = RegExp(r'^\d*\.?\d*$');

  const DecimalInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = _normalizeDecimal(newValue.text);
    if (!_pattern.hasMatch(text)) return oldValue;
    return newValue.copyWith(text: text);
  }
}
