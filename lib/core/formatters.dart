/// Quantidades em milésimos da unidade. Dinheiro em cêntimos.
/// Evita cálculos de saldo com números binários de vírgula flutuante.
class AppFormat {
  static int? parseFixed(String text, {int places = 3}) {
    final value = text.trim().replaceAll(',', '.');
    if (!RegExp('^\\d+(?:\\.\\d{1,$places})?\$').hasMatch(value)) {
      return null;
    }
    final parts = value.split('.');
    final whole = int.tryParse(parts[0]);
    if (whole == null || whole > 9999999) return null;
    final scale = places == 3 ? 1000 : 100;
    final fraction = parts.length == 2
        ? int.parse(parts[1].padRight(places, '0')) : 0;
    return whole * scale + fraction;
  }

  static String quantity(int milli) {
    final negative = milli < 0 ? '-' : '';
    final n = milli.abs();
    final whole = n ~/ 1000;
    final rest = (n % 1000).toString().padLeft(3, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    return '$negative$whole${rest.isEmpty ? '' : ',$rest'}';
  }

  static String money(int? cents) {
    if (cents == null) return 'Preço não indicado';
    return '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')} €';
  }

  static String moneyInput(int? cents) => cents == null ? ''
      : '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';

  static String date(DateTime? value) => value == null ? 'Sem data indicada'
      : '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/${value.year}';

  static String timestamp(DateTime value) => '${date(value)} · '
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';

  static bool validEmail(String value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim());
}
