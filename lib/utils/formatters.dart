class Formatters {
  static String amount(double value) {
    final isInt = value == value.roundToDouble();
    final raw = isInt ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
    final parts = raw.split('.');
    final grouped = parts[0].replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
    return parts.length == 1 ? grouped : '$grouped.${parts[1]}';
  }

  static String isoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String displayDate(String iso) {
    if (iso.length >= 10) {
      return '${iso.substring(8, 10)}/${iso.substring(5, 7)}/${iso.substring(0, 4)}';
    }
    return iso;
  }

  static double? parseAmount(String raw) {
    var text = raw.trim().replaceAll(',', '').replaceAll('٬', '').replaceAll(' ', '');
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    for (var i = 0; i < eastern.length; i++) {
      text = text.replaceAll(eastern[i], '$i');
    }
    return double.tryParse(text);
  }
}
