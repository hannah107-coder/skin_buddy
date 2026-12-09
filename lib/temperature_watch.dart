import 'dart:convert';

double? parseBleTemperature(String packet) {
  try {
    final data = jsonDecode(packet);
    final value = data is Map ? data['t'] : null;
    if (value is num && value.isFinite && value >= 0 && value <= 50) {
      return value.toDouble();
    }
  } on FormatException {
    return null;
  }
  return null;
}

/// A prototype change detector, not a clinical threshold. Learns a session
/// reference from 3 minutes of uninterrupted samples, resets after a gap.
class TemperatureWatch {
  TemperatureWatch({required this.maxGap});
  final Duration maxGap;
  static const warmup = Duration(minutes: 3);
  static const hold = Duration(seconds: 30);
  static const cooldown = Duration(minutes: 30);
  static const delta = .8;
  DateTime? _first, _last, _above, _alertAt;
  final List<double> _initial = [];
  double? reference;
  bool _armed = true;

  void reset() {
    _first = _last = _above = null;
    _initial.clear();
    reference = null;
    _armed = true;
  }

  bool add(DateTime time, double reading) {
    if (!reading.isFinite) return false;
    final last = _last;
    if (last != null && !time.isAfter(last)) return false;
    if (last != null && time.difference(last) > maxGap) reset();
    _first ??= time;
    _last = time;
    if (reference == null) {
      _initial.add(reading);
      if (_initial.length >= 5 && time.difference(_first!) >= warmup) {
        _initial.sort();
        reference = _initial[_initial.length ~/ 2];
        _initial.clear();
      }
      return false;
    }
    if (reading < reference! + delta - 1e-6) {
      _above = null;
      _armed = true;
      return false;
    }
    _above ??= time;
    if (!_armed ||
        time.difference(_above!) < hold ||
        (_alertAt != null && time.difference(_alertAt!) < cooldown)) {
      return false;
    }
    _armed = false;
    _alertAt = time;
    return true;
  }
}
