library;

import '../l10n/l10n.dart';

const _province = r'(1[1-9]|[2-9]\d)';
final _car = RegExp(
  '^$_province([A-Z]{1,2})[- ]?(?:(\\d{3})\\.?(\\d{2})|(\\d{4}))\$',
);
final _motorbike = RegExp(
  '^$_province[- ]?([A-Z][A-Z0-9])[- ]?(?:(\\d{3})\\.?(\\d{2})|(\\d{4}))\$',
);

String _clean(String raw) => raw
    .toUpperCase()
    .replaceAll(RegExp('[‐-―−]'), '-')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim()
    .replaceAllMapped(RegExp(r'\s*([-.])\s*'), (match) => match[1]!);

String _format(RegExpMatch match, {required bool car}) {
  final province = match[1];
  final series = match[2];
  final number = match[3] != null ? '${match[3]}.${match[4]}' : match[5];
  return car ? '$province$series-$number' : '$province-$series $number';
}

String? normalizePlate(String raw, String? vehicleType) {
  if (raw.trim().isEmpty) return null;
  final text = _clean(raw);
  if (vehicleType == null || vehicleType == 'CAR') {
    final match = _car.firstMatch(text);
    if (match != null) return _format(match, car: true);
  }
  if (vehicleType == null || vehicleType == 'MOTORBIKE') {
    final match = _motorbike.firstMatch(text);
    if (match != null) return _format(match, car: false);
  }
  return null;
}

String? plateError(String raw, String? vehicleType) {
  final l10n = currentL10n;
  if (raw.trim().isEmpty) return l10n.plateErrRequired;
  if (normalizePlate(raw, vehicleType) != null) return null;
  final (label, examples) = switch (vehicleType) {
    'CAR' => (l10n.plateVehicleCar, l10n.plateCarExamples),
    'MOTORBIKE' => (l10n.plateVehicleMotorbike, l10n.plateMotorbikeExamples),
    _ => (
      l10n.plateVehicleGeneric,
      '${l10n.plateCarExamples}; ${l10n.plateMotorbikeExamples}',
    ),
  };
  return l10n.plateErrInvalid(label, examples);
}
