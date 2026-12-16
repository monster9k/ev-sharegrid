import 'package:flutter/material.dart';

import '../data/labels.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import 'api_content.dart';
import 'common.dart';

typedef PortalRow = Map<String, dynamic>;

List<PortalRow> portalRows(Object? value) =>
    value is List ? value.whereType<Map<String, dynamic>>().toList() : const [];

abstract class PortalRowsState<T extends StatefulWidget> extends State<T> {
  late Future<List<PortalRow>> _rows = loadRows();
  bool working = false;
  Object? _operationError;
  String? _result;

  Future<List<PortalRow>> loadRows();

  void refresh() => setState(() {
    _rows = loadRows();
  });

  List<Widget> get operationFeedback => [
    if (working) const LinearProgressIndicator(),
    if (_operationError != null) ApiErrorCard(error: _operationError!),
    if (_result != null) _SuccessBanner(_result!),
  ];

  Future<void> perform(
    Future<PortalRow> Function() action,
    String Function(PortalRow) describe,
  ) async {
    if (working) return;
    setState(() {
      working = true;
      _result = null;
      _operationError = null;
    });
    try {
      final result = await action();
      if (mounted) {
        setState(() => _result = describe(result));
      }
    } catch (error) {
      if (mounted) setState(() => _operationError = error);
    } finally {
      if (mounted) {
        setState(() {
          working = false;
          _rows = loadRows();
        });
      }
    }
  }

  Widget dataPane(Widget Function(List<PortalRow>) builder) =>
      FutureBuilder<List<PortalRow>>(
        future: _rows,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ApiErrorCard(error: snapshot.error!, onRetry: refresh);
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LinearProgressIndicator();
          }
          return builder(snapshot.data ?? const []);
        },
      );
}

String optimizationLabel(PortalRow result, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (result) {
    {'optimization_status': final Object status} => t.portalOptDone(
      solverStatusHint(status, t).isEmpty
          ? status
          : solverStatusHint(status, t),
    ),
    {'job_id': final Object _} => t.portalOptQueued,
    {'job_id': null} => t.portalOptNotNeeded,
    _ => t.portalOptWaiting,
  };
}

class _SuccessBanner extends StatelessWidget {
  const _SuccessBanner(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    container: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.successBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_outline,
            size: 18,
            color: AppColors.success,
          ),
          const Gap(8),
          Expanded(child: BoldText(text, size: 14, color: AppColors.ink)),
        ],
      ),
    ),
  );
}

class PortalField {
  const PortalField(
    this.label, {
    this.initial = '',
    this.choices = const [],
    this.choiceLabel,
    this.isNumber = false,
    this.optional = false,
    this.min,
    this.minInclusive = true,
    this.max,
    this.integer = false,
    this.minLength = 0,
  });

  final String label;
  final String initial;
  final List<String> choices;
  final String Function(String)? choiceLabel;
  final bool isNumber;
  final bool optional;
  final num? min;
  final bool minInclusive;
  final num? max;
  final bool integer;
  final int minLength;

  String get _name {
    final cut = label.indexOf(' (');
    return cut < 0 ? label : label.substring(0, cut);
  }

  String? validate(String raw, [AppLocalizations? l10n]) {
    final t = l10n ?? currentL10n;
    final value = raw.trim();
    if (value.isEmpty) {
      return optional
          ? null
          : t.portalFieldRequired(
              '${_name.substring(0, 1).toLowerCase()}${_name.substring(1)}',
            );
    }
    if (!isNumber) {
      return value.length < minLength
          ? t.portalFieldMinLength(_name, minLength)
          : null;
    }
    final number = parsePortalNumber(value);
    if (number == null) return t.portalFieldMustBeNumber(_name);
    if (integer && number != number.roundToDouble()) {
      return t.portalFieldMustBeInteger(_name);
    }
    if (min case final low?) {
      if (minInclusive ? number < low : number <= low) {
        return minInclusive
            ? t.portalFieldMinInclusive(_name, vnNum(low))
            : t.portalFieldMinExclusive(_name, vnNum(low));
      }
    }
    if (max case final high? when number > high) {
      return t.portalFieldMax(_name, vnNum(high));
    }
    return null;
  }
}

double? parsePortalNumber(String raw) {
  final value = double.tryParse(raw.trim().replaceAll(',', '.'));
  return value != null && value.isFinite ? value : null;
}

Future<Map<String, String>?> askPortalFields(
  BuildContext context,
  String title,
  Map<String, PortalField> fields,
) => showDialog<Map<String, String>>(
  context: context,
  builder: (context) {
    final form = GlobalKey<FormState>();
    final values = <String, String>{};
    return AlertDialog(
      title: Text(title),
      scrollable: true,
      content: SizedBox(
        width: 380,
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in fields.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: entry.value.choices.isEmpty
                      ? TextFormField(
                          initialValue: entry.value.initial,
                          decoration: InputDecoration(
                            labelText: entry.value.label,
                          ),
                          keyboardType: entry.value.isNumber
                              ? const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                )
                              : null,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: (raw) => entry.value.validate(raw ?? ''),
                          onSaved: (value) {
                            final text = value!.trim();
                            values[entry.key] = entry.value.isNumber
                                ? text.replaceAll(',', '.')
                                : text;
                          },
                        )
                      : DropdownButtonFormField<String>(
                          initialValue: entry.value.choices.first,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: entry.value.label,
                          ),
                          items: [
                            for (final choice in entry.value.choices)
                              DropdownMenuItem(
                                value: choice,
                                child: Text(
                                  entry.value.choiceLabel?.call(choice) ??
                                      choice,
                                ),
                              ),
                          ],
                          onChanged: (_) {},
                          onSaved: (value) => values[entry.key] = value!,
                        ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () {
            final state = form.currentState!;
            if (!state.validate()) return;
            state.save();
            Navigator.pop(context, values);
          },
          child: Text(context.l10n.commonSubmit),
        ),
      ],
    );
  },
);

class HostStationMemory {
  static int? stationId;

  static PortalRow? pick(List<PortalRow> stations, int? requested) {
    if (stations.isEmpty) return null;
    PortalRow? byId(int? id) => id == null
        ? null
        : stations
              .where((row) => (row['station_id'] as num?)?.toInt() == id)
              .firstOrNull;
    final station = requested != null
        ? byId(requested)
        : byId(stationId) ?? stations.first;
    if (station != null) {
      stationId = (station['station_id'] as num).toInt();
    }
    return station;
  }
}

class PortalStationPicker extends StatelessWidget {
  const PortalStationPicker({
    super.key,
    required this.stations,
    required this.stationId,
    required this.onChanged,
  });

  final List<PortalRow> stations;
  final int stationId;
  final ValueChanged<int> onChanged;

  static String _label(PortalRow station) =>
      '#${station['station_id']} · ${station['name']}';

  @override
  Widget build(BuildContext context) => DropdownMenu<int>(
    key: ValueKey(stationId),
    initialSelection: stationId,
    expandedInsets: EdgeInsets.zero,
    enableFilter: true,
    requestFocusOnTap: true,
    menuHeight: 360,
    label: Text(context.l10n.portalStationPickerLabel),
    dropdownMenuEntries: [
      for (final station in stations)
        DropdownMenuEntry(
          value: (station['station_id'] as num).toInt(),
          label: _label(station),
        ),
    ],
    onSelected: (id) {
      if (id == null) return;
      HostStationMemory.stationId = id;
      onChanged(id);
    },
  );
}
