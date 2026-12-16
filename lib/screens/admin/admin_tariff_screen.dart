import 'package:flutter/material.dart';

import '../../data/api.dart';
import '../../data/labels.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/portal_data.dart';
import '../../widgets/web_shell.dart';
import 'admin_common.dart';

const _dayTypeCodes = ['MON_SAT', 'SUNDAY', 'HOLIDAY'];
const _bandCodes = ['OFF_PEAK', 'NORMAL', 'PEAK'];

List<(String, String)> _dayTypes() => [
  for (final code in _dayTypeCodes) (code, dayTypeLabel(code)),
];

Map<String, String> _bands() => {
  for (final code in _bandCodes) code: tariffBandLabel(code),
};

final _clock = RegExp(r'^(?:(?:[01]\d|2[0-3]):[0-5]\d|24:00)$');
final _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// Today's date in Vietnam (UTC+7), the day the backend checks `valid_from`
/// against.
String _vnToday() => DateTime.now()
    .toUtc()
    .add(const Duration(hours: 7))
    .toIso8601String()
    .substring(0, 10);

int _minutes(String clock) {
  final [hours, minutes] = clock.split(':').map(int.parse).toList();
  return hours * 60 + minutes;
}

String _formatClock(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

String _priceText(Object? value) {
  final price = value is num ? value : num.tryParse('$value');
  if (price == null) return '';
  return price == price.roundToDouble() ? '${price.round()}' : '$price';
}

/// One editable tariff window.
class _Window {
  _Window({
    required this.band,
    String start = '',
    String end = '',
    String price = '',
  }) : start = TextEditingController(text: start),
       end = TextEditingController(text: end),
       price = TextEditingController(text: price);

  String band;
  final TextEditingController start;
  final TextEditingController end;
  final TextEditingController price;

  void dispose() {
    start.dispose();
    end.dispose();
    price.dispose();
  }
}

List<String> _validate(Map<String, List<_Window>> drafts, String validFrom) {
  final l10n = currentL10n;
  final errors = <String>[];
  final covered = <String>{};
  for (final day in _dayTypeCodes) {
    final spans = <(int, int)>[];
    final windows = drafts[day] ?? const <_Window>[];
    for (var i = 0; i < windows.length; i++) {
      final window = windows[i];
      final start = window.start.text.trim();
      final end = window.end.text.trim();
      final price = double.tryParse(
        window.price.text.trim().replaceAll(',', '.'),
      );
      if (price == null || !price.isFinite || price < 0) {
        errors.add(l10n.adminTariffErrPrice(dayTypeLabel(day), '${i + 1}'));
      }
      if (!_clock.hasMatch(start) || !_clock.hasMatch(end)) {
        errors.add(l10n.adminTariffErrClock(dayTypeLabel(day), '${i + 1}'));
        continue;
      }
      if (_minutes(end) <= _minutes(start)) {
        errors.add(l10n.adminTariffErrEndBeforeStart(dayTypeLabel(day), start));
        continue;
      }
      spans.add((_minutes(start), _minutes(end)));
    }
    if (spans.isEmpty) continue;
    covered.add(day);
    spans.sort((a, b) => a.$1.compareTo(b.$1));
    var cursor = 0;
    for (final (start, end) in spans) {
      if (start != cursor) {
        final issue = start < cursor
            ? l10n.adminTariffIssueOverlap
            : l10n.adminTariffIssueGap;
        errors.add(
          l10n.adminTariffErrGapOverlap(
            dayTypeLabel(day),
            issue,
            _formatClock(cursor),
          ),
        );
      }
      if (end > cursor) cursor = end;
    }
    if (cursor != 24 * 60) {
      errors.add(l10n.adminTariffErrCover24h(dayTypeLabel(day)));
    }
  }
  if (!covered.containsAll(['MON_SAT', 'SUNDAY'])) {
    errors.add(l10n.adminTariffErrNeedMonSatSun);
  }
  final date = _isoDate.hasMatch(validFrom)
      ? DateTime.tryParse(validFrom)
      : null;
  if (date == null) {
    errors.add(l10n.adminTariffErrDateFmt);
  } else if (validFrom.compareTo(_vnToday()) < 0) {
    errors.add(l10n.adminTariffErrDatePast);
  }
  return errors;
}

class AdminTariffScreen extends StatefulWidget {
  const AdminTariffScreen({super.key, this.client});
  final ApiClient? client;

  @override
  State<AdminTariffScreen> createState() => _AdminTariffScreenState();

  static _AdminTariffScreenState? _active;

  static Future<bool> confirmLeave(BuildContext context) async {
    final state = _active;
    if (state == null || !state._dirty) return true;
    return _askDiscard(context);
  }
}

class _AdminTariffScreenState extends PortalRowsState<AdminTariffScreen> {
  ApiClient get _api => widget.client ?? apiClient;
  int? _selected;
  int? _draftCluster;
  bool _converted = false;
  var _day = 0;
  var _drafts = <String, List<_Window>>{};
  var _errors = <String>[];
  final _validFrom = TextEditingController(text: _vnToday());
  String? _baseline;

  @override
  Future<List<PortalRow>> loadRows() => _api.getAdminClusters();

  @override
  void initState() {
    super.initState();
    AdminTariffScreen._active = this;
  }

  String _signature() => [
    _validFrom.text.trim(),
    for (final day in _dayTypeCodes)
      for (final window in _drafts[day] ?? const <_Window>[])
        '$day|${window.band}|${window.start.text.trim()}|'
            '${window.end.text.trim()}|${window.price.text.trim()}',
  ].join(';');

  bool get _dirty => _baseline != null && _signature() != _baseline;

  Future<void> _selectCluster(int? id) async {
    if (id == null || id == _draftCluster) return;
    if (_dirty && !await _askDiscard(context)) return;
    if (mounted) setState(() => _selected = id);
  }

  @override
  void dispose() {
    if (AdminTariffScreen._active == this) AdminTariffScreen._active = null;
    _disposeDrafts(_drafts);
    _validFrom.dispose();
    super.dispose();
  }

  void _disposeDrafts(Map<String, List<_Window>> drafts) {
    for (final windows in drafts.values) {
      for (final window in windows) {
        window.dispose();
      }
    }
  }

  void _loadDrafts(PortalRow cluster) {
    final rows = portalRows(cluster['tariffs']);
    List<_Window> windowsOf(String day) => [
      for (final row in rows)
        if (row['day_type'] == day)
          _Window(
            band: _bandCodes.contains(row['band'])
                ? row['band'] as String
                : 'NORMAL',
            start: '${row['start_time'] ?? ''}',
            end: '${row['end_time'] ?? ''}',
            price: _priceText(row['price_vnd_kwh']),
          ),
    ]..sort((a, b) => a.start.text.compareTo(b.start.text));

    final drafts = {for (final day in _dayTypeCodes) day: windowsOf(day)};
    _converted = drafts['MON_SAT']!.isEmpty && drafts['SUNDAY']!.isEmpty;
    if (_converted) {
      drafts['MON_SAT'] = windowsOf('WEEKDAY');
      drafts['SUNDAY'] = windowsOf('WEEKEND');
    }
    final old = _drafts;
    WidgetsBinding.instance.addPostFrameCallback((_) => _disposeDrafts(old));
    _drafts = drafts;
    _draftCluster = (cluster['cluster_id'] as num).toInt();
    _errors = [];
    _baseline = _signature();
  }

  void _addWindow(String day) {
    final windows = _drafts[day]!;
    final start = windows.isEmpty ? '00:00' : windows.last.end.text.trim();
    setState(
      () => windows.add(
        _Window(
          band: 'NORMAL',
          start: start == '24:00' ? '' : start,
          end: '24:00',
        ),
      ),
    );
  }

  void _removeWindow(String day, _Window window) {
    setState(() => _drafts[day]!.remove(window));
    WidgetsBinding.instance.addPostFrameCallback((_) => window.dispose());
  }

  Future<void> _save(int clusterId) async {
    final validFrom = _validFrom.text.trim();
    final errors = _validate(_drafts, validFrom);
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;
    final tariffs = [
      for (final day in _dayTypeCodes)
        for (final window
            in [..._drafts[day]!]..sort(
              (a, b) => _minutes(
                a.start.text.trim(),
              ).compareTo(_minutes(b.start.text.trim())),
            ))
          {
            'day_type': day,
            'band': window.band,
            'start_time': window.start.text.trim(),
            'end_time': window.end.text.trim(),
            'price_vnd_kwh': _priceValue(window.price.text),
          },
    ];
    final saved = _signature();
    await perform(
      () async {
        final result = await _api.replaceClusterTariffs(
          clusterId,
          tariffs,
          validFrom: validFrom,
        );
        _baseline = saved;
        return result;
      },
      (result) => currentL10n.adminTariffSavedMsg(
        '${result['count'] ?? tariffs.length}',
        '${result['valid_from'] ?? validFrom}',
        optimizationLabel(result),
      ),
    );
  }

  num _priceValue(String text) {
    final price = double.parse(text.trim().replaceAll(',', '.'));
    return price == price.roundToDouble() ? price.round() : price;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dayTypes = _dayTypes();
    return WebShell(
      portal: Portal.admin,
      route: '/admin/tariff',
      title: l10n.adminTariffTitle,
      eyebrow: l10n.portalAdminTitle,
      simulationLabel: null,
      children: [
        InfoNote(l10n.adminTariffIntroNote),
        dataPane((rows) {
          if (rows.isEmpty) {
            return AppCard(child: MutedText(l10n.adminClustersEmpty));
          }
          final cluster =
              rows.where((row) => row['cluster_id'] == _selected).firstOrNull ??
              rows.first;
          final clusterId = (cluster['cluster_id'] as num).toInt();
          if (_draftCluster != clusterId) _loadDrafts(cluster);
          final (day, dayLabel) = dayTypes[_day];
          final windows = _drafts[day]!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                initialValue: clusterId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.adminForecastClusterLabel,
                ),
                items: [
                  for (final row in rows)
                    DropdownMenuItem(
                      value: (row['cluster_id'] as num).toInt(),
                      child: Text('${row['name']}'),
                    ),
                ],
                onChanged: working ? null : _selectCluster,
              ),
              const Gap(12),
              if (_converted) ...[
                InfoNote(l10n.adminTariffConvertedNote, warn: true),
                const Gap(12),
              ],
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BoldText(l10n.adminTariffEditorHeading),
                    const Gap(12),
                    Segmented(
                      items: [for (final (_, label) in dayTypes) label],
                      selected: _day,
                      onChanged: (index) => setState(() => _day = index),
                    ),
                    const Gap(12),
                    if (day == 'HOLIDAY') ...[
                      MutedText(l10n.adminTariffHolidayNote),
                      const Gap(8),
                    ],
                    if (windows.isEmpty)
                      MutedText(l10n.adminTariffDayEmpty(dayLabel)),
                    for (var i = 0; i < windows.length; i++)
                      _WindowRow(
                        key: ObjectKey(windows[i]),
                        day: day,
                        index: i,
                        window: windows[i],
                        onBand: (band) =>
                            setState(() => windows[i].band = band),
                        onRemove: () => _removeWindow(day, windows[i]),
                      ),
                    const Gap(4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => _addWindow(day),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(l10n.adminTariffAddWindow),
                      ),
                    ),
                    const Gap(12),
                    SizedBox(
                      width: 220,
                      child: TextFormField(
                        key: const ValueKey('tariff-valid-from'),
                        controller: _validFrom,
                        decoration: InputDecoration(
                          labelText: l10n.adminTariffValidFromLabel,
                        ),
                      ),
                    ),
                    const Gap(16),
                    if (_errors.isNotEmpty) ...[
                      InfoNote(
                        l10n.adminTariffValidationHeader(
                          _errors.map((error) => '• $error').join('\n'),
                        ),
                        warn: true,
                      ),
                      const Gap(12),
                    ],
                    Align(
                      alignment: Alignment.centerLeft,
                      child: WebBtn(
                        l10n.adminTariffSaveBtn,
                        primary: true,
                        icon: Icons.save_outlined,
                        onTap: working ? null : () => _save(clusterId),
                      ),
                    ),
                  ],
                ),
              ),
              ...operationFeedback,
              const Gap(12),
              _CurrentTariffs(rows: portalRows(cluster['tariffs'])),
            ],
          );
        }),
      ],
    );
  }
}

Future<bool> _askDiscard(BuildContext context) async {
  final l10n = context.l10n;
  final leave = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      key: const ValueKey('tariff-unsaved-dialog'),
      title: Text(l10n.adminTariffDiscardTitle),
      content: Text(l10n.adminTariffDiscardBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.adminTariffStayBtn),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.adminTariffDiscardBtn),
        ),
      ],
    ),
  );
  return leave == true;
}

class _WindowRow extends StatelessWidget {
  const _WindowRow({
    super.key,
    required this.day,
    required this.index,
    required this.window,
    required this.onBand,
    required this.onRemove,
  });

  final String day;
  final int index;
  final _Window window;
  final ValueChanged<String> onBand;
  final VoidCallback onRemove;

  Widget _text(String name, String label, TextEditingController controller) =>
      TextFormField(
        key: ValueKey('tariff-$day-$index-$name'),
        controller: controller,
        decoration: InputDecoration(labelText: label),
        keyboardType: name == 'price'
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.datetime,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bands = _bands();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 96,
            child: _text('start', l10n.adminTariffFieldStart, window.start),
          ),
          SizedBox(
            width: 96,
            child: _text('end', l10n.adminTariffFieldEnd, window.end),
          ),
          SizedBox(
            width: 160,
            child: DropdownButtonFormField<String>(
              key: ValueKey('tariff-$day-$index-band'),
              initialValue: window.band,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.adminTariffFieldBand),
              items: [
                for (final MapEntry(:key, :value) in bands.entries)
                  DropdownMenuItem(value: key, child: Text(value)),
              ],
              onChanged: (band) {
                if (band != null) onBand(band);
              },
            ),
          ),
          SizedBox(
            width: 140,
            child: _text('price', l10n.adminTariffFieldPrice, window.price),
          ),
          IconButton(
            tooltip: l10n.adminTariffRemoveTooltip,
            onPressed: onRemove,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}

class _CurrentTariffs extends StatelessWidget {
  const _CurrentTariffs({required this.rows});

  final List<PortalRow> rows;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BoldText(l10n.adminTariffCurrentHeading),
          if (rows.isEmpty) MutedText(l10n.adminTariffCurrentEmpty),
          for (final row in rows)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${row['day_type']} · ${row['start_time']}–${row['end_time']} · '
                '${row['band']}',
                style: AppFonts.body(size: 13, color: AppColors.ink),
              ),
              subtitle: MutedText(row['source_ref']?.toString() ?? '—'),
              trailing: BoldText(formatVndPerKwh(row['price_vnd_kwh'] as num)),
            ),
        ],
      ),
    );
  }
}
