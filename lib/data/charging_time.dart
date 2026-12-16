import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'locale_controller.dart';

const vietnamOffset = Duration(hours: 7);
const chargingSlot = Duration(minutes: 15);
const quickChargeStay = Duration(hours: 2);
const defaultSocTarget = 80;

DateTime floorToChargingSlot(DateTime instant) {
  final t = instant.toUtc();
  return DateTime.utc(
    t.year,
    t.month,
    t.day,
    t.hour,
    t.minute - t.minute % chargingSlot.inMinutes,
  );
}

DateTime quickChargeArrival(DateTime now) =>
    floorToChargingSlot(now).add(chargingSlot);

DateTime quickChargeDeparture(DateTime now) =>
    quickChargeArrival(now).add(quickChargeStay);

int vehicleSocTarget(Map<String, dynamic>? user) {
  final vehicles = user?['vehicles'];
  if (vehicles is! List) return defaultSocTarget;
  final list = vehicles.whereType<Map>().toList();
  if (list.isEmpty) return defaultSocTarget;
  final vehicle = list.firstWhere(
    (v) => v['is_default'] == true,
    orElse: () => list.first,
  );
  return (vehicle['default_soc_target'] as num?)?.round() ?? defaultSocTarget;
}

DateTime vietnamWallTime(DateTime instant) =>
    instant.toUtc().add(vietnamOffset);

String formatVietnamTime(DateTime instant, {Locale? locale}) {
  final time = vietnamWallTime(instant);
  return DateFormat('HH:mm', 'en_US').format(time);
}

String formatChargingDate(DateTime date, {Locale? locale}) {
  final loc = locale ?? appLocaleController.value;
  if (loc.languageCode == 'en') {
    return DateFormat('dd MMM yyyy', 'en_US').format(date);
  }
  return '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year}';
}

String formatVietnamShortDate(DateTime instant, {Locale? locale}) {
  final d = vietnamWallTime(instant);
  final loc = locale ?? appLocaleController.value;
  if (loc.languageCode == 'en') {
    return DateFormat('dd MMM', 'en_US').format(d);
  }
  return '${_twoDigits(d.day)}/${_twoDigits(d.month)}';
}

String formatVietnamWeekdayDate(DateTime instant, {Locale? locale}) {
  final d = vietnamWallTime(instant);
  final loc = locale ?? appLocaleController.value;
  if (loc.languageCode == 'en') {
    return DateFormat('E dd MMM', 'en_US').format(d);
  }
  const names = {
    DateTime.monday: 'Thứ Hai',
    DateTime.tuesday: 'Thứ Ba',
    DateTime.wednesday: 'Thứ Tư',
    DateTime.thursday: 'Thứ Năm',
    DateTime.friday: 'Thứ Sáu',
    DateTime.saturday: 'Thứ Bảy',
    DateTime.sunday: 'Chủ Nhật',
  };
  return '${names[d.weekday] ?? ''} ${_twoDigits(d.day)}/${_twoDigits(d.month)}';
}

String formatDurationVi(int minutes, {Locale? locale}) {
  final isEn = (locale ?? appLocaleController.value).languageCode == 'en';
  if (minutes <= 0) return isEn ? '0 min' : '0 phút';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (isEn) {
    if (h == 0) return '$m min';
    if (m == 0) return '$h hr';
    return '$h hr $m min';
  }
  if (h == 0) return '$m phút';
  if (m == 0) return '$h giờ';
  return '$h giờ $m phút';
}

String formatCountdownMmSs(int totalSeconds) {
  final clamped = totalSeconds < 0 ? 0 : totalSeconds;
  final m = clamped ~/ 60;
  final s = clamped % 60;
  return '$m:${_twoDigits(s)}';
}

/// ISO 8601 in Vietnam time with an explicit offset, e.g.
/// `2026-12-10T17:30:00+07:00`, as the API expects.
String formatVietnamIso(DateTime instant) {
  final t = vietnamWallTime(instant);
  return '${t.year}-${_twoDigits(t.month)}-${_twoDigits(t.day)}'
      'T${_twoDigits(t.hour)}:${_twoDigits(t.minute)}:'
      '${_twoDigits(t.second)}+07:00';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
