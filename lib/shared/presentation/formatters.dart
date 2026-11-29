/// Formatos de fecha y edad en español, sin depender de intl.
class Formatters {
  const Formatters._();

  static const _months = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  /// 12 sep 2026
  static String date(DateTime value) {
    final local = value.toLocal();
    return '${local.day} ${_months[local.month - 1]} ${local.year}';
  }

  /// 12 sep 2026, 10:45
  static String dateTime(DateTime value) => '${date(value)}, ${time(value)}';

  /// "1 paciente registrado", "3 pacientes registrados".
  static String count(int value, String singular, String plural) => '$value ${value == 1 ? singular : plural}';

  /// 10:45
  static String time(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// "12.1 kg", "28 kg".
  static String weight(double kg) {
    final fixed = kg.toStringAsFixed(1);
    return '${fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed} kg';
  }

  /// "3 años", "1 año", "5 meses", "Menos de 1 mes".
  static String age(DateTime birthDate, {DateTime? now}) {
    final today = now ?? DateTime.now();
    var months = (today.year - birthDate.year) * 12 + today.month - birthDate.month;
    if (today.day < birthDate.day) months--;
    if (months < 1) return 'Menos de 1 mes';
    if (months < 12) return months == 1 ? '1 mes' : '$months meses';
    final years = months ~/ 12;
    return years == 1 ? '1 año' : '$years años';
  }
}
