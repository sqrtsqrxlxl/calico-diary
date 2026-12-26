import '../../l10n/l10n.dart';

/// An exact decimal number, so that adding 0.1 ten times makes 1.
class Decimal implements Comparable<Decimal> {
  factory Decimal(BigInt units, int places) {
    // Without trailing zeros, equal numbers are always stored the same way.
    while (places > 0 && units.remainder(_ten) == BigInt.zero) {
      units = units ~/ _ten;
      places--;
    }
    return Decimal._(units, places);
  }
  const Decimal._(this._units, this._places);
  final BigInt _units;
  final int _places;

  static final _ten = BigInt.from(10);
  static final zero = Decimal._(BigInt.zero, 0);
  static final one = Decimal._(BigInt.one, 0);

  /// Reads "0.5", "-12" or "+3".
  static Decimal parse(String text) {
    final match = RegExp(
      r'^([+\-\u2212]?)(\d{0,12})(?:\.(\d{0,6}))?$',
    ).firstMatch(text.trim());
    final whole = match?[2] ?? '', part = match?[3] ?? '';
    if (match == null || (whole.isEmpty && part.isEmpty)) {
      throw FormatException(tr.tallyEnterANumberSuchAs2);
    }
    final units = BigInt.parse('$whole$part');
    return Decimal(
      match[1]!.isEmpty || match[1] == '+' ? units : -units,
      part.length,
    );
  }

  bool get isZero => _units == BigInt.zero;
  bool get isNegative => _units.isNegative;
  Decimal operator -() => Decimal._(-_units, _places);
  Decimal operator +(Decimal other) {
    final places = _places > other._places ? _places : other._places;
    return Decimal(_at(places) + other._at(places), places);
  }

  BigInt _at(int places) => _units * _ten.pow(places - _places);

  @override
  int compareTo(Decimal other) => (this + -other)._units.sign;
  @override
  bool operator ==(Object other) =>
      other is Decimal && other._units == _units && other._places == _places;
  @override
  int get hashCode => Object.hash(_units, _places);

  /// As it is written to the file: "-0.5".
  @override
  String toString() {
    final digits = _units.abs().toString().padLeft(_places + 1, '0');
    final split = digits.length - _places;
    return '${isNegative ? '-' : ''}${digits.substring(0, split)}'
        '${_places == 0 ? '' : '.${digits.substring(split)}'}';
  }

  /// As it is shown: "1,234.5", with a proper minus sign.
  String get label {
    final parts = toString().replaceFirst('-', '').split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+$)'),
      (_) => ',',
    );
    return '${isNegative ? '\u2212' : ''}$whole'
        '${parts.length == 1 ? '' : '.${parts[1]}'}';
  }

  /// A change: "+1", "−0.5" or "0".
  String get signed => isZero || isNegative ? label : '+$label';
}
