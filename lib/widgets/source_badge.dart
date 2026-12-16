import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme.dart';
import 'common.dart';

class SourceBadge extends StatelessWidget {
  const SourceBadge(this.code, {super.key});

  final Object? code;

  static String? labelOf(Object? code, [AppLocalizations? l10n]) {
    final t = l10n ?? currentL10n;
    return switch ('$code') {
      'TAI_CHO' || 'NHA_VAN_HANH' || 'REAL' => t.sourceBadgeVerified,
      'NIEM_YET' || 'SURVEY' => t.sourceBadgeListed,
      'ASSUMED' => t.sourceBadgeAssumed,
      'SIMULATED' => t.sourceBadgeSimulated,
      'CONFIG' => t.sourceBadgeConfig,
      'KHONG_RO' => t.sourceBadgeUnknown,
      'CHU_TRAM_KHAI' => t.sourceBadgeHostDeclared,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final label = labelOf(code, context.l10n);
    if (label == null) return const SizedBox.shrink();
    final (bg, fg) = switch ('$code') {
      'TAI_CHO' ||
      'NHA_VAN_HANH' ||
      'REAL' => (AppColors.successBg, AppColors.success),
      'NIEM_YET' || 'SURVEY' => (AppColors.sky200, AppColors.skyInk),
      'ASSUMED' || 'SIMULATED' => (AppColors.warningBg, AppColors.warning),
      _ => (AppColors.bg, AppColors.muted),
    };
    return Pill(
      label,
      bg: bg,
      fg: fg,
      radius: 6,
      size: 11,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    );
  }
}

class SourcedValue extends StatelessWidget {
  const SourcedValue(this.text, this.code, {super.key});

  final String text;
  final Object? code;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 4,
    runSpacing: 2,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [MutedText(text), SourceBadge(code)],
  );
}

class StationSources extends StatelessWidget {
  const StationSources(this.station, {super.key});

  final Map<String, dynamic> station;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final raw = station['field_sources'];
    final sources = raw is Map ? raw : const {};
    if (sources.isEmpty) return const SizedBox.shrink();
    final open24h = station['is_24h'];
    final verified = station['verified'] == true;
    Object? source(String key) {
      final code = sources[key];
      return !verified && code == 'NHA_VAN_HANH' ? 'CHU_TRAM_KHAI' : code;
    }

    final ports = station['ports'];
    final portCount = ports is List ? ports.length : station['port_count'];
    final activePorts = ports is List
        ? ports.whereType<Map>().where((p) => p['status'] == 'ACTIVE').length
        : station['active_port_count'];
    final located = station['lat'] != null && station['lng'] != null;
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        SourcedValue(
          l10n.stationSourcePowerCap(vnNum(station['station_power_kw'])),
          source('station_power_kw'),
        ),
        if (open24h != null)
          SourcedValue(
            open24h == true
                ? l10n.stationSourceOpen24h
                : l10n.stationSourceOpenRange(
                    station['open_time'] ?? '',
                    station['close_time'] ?? '',
                  ),
            source('open_hours'),
          ),
        if (portCount != null)
          SourcedValue(
            activePorts != null && activePorts != portCount
                ? l10n.stationSourcePortsWithActive(portCount, activePorts)
                : l10n.stationSourcePorts(portCount),
            source('ports'),
          ),
        if (located)
          SourcedValue(l10n.stationSourceCoordinates, source('coordinates'))
        else
          MutedText(l10n.stationSourceCoordinatesMissing),
        if (verified)
          SourcedValue(l10n.stationSourceApproved, sources['verified']),
      ],
    );
  }
}
