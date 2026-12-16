import '../l10n/l10n.dart';

String _code(Object? value) => (value ?? '').toString().trim().toUpperCase();

String requestStatusLabel(Object? status, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(status)) {
    'PENDING' => t.statusRequestPending,
    'SCHEDULED' => t.statusRequestScheduled,
    'CONFIRMED' => t.statusRequestConfirmed,
    'CHARGING' => t.statusRequestCharging,
    'DONE' || 'COMPLETED' => t.statusRequestDone,
    'CANCELLED' => t.statusRequestCancelled,
    'FAILED' => t.statusRequestFailed,
    'NO_SHOW' => t.statusRequestNoShow,
    '' => t.commonNone,
    final other => other,
  };
}

String stationStatusLabel(Object? status, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(status)) {
    'PENDING' => t.statusStationPending,
    'ACTIVE' => t.statusStationActive,
    'MAINTENANCE' => t.statusStationMaintenance,
    'OFFLINE' => t.statusStationOffline,
    'REJECTED' => t.statusStationRejected,
    'LOCKED' => t.statusStationLocked,
    '' => t.commonNone,
    final other => other,
  };
}

String portStatusLabel(Object? status, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(status)) {
    'ACTIVE' => t.statusPortActive,
    'MAINTENANCE' => t.statusPortMaintenance,
    'OFFLINE' => t.statusPortOffline,
    'OCCUPIED' => t.statusPortOccupied,
    '' => t.commonNone,
    final other => other,
  };
}

String clusterStatusLabel(Object? status, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(status)) {
    'ACTIVE' => t.statusClusterActive,
    'INACTIVE' => t.statusClusterInactive,
    'PLANNED' => t.statusClusterPlanned,
    '' => t.commonNone,
    final other => other,
  };
}

String sessionStatusLabel(Object? status, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(status)) {
    'IN_PROGRESS' || 'CHARGING' => t.statusSessionCharging,
    'COMPLETED' || 'DONE' => t.statusSessionDone,
    'STOPPED' => t.statusSessionStopped,
    'FAILED' => t.statusSessionFailed,
    '' => t.commonNone,
    final other => other,
  };
}

String jobStatusLabel(Object? status, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(status)) {
    'QUEUED' => t.statusJobQueued,
    'RUNNING' => t.statusJobRunning,
    'COMPLETED' => t.statusJobCompleted,
    'FAILED' => t.statusJobFailed,
    'SUPERSEDED' => t.statusJobSuperseded,
    'DEAD' => t.statusJobDead,
    'PENDING' => t.statusJobPending,
    'PROCESSED' => t.statusJobProcessed,
    '' => t.commonNone,
    final other => other,
  };
}

String solverStatusHint(Object? status, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(status)) {
    'OPTIMAL' => t.solverHintOptimal,
    'FEASIBLE' => t.solverHintFeasible,
    'FALLBACK' => t.solverHintFallback,
    'INFEASIBLE' => t.solverHintInfeasible,
    'ERROR' => t.solverHintError,
    _ => '',
  };
}

String controlTypeLabel(Object? value, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(value)) {
    'CONTINUOUS' => t.controlContinuous,
    'ON_OFF_SWITCH' => t.controlOnOff,
    '' => t.commonNone,
    final other => other,
  };
}

String dayTypeLabel(Object? value, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(value)) {
    'MON_SAT' => t.dayTypeMonSat,
    'SUNDAY' => t.dayTypeSunday,
    'HOLIDAY' => t.dayTypeHoliday,
    'WEEKDAY' => t.dayTypeWeekday,
    'WEEKEND' => t.dayTypeWeekend,
    '' => t.commonNone,
    final other => other,
  };
}

String tariffBandLabel(Object? value, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(value)) {
    'OFF_PEAK' => t.tariffOffPeak,
    'NORMAL' => t.tariffNormal,
    'PEAK' => t.tariffPeak,
    '' => t.commonNone,
    final other => other,
  };
}

String forecastModelLabel(Object? value, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(value)) {
    'BEST' => t.forecastBest,
    'HOURLY_MEAN' => t.forecastHourlyMean,
    'RANDOM_FOREST' => 'Random Forest',
    'XGBOOST' => 'XGBoost',
    '' => t.commonNone,
    final other => other,
  };
}

String vehicleTypeLabel(Object? value, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(value)) {
    'CAR' => t.vehicleTypeCar,
    'MOTORBIKE' => t.vehicleTypeMotorbike,
    'BOTH' => t.vehicleTypeBoth,
    '' => t.commonNone,
    final other => other,
  };
}

String sourceTypeLabel(Object? value, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(value)) {
    'REAL' => t.sourceReal,
    'SURVEY' => t.sourceSurvey,
    'SIMULATED' => t.sourceSimulated,
    '' => t.commonNone,
    final other => other,
  };
}

String requestRef(Object? id, [AppLocalizations? l10n]) =>
    (l10n ?? currentL10n).refRequest(id ?? '—');

String sessionRef(Object? id, [AppLocalizations? l10n]) =>
    (l10n ?? currentL10n).refSession(id ?? '—');

String optionKindLabel(Object? kind, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(kind)) {
    'AI_RECOMMENDED' => t.optionKindAi,
    'CHARGE_NOW' => t.optionKindChargeNow,
    'EARLIEST_FINISH' => t.optionKindEarliest,
    'CUSTOM' => t.optionKindCustom,
    '' => t.optionKindAi,
    final other => other,
  };
}

String optionCardBadge(Object? kind, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(kind)) {
    'AI_RECOMMENDED' => t.optionBadgeAi,
    'CHARGE_NOW' => t.optionBadgeChargeNow,
    'EARLIEST_FINISH' => t.optionBadgeEarliest,
    'CUSTOM' => t.optionBadgeCustom,
    '' => t.optionKindAi,
    final other => other,
  };
}

String optionCardBadgeWithMatches(
  Object? kind,
  Iterable<Object?> alsoMatches, [
  AppLocalizations? l10n,
]) {
  final t = l10n ?? currentL10n;
  final primary = _code(kind);
  final seen = <String>{if (primary.isNotEmpty) primary};
  final extras = <String>[];
  for (final item in alsoMatches) {
    final code = _code(item);
    if (code.isNotEmpty && seen.add(code)) {
      extras.add(code);
    }
  }
  if (extras.isEmpty) return optionCardBadge(kind, t);
  return [
    optionKindLabel(kind, t),
    for (final code in extras) optionKindLabel(code, t),
  ].join(' · ');
}

String optionSourceBadge(Object? kind, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (_code(kind)) {
    'AI_RECOMMENDED' || '' => t.optionKindAi,
    'CHARGE_NOW' => t.optionSourceUser(t.optionKindChargeNow),
    'EARLIEST_FINISH' => t.optionSourceUser(t.optionKindEarliest),
    'CUSTOM' => t.optionSourceUser(t.optionKindCustom),
    final other => t.optionSourceUser(other),
  };
}
