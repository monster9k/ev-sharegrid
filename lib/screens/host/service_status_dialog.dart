import 'package:flutter/material.dart';

import '../../data/charging_time.dart';
import '../../l10n/l10n.dart';

/// Answer of [ServiceStatusDialog].
class ServiceChange {
  const ServiceChange(this.backIn);

  /// Time until the port/station is expected back; null when unknown or
  /// when it is being put back into service.
  final Duration? backIn;
}

/// Asks before a port or a whole station changes status, because it
/// re-optimizes the whole cluster. Taking it out of service may also give
/// the expected time it comes back.
class ServiceStatusDialog extends StatefulWidget {
  const ServiceStatusDialog({
    super.key,
    required this.title,
    required this.message,
    required this.askBackIn,
  });

  final String title;
  final String message;
  final bool askBackIn;

  @override
  State<ServiceStatusDialog> createState() => _ServiceStatusDialogState();
}

class _ServiceStatusDialogState extends State<ServiceStatusDialog> {
  static const _backIn = <String, Duration?>{
    'UNKNOWN': null,
    '1H': Duration(hours: 1),
    '2H': Duration(hours: 2),
    '4H': Duration(hours: 4),
    '1D': Duration(days: 1),
  };
  String _choice = 'UNKNOWN';

  String _backInLabel(AppLocalizations l10n, String code) => switch (code) {
    '1H' => l10n.hostBackIn1h,
    '2H' => l10n.hostBackIn2h,
    '4H' => l10n.hostBackIn4h,
    '1D' => l10n.hostBackIn1d,
    _ => l10n.hostBackInUnknown,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.message),
            if (widget.askBackIn) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _choice,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.hostExpectedBackLabel,
                ),
                items: [
                  for (final code in _backIn.keys)
                    DropdownMenuItem(
                      value: code,
                      child: Text(_backInLabel(l10n, code)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _choice = value);
                },
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonBack),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            ServiceChange(widget.askBackIn ? _backIn[_choice] : null),
          ),
          child: Text(l10n.commonConfirm),
        ),
      ],
    );
  }
}

String? expectedBackLabel(Object? raw) {
  final instant = raw is String ? DateTime.tryParse(raw) : null;
  if (instant == null) return null;
  return currentL10n.hostExpectedBackAt(
    formatVietnamTime(instant),
    formatChargingDate(vietnamWallTime(instant)),
  );
}
