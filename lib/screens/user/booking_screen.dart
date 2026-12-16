import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';
import '../../data/charging_time.dart';
import '../../data/idempotency.dart';
import '../../data/job_poller.dart';
import '../../data/labels.dart';
import '../../data/models.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    this.stationId,
    this.prefill,
    this.client,
    this.quick = false,
    this.rescheduleRequestId,
  });

  final int? stationId;
  final bool quick;
  final int? rescheduleRequestId;
  final Map<String, dynamic>? prefill;
  final ApiClient? client;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  ApiClient get _api => widget.client ?? apiClient;
  static const _eta = 0.90;
  static const _slot = Duration(minutes: 15);
  static const _horizon = Duration(hours: 24);

  List<Map<String, dynamic>> _vehicles = [];
  List<Map<String, dynamic>> _stations = [];
  Map<String, dynamic>? _vehicle;
  Map<String, dynamic>? _station;
  Map<String, dynamic>? _stationDetail;
  late DateTime _arrival;
  late DateTime _departure;
  double _socNow = 30;
  double _socTarget = 80;
  late bool _quick = widget.quick;
  bool _hourlyRounding = false;
  bool _loadingData = false;
  bool _loadingStation = false;
  bool _loadingQuote = false;
  bool _submitting = false;
  String? _loadError;
  String? _submitError;
  bool _quoteFallbackAvailable = false;
  int? _conflictingRequestId;
  final _scroll = ScrollController();

  List<Map<String, dynamic>> _suggestions = const [];

  int _step = 1;
  String? _quoteId;
  DateTime? _quoteExpiresAt;
  List<Map<String, dynamic>> _options = const [];
  List<Map<String, dynamic>> _alternatives = const [];
  String? _samePriceNote;
  String? _selectedKind;
  String? _customStartIso;
  int _remainingQuoteSeconds = 0;
  Timer? _quoteTimer;
  Timer? _customDebounce;

  String? _idempotencyKey;
  String? _keyedPayload;

  int? _pendingRequestId;
  int? _pendingJobId;
  String? _jobStatus;
  String? _pollNotice;
  JobPoller? _poller;

  bool get _isReschedule => widget.rescheduleRequestId != null;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _arrival = quickChargeArrival(now);
    _departure = quickChargeDeparture(now);
    _applyPrefillTimes();
    _applyPrefillQuote();
    _loadUserData();
  }

  @override
  void dispose() {
    _poller?.cancel();
    _quoteTimer?.cancel();
    _customDebounce?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _applyPrefillTimes() {
    final prefill = widget.prefill;
    final arrival = DateTime.tryParse(
      prefill?['arrival_time']?.toString() ?? '',
    );
    final departure = DateTime.tryParse(
      prefill?['departure_time']?.toString() ?? '',
    );
    if (arrival == null || departure == null || !departure.isAfter(arrival)) {
      return;
    }
    if (arrival.isBefore(_arrival) && !_isReschedule) {
      _departure = _arrival.add(departure.difference(arrival));
    } else {
      _arrival = arrival.toUtc();
      _departure = departure.toUtc();
    }
  }

  void _applyPrefillQuote() {
    final prefill = widget.prefill;
    final quote = prefill?['quote'];
    if (quote is Map) {
      _applyQuotePayload(Map<String, dynamic>.from(quote));
      _step = 2;
    }
  }

  Future<void> _loadUserData() async {
    final profile = _api.currentUser;
    if (profile == null) {
      setState(() => _loadError = currentL10n.bookingErrSignInLoad);
      return;
    }
    final rawVehicles = profile['vehicles'];
    final vehicles = rawVehicles is List
        ? rawVehicles.whereType<Map>().map(Map<String, dynamic>.from).toList()
        : <Map<String, dynamic>>[];
    final prefill = widget.prefill;
    final prefillVehicle = vehicles
        .where((vehicle) => vehicle['vehicle_id'] == prefill?['vehicle_id'])
        .firstOrNull;
    setState(() {
      _vehicles = vehicles;
      _vehicle =
          prefillVehicle ??
          vehicles.cast<Map<String, dynamic>?>().firstWhere(
            (vehicle) => vehicle?['is_default'] == true,
            orElse: () => vehicles.isEmpty ? null : vehicles.first,
          );
      if (_vehicle != null) {
        _socTarget =
            (_vehicle!['default_soc_target'] as num?)?.toDouble() ?? 80;
      }
      final socNow = (prefill?['soc_now'] as num?)?.toDouble();
      final socTarget = (prefill?['soc_target'] as num?)?.toDouble();
      if (socNow != null && socTarget != null && socNow < socTarget) {
        _socNow = socNow;
        _socTarget = socTarget;
      }
      _loadingData = true;
      _loadError = null;
    });
    try {
      final stations = await _api.getActiveStations();
      if (stations.isEmpty) {
        throw FormatException(currentL10n.bookingErrNoActiveStations);
      }
      final wantedStation =
          widget.stationId ?? (prefill?['station_id'] as num?)?.toInt();
      final selected = stations
          .where((station) => station['station_id'] == wantedStation)
          .firstOrNull;
      if (wantedStation != null && selected == null) {
        if (!mounted) return;
        setState(() {
          _stations = stations;
          _loadError = currentL10n.bookingErrStationInactive;
        });
        return;
      }
      final station = selected ?? stations.first;
      final detail = await _api.getStation(
        (station['station_id'] as num).toInt(),
      );
      if (!mounted) return;
      setState(() {
        _stations = stations;
        _station = station;
        _stationDetail = detail;
      });
      if (_isReschedule && _quoteId == null) {
        await _requestQuote();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _loadingData = false);
    }
  }

  Future<void> _selectStation(int stationId) async {
    final station = _stations.firstWhere(
      (item) => (item['station_id'] as num).toInt() == stationId,
    );
    setState(() {
      _station = station;
      _stationDetail = null;
      _loadingStation = true;
      _loadError = null;
      _clearQuote();
    });
    try {
      final detail = await _api.getStation(stationId);
      if (mounted && _station?['station_id'] == stationId) {
        setState(() => _stationDetail = detail);
      }
    } catch (error) {
      if (mounted && _station?['station_id'] == stationId) {
        setState(() => _loadError = _errorMessage(error));
      }
    } finally {
      if (mounted && _station?['station_id'] == stationId) {
        setState(() => _loadingStation = false);
      }
    }
  }

  void _clearQuote() {
    _quoteTimer?.cancel();
    _quoteId = null;
    _quoteExpiresAt = null;
    _options = const [];
    _alternatives = const [];
    _samePriceNote = null;
    _selectedKind = null;
    _remainingQuoteSeconds = 0;
  }

  void _leaveAfter(int hours) => setState(() {
    _arrival = _horizonStart().add(_slot);
    _departure = _arrival.add(Duration(hours: hours));
    _submitError = null;
    _quoteFallbackAvailable = false;
    _clearQuote();
  });

  void _setTarget(double target) => setState(() {
    _socTarget = target;
    if (_socNow >= target) _socNow = max(0, target - 10);
    _clearQuote();
  });

  void _startQuoteTimer() {
    _quoteTimer?.cancel();
    void tick() {
      final exp = _quoteExpiresAt;
      if (exp == null) {
        _remainingQuoteSeconds = 0;
        return;
      }
      final diff = exp.difference(DateTime.now().toUtc()).inSeconds;
      _remainingQuoteSeconds = diff > 0 ? diff : 0;
      if (_remainingQuoteSeconds == 0) {
        _quoteTimer?.cancel();
      }
    }

    tick();
    if (_remainingQuoteSeconds > 0) {
      _quoteTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) {
          _quoteTimer?.cancel();
          return;
        }
        setState(tick);
      });
    }
  }

  List<Map<String, dynamic>> get _visibleOptions => _options
      .where((o) => (o['duplicate_of']?.toString().trim() ?? '').isEmpty)
      .toList();

  String? _resolveVisibleKind(
    List<Map<String, dynamic>> allOptions,
    String? kind,
  ) {
    if (kind == null) return null;
    final match = allOptions
        .where((o) => o['option_kind']?.toString() == kind)
        .firstOrNull;
    if (match == null) return null;
    final dupOf = match['duplicate_of']?.toString().trim() ?? '';
    return dupOf.isEmpty ? kind : dupOf;
  }

  void _applyQuotePayload(Map<String, dynamic> quote, {String? preferredKind}) {
    final rawOptions = quote['options'];
    final options = rawOptions is List
        ? rawOptions.whereType<Map>().map(Map<String, dynamic>.from).toList()
        : <Map<String, dynamic>>[];
    options.sort((a, b) {
      final ak = a['option_kind']?.toString() ?? '';
      final bk = b['option_kind']?.toString() ?? '';
      if (ak == 'AI_RECOMMENDED' && bk != 'AI_RECOMMENDED') return -1;
      if (bk == 'AI_RECOMMENDED' && ak != 'AI_RECOMMENDED') return 1;
      return 0;
    });
    _quoteId = quote['quote_id']?.toString();
    _quoteExpiresAt = DateTime.tryParse(
      quote['expires_at']?.toString() ?? '',
    )?.toUtc();
    _options = options;
    final rawAlternatives = quote['alternatives'];
    _alternatives = rawAlternatives is List
        ? rawAlternatives
              .whereType<Map>()
              .map(Map<String, dynamic>.from)
              .toList()
        : const [];
    final note = quote['same_price_note']?.toString().trim() ?? '';
    _samePriceNote = note.isEmpty ? null : note;

    final visible = _visibleOptions;
    final resolvedPreferred = _resolveVisibleKind(options, preferredKind);
    final resolvedCurrent = _resolveVisibleKind(options, _selectedKind);

    String? nextSelected;
    if (resolvedPreferred != null &&
        visible.any(
          (o) =>
              o['option_kind']?.toString() == resolvedPreferred &&
              o['available'] != false,
        )) {
      nextSelected = resolvedPreferred;
    } else if (resolvedCurrent != null &&
        visible.any(
          (o) =>
              o['option_kind']?.toString() == resolvedCurrent &&
              o['available'] != false,
        )) {
      nextSelected = resolvedCurrent;
    } else {
      final firstAvailable = visible
          .where((o) => o['available'] != false)
          .firstOrNull;
      nextSelected = firstAvailable?['option_kind']?.toString();
    }
    _selectedKind = nextSelected;
    _startQuoteTimer();
  }

  Map<String, dynamic>? get _selectedOption {
    if (_selectedKind == null) return null;
    return _options
        .where((o) => o['option_kind']?.toString() == _selectedKind)
        .firstOrNull;
  }

  num? get _aiCostVnd {
    final ai = _options
        .where((o) => o['option_kind']?.toString() == 'AI_RECOMMENDED')
        .firstOrNull;
    return asNum(ai?['total_vnd'] ?? ai?['energy_cost_vnd']);
  }

  bool get _quoteExpired =>
      _quoteExpiresAt != null && _remainingQuoteSeconds <= 0;

  Future<void> _requestQuote({
    String? customStart,
    String? selectKindAfter,
  }) async {
    if (_quick && _arrival.isBefore(_horizonStart())) {
      final parked = _departure.difference(_arrival);
      _arrival = _horizonStart().add(_slot);
      _departure = _arrival.add(parked);
    }
    final timeError = _validateTimes();
    if (timeError != null) {
      setState(() => _submitError = timeError);
      return;
    }
    final profile = _api.currentUser;
    final vehicleId = _vehicle?['vehicle_id'];
    final stationId = _station?['station_id'];
    if (profile == null || vehicleId is! num || stationId is! num) {
      setState(() => _submitError = currentL10n.bookingErrMissingContext);
      return;
    }
    setState(() {
      _loadingQuote = true;
      _submitError = null;
      _quoteFallbackAvailable = false;
      _conflictingRequestId = null;
      _suggestions = const [];
    });
    try {
      final quote = await _api.quoteBooking(
        userId: (profile['user_id'] as num).toInt(),
        vehicleId: vehicleId.toInt(),
        stationId: stationId.toInt(),
        arrivalTime: formatVietnamIso(_arrival),
        departureTime: formatVietnamIso(_departure),
        socNow: _socNow,
        socTarget: _socTarget,
        hourlyRounding: _hourlyRounding,
        customStart: customStart ?? _customStartIso,
        excludeRequestId: widget.rescheduleRequestId,
      );
      if (!mounted) return;
      setState(() {
        _applyQuotePayload(quote, preferredKind: selectKindAfter);
        _step = 2;
      });
      if (_scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    } catch (error) {
      if (!mounted) return;
      final isServiceDown =
          error is ApiException &&
          (error.statusCode == 503 || error.statusCode == 502);
      setState(() {
        _submitError = _errorMessage(error);
        _quoteFallbackAvailable = isServiceDown && !_isReschedule;
        _suggestions = error is ApiException ? error.suggestions : const [];
        _conflictingRequestId = error is ApiException
            ? asNum(error.details['conflicting_request_id'])?.toInt()
            : null;
      });
      _revealSubmitError();
    } finally {
      if (mounted) setState(() => _loadingQuote = false);
    }
  }

  Future<void> _quoteAlternative(Map<String, dynamic> alt) async {
    if (_loadingQuote || _submitting) return;
    final newArrival = DateTime.tryParse(
      alt['arrival_time']?.toString() ?? '',
    )?.toUtc();
    final newDeparture = DateTime.tryParse(
      alt['departure_time']?.toString() ?? '',
    )?.toUtc();
    if (newArrival == null ||
        newDeparture == null ||
        !newDeparture.isAfter(newArrival)) {
      return;
    }
    final profile = _api.currentUser;
    final vehicleId = _vehicle?['vehicle_id'];
    final stationId = _station?['station_id'];
    if (profile == null || vehicleId is! num || stationId is! num) {
      setState(() => _submitError = currentL10n.bookingErrMissingContext);
      return;
    }
    setState(() {
      _loadingQuote = true;
      _submitError = null;
      _quoteFallbackAvailable = false;
      _conflictingRequestId = null;
      _suggestions = const [];
    });
    try {
      final quote = await _api.quoteBooking(
        userId: (profile['user_id'] as num).toInt(),
        vehicleId: vehicleId.toInt(),
        stationId: stationId.toInt(),
        arrivalTime: formatVietnamIso(newArrival),
        departureTime: formatVietnamIso(newDeparture),
        socNow: _socNow,
        socTarget: _socTarget,
        hourlyRounding: _hourlyRounding,
        customStart: null,
        excludeRequestId: widget.rescheduleRequestId,
      );
      if (!mounted) return;
      setState(() {
        _arrival = newArrival;
        _departure = newDeparture;
        _customStartIso = null;
        _applyQuotePayload(quote, preferredKind: 'AI_RECOMMENDED');
        _step = 2;
      });
      if (_scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    } catch (error) {
      if (!mounted) return;
      final isServiceDown =
          error is ApiException &&
          (error.statusCode == 503 || error.statusCode == 502);
      setState(() {
        _submitError = _errorMessage(error);
        _quoteFallbackAvailable = isServiceDown && !_isReschedule;
        _suggestions = error is ApiException ? error.suggestions : const [];
        _conflictingRequestId = error is ApiException
            ? asNum(error.details['conflicting_request_id'])?.toInt()
            : null;
      });
      _revealSubmitError();
    } finally {
      if (mounted) setState(() => _loadingQuote = false);
    }
  }

  Future<void> _submit({bool legacy = false}) async {
    if (_quick && _arrival.isBefore(_horizonStart())) {
      final parked = _departure.difference(_arrival);
      _arrival = _horizonStart().add(_slot);
      _departure = _arrival.add(parked);
    }
    final timeError = _validateTimes();
    if (timeError != null) {
      setState(() => _submitError = timeError);
      return;
    }
    final profile = _api.currentUser;
    final vehicleId = _vehicle?['vehicle_id'];
    final stationId = _station?['station_id'];
    if (profile == null || vehicleId is! num || stationId is! num) {
      setState(() => _submitError = currentL10n.bookingErrMissingContext);
      return;
    }
    if (!legacy && (_quoteId == null || _selectedOption == null)) {
      await _requestQuote();
      return;
    }
    if (!legacy && _quoteExpired) {
      setState(() => _submitError = currentL10n.bookingErrQuoteExpired);
      return;
    }

    final userId = (profile['user_id'] as num).toInt();
    final arrivalTime = formatVietnamIso(_arrival);
    final departureTime = formatVietnamIso(_departure);
    final selectedKind = legacy ? null : _selectedKind;
    final customStart = selectedKind == 'CUSTOM'
        ? (_customStartIso ??
              _selectedOption?['charge_window_start']?.toString())
        : null;

    setState(() {
      _submitting = true;
      _submitError = null;
      _conflictingRequestId = null;
      _suggestions = const [];
    });
    try {
      if (_isReschedule && !legacy) {
        final result = await _api.rescheduleRequest(
          widget.rescheduleRequestId!,
          quoteId: _quoteId!,
          optionKind: selectedKind!,
          customStart: customStart,
        );
        if (!mounted) return;
        final requestId =
            (result['request_id'] as num?)?.toInt() ??
            widget.rescheduleRequestId!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(currentL10n.bookingRescheduledSuccess)),
        );
        context.go('/schedule?requestId=$requestId', extra: result);
        return;
      }

      final idempotencyKey = _keyFor(
        jsonEncode([
          userId,
          vehicleId,
          stationId,
          arrivalTime,
          departureTime,
          _socNow,
          _socTarget,
          if (!legacy) selectedKind,
          if (!legacy) _selectedOption?['charge_window_start'],
          if (!legacy) _selectedOption?['charge_window_end'],
        ]),
      );
      final result = await _api.submitBooking(
        userId: userId,
        vehicleId: vehicleId.toInt(),
        stationId: stationId.toInt(),
        arrivalTime: arrivalTime,
        departureTime: departureTime,
        socNow: _socNow,
        socTarget: _socTarget,
        hourlyRounding: _hourlyRounding,
        idempotencyKey: idempotencyKey,
        quoteId: legacy ? null : _quoteId,
        optionKind: selectedKind,
        customStart: customStart,
      );
      if (!mounted) return;
      final requestId = (result['request_id'] as num?)?.toInt();
      final jobId = (result['job_id'] as num?)?.toInt();
      if (requestId == null || jobId == null) {
        throw FormatException(currentL10n.bookingErrMissingIds);
      }
      setState(() {
        _pendingRequestId = requestId;
        _pendingJobId = jobId;
        _jobStatus = result['status']?.toString();
        _pollNotice = null;
      });
      _startPolling(jobId);
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.code == 'QUOTE_EXPIRED') {
        _quoteTimer?.cancel();
        setState(() {
          _remainingQuoteSeconds = 0;
          _submitError = currentL10n.bookingErrQuoteExpired2Min;
        });
      } else {
        setState(() {
          _submitError = _errorMessage(error);
          _suggestions = error is ApiException ? error.suggestions : const [];
          _conflictingRequestId = error is ApiException
              ? asNum(error.details['conflicting_request_id'])?.toInt()
              : null;
        });
      }
      _revealSubmitError();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _openCustomTimeSheet() async {
    final slots = <DateTime>[];
    var cursor = _arrival;
    while (cursor.isBefore(_departure)) {
      slots.add(cursor);
      cursor = cursor.add(_slot);
    }
    if (slots.isEmpty) return;

    String? pickedIso =
        _customStartIso ??
        _options
            .where((o) => o['option_kind'] == 'CUSTOM')
            .firstOrNull?['charge_window_start']
            ?.toString();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final l10n = context.l10n;
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const Gap(14),
                  Text(
                    l10n.bookingCustomStartTitle,
                    style: AppFonts.display(size: 20),
                  ),
                  const Gap(4),
                  MutedText(
                    l10n.bookingCustomStartHint(
                      formatVietnamTime(_arrival),
                      formatVietnamTime(_departure),
                    ),
                    size: 13,
                  ),
                  const Gap(14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final t in slots)
                            Builder(
                              builder: (context) {
                                final iso = formatVietnamIso(t);
                                final selected = pickedIso == iso;
                                return ChoiceChip(
                                  key: ValueKey(
                                    'custom-slot-${formatVietnamTime(t)}',
                                  ),
                                  label: Text(
                                    formatVietnamTime(t),
                                    style: AppFonts.body(
                                      size: 13,
                                      weight: FontWeight.w700,
                                      color: selected
                                          ? AppColors.skyInk
                                          : AppColors.ink,
                                    ),
                                  ),
                                  selected: selected,
                                  selectedColor: AppColors.sky200,
                                  checkmarkColor: AppColors.skyInk,
                                  backgroundColor: AppColors.bg,
                                  side: BorderSide(
                                    color: selected
                                        ? AppColors.skyInk
                                        : AppColors.border,
                                  ),
                                  onSelected: (_) {
                                    setSheetState(() => pickedIso = iso);
                                    setState(() => _customStartIso = iso);
                                    _customDebounce?.cancel();
                                    _customDebounce = Timer(
                                      const Duration(milliseconds: 400),
                                      () {
                                        if (mounted) {
                                          _requestQuote(
                                            customStart: iso,
                                            selectKindAfter: 'CUSTOM',
                                          );
                                        }
                                      },
                                    );
                                  },
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  const Gap(16),
                  AppButton(
                    label: l10n.commonDone,
                    radius: 999,
                    height: 48,
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      if (pickedIso != null &&
                          (_customDebounce?.isActive ?? false)) {
                        _customDebounce?.cancel();
                        _requestQuote(
                          customStart: pickedIso,
                          selectKindAfter: 'CUSTOM',
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _revealSubmitError() async {
    await WidgetsBinding.instance.endOfFrame;
    for (var i = 0; i < 4 && mounted && _scroll.hasClients; i++) {
      final target = _scroll.position.maxScrollExtent;
      if ((_scroll.offset - target).abs() < 1) break;
      await _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  void _applyTimeWindow(Map<String, dynamic> suggestion) {
    final arrival = DateTime.tryParse(
      suggestion['arrival_time']?.toString() ?? '',
    );
    final departure = DateTime.tryParse(
      suggestion['departure_time']?.toString() ?? '',
    );
    if (arrival == null || departure == null) return;
    setState(() {
      _arrival = arrival.toUtc();
      _departure = departure.toUtc();
      _submitError = null;
      _suggestions = const [];
      _clearQuote();
    });
    final stationId = (suggestion['station_id'] as num?)?.toInt();
    if (stationId != null && stationId != _station?['station_id']) {
      _applyStation(suggestion);
    }
  }

  void _applyStation(Map<String, dynamic> suggestion) {
    final stationId = (suggestion['station_id'] as num?)?.toInt();
    if (stationId == null) return;
    setState(() {
      if (!_stations.any((row) => row['station_id'] == stationId)) {
        _stations = [
          ..._stations,
          {
            'station_id': stationId,
            'cluster_id': suggestion['cluster_id'],
            'name': suggestion['name'],
            'address': suggestion['address'],
          },
        ];
      }
      _submitError = null;
      _suggestions = const [];
    });
    _selectStation(stationId);
  }

  void _startPolling(int jobId) {
    _poller?.cancel();
    _poller = JobPoller(
      api: _api,
      jobId: jobId,
      onCompleted: (requestId) {
        if (!mounted) return;
        context.go(
          '/schedule',
          extra: {
            'request_id': requestId ?? _pendingRequestId,
            'job_id': jobId,
          },
        );
      },
      onStopped: (reason, message) {
        if (!mounted) return;
        final l10n = currentL10n;
        _stopPolling(switch (reason) {
          JobStop.timedOut => l10n.bookingJobTimedOut(
            '${_pendingRequestId ?? ''}',
          ),
          JobStop.failed => l10n.bookingJobStillPending(
            message ?? l10n.bookingJobFailedFallback,
            '${_pendingRequestId ?? ''}',
          ),
          JobStop.rejected => message ?? l10n.bookingJobRejectedFallback,
        });
      },
      onProgress: (status, notice) {
        if (!mounted) return;
        setState(() {
          if (status != null) _jobStatus = status;
          _pollNotice = notice;
        });
      },
    )..start();
  }

  void _stopPolling(String message) {
    _poller?.cancel();
    setState(() {
      _pendingRequestId = null;
      _pendingJobId = null;
      _jobStatus = null;
      _pollNotice = null;
      _submitError = message;
    });
  }

  String _keyFor(String payload) {
    if (_idempotencyKey == null || _keyedPayload != payload) {
      _idempotencyKey = newIdempotencyKey('booking');
      _keyedPayload = payload;
    }
    return _idempotencyKey!;
  }

  DateTime _horizonStart() => floorToChargingSlot(DateTime.now());

  String? _validateTimes() {
    if (!_departure.isAfter(_arrival)) {
      return currentL10n.bookingErrDepartureBeforeArrival;
    }
    final start = _horizonStart();
    final end = start.add(_horizon);
    if (!_isReschedule &&
        (_arrival.isBefore(start) || _departure.isAfter(end))) {
      return currentL10n.bookingErrExceeds24h(_dateTimeLabel(end));
    }
    return null;
  }

  String _errorMessage(Object error) => describeError(error);

  String get _connector => _vehicle?['connector_type']?.toString() ?? '';
  String? get _vehicleTypeLabel => switch (_vehicle?['vehicle_type']) {
    'CAR' => currentL10n.vehicleTypeCar,
    'MOTORBIKE' => currentL10n.vehicleTypeMotorbike,
    _ => null,
  };
  double get _batteryKwh => (_vehicle?['battery_kwh'] as num?)?.toDouble() ?? 0;
  double get _maxKw => (_vehicle?['max_kw'] as num?)?.toDouble() ?? 0;

  String _dateTimeLabel(DateTime instant) =>
      '${formatChargingDate(vietnamWallTime(instant))} · ${formatVietnamTime(instant)}';

  double get _energy => (_socTarget - _socNow) / 100 * _batteryKwh / _eta;

  List<Map<String, dynamic>> get _compatible {
    final ports = _stationDetail?['ports'];
    if (ports is! List) return [];
    return ports
        .whereType<Map>()
        .map(Map<String, dynamic>.from)
        .where(
          (port) =>
              port['connector_type'] == _connector &&
              port['status'] == 'ACTIVE',
        )
        .toList();
  }

  Future<void> _pick(bool arrival) async {
    final l10n = context.l10n;
    final localTime = vietnamWallTime(arrival ? _arrival : _departure);
    final today = vietnamWallTime(DateTime.now());
    final tomorrow = today.add(const Duration(days: 1));
    final day = await showDialog<DateTime>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(
          arrival ? l10n.bookingPickArrivalDate : l10n.bookingPickDepartureDate,
        ),
        children: [
          for (final (label, date) in [
            (l10n.bookingToday, today),
            (l10n.bookingTomorrow, tomorrow),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, date),
              child: Text('$label · ${formatChargingDate(date)}'),
            ),
        ],
      ),
    );
    if (!mounted || day == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(localTime),
      helpText: arrival
          ? l10n.bookingPickArrivalTime
          : l10n.bookingPickDepartureTime,
      cancelText: l10n.commonCancel,
      confirmText: l10n.bookingPickAction,
      hourLabelText: l10n.bookingHourLabel,
      minuteLabelText: l10n.bookingMinuteLabel,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (!mounted || time == null) return;
    final instant = DateTime.utc(
      day.year,
      day.month,
      day.day,
      time.hour,
      time.minute,
    ).subtract(vietnamOffset);
    setState(() {
      if (arrival) {
        _arrival = instant;
      } else {
        _departure = instant;
      }
      _submitError = null;
      _clearQuote();
    });
  }

  static const _leaveHours = [1, 2, 4, 8];
  static const _targets = [50, 80, 90, 100];

  Widget _stepIndicator() {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: _StepPill(
            stepNumber: '1',
            label: l10n.bookingStepInfo,
            active: _step == 1,
            done: _step == 2,
            onTap: _step == 2 && !_isReschedule
                ? () => setState(() => _step = 1)
                : null,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Text('·', style: TextStyle(color: AppColors.muted)),
        ),
        Expanded(
          child: _StepPill(
            stepNumber: '2',
            label: l10n.bookingStepOptions,
            active: _step == 2,
            done: false,
            onTap: _step == 1 && _options.isNotEmpty
                ? () => setState(() => _step = 2)
                : null,
          ),
        ),
      ],
    );
  }

  Widget _quickSection({required String? timeError, required bool socOk}) {
    final l10n = context.l10n;
    final parked = _departure.difference(_arrival);
    return _Section(
      label: l10n.bookingQuickStep2Title,
      children: [
        MutedText(
          l10n.bookingQuickPlugInHint(_dateTimeLabel(_arrival)),
          size: 12,
        ),
        BoldText(l10n.bookingLeaveAtLabel, size: 13),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final hours in _leaveHours)
              ChoiceChip(
                key: ValueKey('quick-leave-$hours'),
                label: Text(
                  l10n.bookingQuickHourChip(
                    formatVietnamTime(
                      _horizonStart().add(_slot).add(Duration(hours: hours)),
                    ),
                    '$hours',
                  ),
                ),
                selected: parked == Duration(hours: hours),
                onSelected: (_) => _leaveAfter(hours),
              ),
            ActionChip(
              key: const ValueKey('quick-leave-other'),
              avatar: const Icon(AppIcons.clock, size: 16),
              label: Text(l10n.bookingOtherTime),
              onPressed: () => _pick(false),
            ),
          ],
        ),
        MutedText(
          l10n.bookingDepartureSummary(_dateTimeLabel(_departure)),
          size: 12,
        ),
        if (timeError != null)
          MutedText(timeError, color: AppColors.red, size: 12),
        BoldText(l10n.bookingChargeToLabel, size: 13),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final target in _targets)
              ChoiceChip(
                key: ValueKey('quick-target-$target'),
                label: Text('$target%'),
                selected: _socTarget.round() == target,
                onSelected: (_) => _setTarget(target.toDouble()),
              ),
          ],
        ),
        _SocSlider(
          label: l10n.bookingPlugInSocLabel,
          value: _socNow,
          onChanged: (v) => setState(() {
            _socNow = v;
            _clearQuote();
          }),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.sky100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            socOk
                ? l10n.bookingQuickEnergyEstimate(
                    vnDec(_energy, 1),
                    '${_socNow.round()}',
                    '${_socTarget.round()}',
                    vnDec(_batteryKwh, 1),
                  )
                : l10n.bookingErrTargetGreaterThanPlugIn,
            style: AppFonts.body(
              size: 13,
              color: socOk ? AppColors.skyInk : AppColors.red,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptimizing() {
    final l10n = context.l10n;
    final status = switch (_jobStatus) {
      'RUNNING' => l10n.bookingJobRunningHint,
      'FAILED' => l10n.bookingJobRetryingHint,
      _ => l10n.bookingJobQueuedHint,
    };
    return UserScaffold(
      showSimulationTag: false,
      gap: 14,
      actionBar: GlassActionBar(
        children: [
          Expanded(
            child: AppButton(
              label: l10n.bookingOptimizingButton,
              icon: AppIcons.ai,
              radius: 999,
              height: 54,
              kind: AppButtonKind.outline,
            ),
          ),
        ],
      ),
      children: [
        MobileHeader(title: l10n.bookingTitle),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const IconBox(AppIcons.ai, size: 48),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BoldText(l10n.bookingOptimizingTitle),
                        MutedText(
                          l10n.bookingOptimizingSub(
                            '${_pendingRequestId ?? ''}',
                            '${_pendingJobId ?? ''}',
                          ),
                          size: 12,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Gap(14),
              const LinearProgressIndicator(minHeight: 3),
              const Gap(12),
              Text(status, style: AppFonts.body(size: 13)),
              if (_pollNotice != null) ...[
                const Gap(8),
                MutedText(_pollNotice!, size: 12, color: AppColors.red),
              ],
              const Gap(8),
              MutedText(l10n.bookingOptimizingFoot, size: 12),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildStepTwoChildren() {
    final l10n = context.l10n;
    final selected = _selectedOption;
    final policy = selected?['idle_policy'] is Map
        ? Map<String, dynamic>.from(selected!['idle_policy'] as Map)
        : const <String, dynamic>{};
    final graceMinutes = (asNum(policy['grace_minutes']) ?? 15).round();
    final ratePct = ((asNum(policy['rate']) ?? 0.30) * 100).round();
    final feePerBlock = asNum(policy['fee_per_block_vnd']);

    final arrivalHour = _vietnamHour(_arrival);
    final departureHour =
        arrivalHour + _departure.difference(_arrival).inMinutes / 60.0;
    final hasCustomCard = _options.any((o) => o['option_kind'] == 'CUSTOM');

    return [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.bookingChooseOptionsTitle,
                  style: AppFonts.display(size: 22),
                ),
                const Gap(2),
                MutedText(
                  '${_station?['name'] ?? l10n.homeStationFallback} · '
                  '${formatVietnamWeekdayDate(_arrival)} · '
                  '${l10n.bookingParkedSpan(formatVietnamTime(_arrival), formatVietnamTime(_departure))}',
                  size: 12,
                ),
              ],
            ),
          ),
        ],
      ),
      Container(
        key: const ValueKey('quote-countdown-bar'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _quoteExpired ? AppColors.redBg : AppColors.bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _quoteExpired ? AppColors.red : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              _quoteExpired ? Icons.timer_off_outlined : Icons.timer_outlined,
              size: 18,
              color: _quoteExpired ? AppColors.red : AppColors.muted,
            ),
            const Gap(8),
            Expanded(
              child: Text(
                _quoteExpired
                    ? l10n.bookingQuoteExpiredBar
                    : l10n.bookingQuoteValidBar(
                        formatCountdownMmSs(_remainingQuoteSeconds),
                      ),
                style: AppFonts.body(
                  size: 13,
                  weight: FontWeight.w600,
                  color: _quoteExpired ? AppColors.red : AppColors.ink,
                ),
              ),
            ),
            TextButton.icon(
              key: const ValueKey('refresh-quote-button'),
              onPressed: _loadingQuote ? null : () => _requestQuote(),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text(l10n.bookingRefreshQuote),
            ),
          ],
        ),
      ),
      if (_loadingQuote) const LinearProgressIndicator(minHeight: 3),
      for (final option in _visibleOptions)
        ScheduleOptionCard(
          key: ValueKey('option-${option['option_kind']}'),
          option: option,
          arrivalTime: _arrival,
          departureTime: _departure,
          arrivalHour: arrivalHour,
          departureHour: departureHour,
          selected: option['option_kind']?.toString() == _selectedKind,
          aiCostVnd: _aiCostVnd,
          onSelect: option['available'] == false
              ? null
              : () => setState(() {
                  _selectedKind = option['option_kind']?.toString();
                  _submitError = null;
                }),
          onEditCustom: option['option_kind']?.toString() == 'CUSTOM'
              ? _openCustomTimeSheet
              : null,
        ),
      if (_samePriceNote != null)
        Container(
          key: const ValueKey('same-price-note'),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.sky100,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.sky200),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: AppColors.skyInk,
              ),
              const Gap(8),
              Expanded(
                child: Text(
                  _samePriceNote!,
                  style: AppFonts.body(
                    size: 12.5,
                    color: AppColors.skyInk,
                    weight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      if (!_isReschedule && _alternatives.isNotEmpty)
        _CheaperAlternativesCard(
          key: const ValueKey('cheaper-alternatives-card'),
          alternatives: _alternatives,
          loading: _loadingQuote || _submitting,
          onSelect: _quoteAlternative,
        ),
      if (!hasCustomCard)
        AppCard(
          key: const ValueKey('custom-time-trigger'),
          onTap: _openCustomTimeSheet,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const IconBox(AppIcons.clock, size: 42),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BoldText(l10n.optionKindCustom, size: 15),
                    const Gap(2),
                    MutedText(l10n.bookingCustomStartCardSub, size: 12),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      Container(
        key: const ValueKey('booking-policy-box'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.sky100,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.verified_user_outlined,
              size: 20,
              color: AppColors.skyInk,
            ),
            const Gap(10),
            Expanded(
              child: Text(
                feePerBlock != null
                    ? l10n.bookingPolicyWithFee(
                        '$graceMinutes',
                        '$ratePct',
                        formatVnd(feePerBlock),
                      )
                    : l10n.bookingPolicyNoFee('$graceMinutes', '$ratePct'),
                style: AppFonts.body(
                  size: 13,
                  color: AppColors.skyInk,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
      if (_submitError != null)
        ErrorBanner(
          _submitError!,
          actions: [
            if (_conflictingRequestId case final id?)
              TextButton(
                key: const Key('open-conflicting-request'),
                onPressed: () => context.go('/schedule?requestId=$id'),
                child: Text(
                  l10n.bookingViewConflictRequest(requestRef(id).toLowerCase()),
                ),
              ),
          ],
        ),
    ];
  }

  static double _vietnamHour(DateTime instant) {
    final wall = vietnamWallTime(instant);
    return wall.hour + wall.minute / 60.0;
  }

  Widget _buildActionBar({required bool userIsSignedIn, required bool allOk}) {
    final l10n = context.l10n;
    if (_step == 2) {
      final selected = _selectedOption;
      final selectedTotal = asNum(
        selected?['total_vnd'] ?? selected?['energy_cost_vnd'],
      );
      final canSubmit =
          !_submitting &&
          !_loadingQuote &&
          !_quoteExpired &&
          selected != null &&
          selected['available'] != false;
      final verb = _isReschedule
          ? l10n.bookingConfirmRescheduleVerb
          : l10n.bookingConfirmBookVerb;
      final label = _submitting
          ? l10n.loginSubmitting
          : selectedTotal != null
          ? '$verb · ${formatVnd(selectedTotal)}'
          : verb;
      return GlassActionBar(
        children: [
          Expanded(
            child: AppButton(
              key: const ValueKey('book-selected-option-btn'),
              label: label,
              icon: AppIcons.ai,
              radius: 999,
              height: 54,
              fontSize: 15,
              kind: canSubmit ? AppButtonKind.primary : AppButtonKind.outline,
              onPressed: canSubmit ? () => _submit() : null,
            ),
          ),
        ],
      );
    }

    final buttonLabel = _loadingQuote
        ? l10n.bookingFindingOptions
        : userIsSignedIn
        ? l10n.bookingViewOptionsBtn
        : l10n.bookingSignInToBook;
    return GlassActionBar(
      children: [
        Expanded(
          child: AppButton(
            key: const ValueKey('view-options-btn'),
            label: buttonLabel,
            icon: AppIcons.ai,
            radius: 999,
            height: 54,
            kind: allOk ? AppButtonKind.primary : AppButtonKind.outline,
            onPressed: _loadingQuote || _submitting
                ? null
                : !userIsSignedIn
                ? () => context.go(
                    Uri(
                      path: '/login',
                      queryParameters: {
                        'next': GoRouterState.of(context).uri.toString(),
                      },
                    ).toString(),
                  )
                : allOk
                ? () => _requestQuote()
                : null,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_pendingJobId != null) return _buildOptimizing();
    final l10n = context.l10n;
    final userIsSignedIn = _api.currentUser != null;
    final connectorOk = _compatible.isNotEmpty;
    final socOk = _vehicle != null && _socNow < _socTarget && _socTarget <= 100;
    final timeError = _validateTimes();
    final timeOk = timeError == null;
    final allOk = connectorOk && socOk && timeOk && _station != null;
    final codes = _compatible.map((port) => port['port_code']).join(', ');
    final vehicleName = [
      _vehicle?['brand'],
      _vehicle?['model_name'],
    ].where((part) => part != null && part.toString().isNotEmpty).join(' ');
    final stationPower = (_station?['station_power_kw'] as num?)?.toDouble();
    final stationHours = _stationDetail?['is_24h'] == true
        ? l10n.bookingOpen247Lower
        : '${_stationDetail?['open_time'] ?? '—'}–${_stationDetail?['close_time'] ?? '—'}';

    return UserScaffold(
      scrollController: _scroll,
      showSimulationTag: false,
      gap: 14,
      actionBar: _buildActionBar(userIsSignedIn: userIsSignedIn, allOk: allOk),
      children: [
        MobileHeader(
          title: _isReschedule
              ? l10n.bookingRescheduleTitle
              : l10n.bookingTitle,
          onBack: () {
            if (_step == 2 && !_isReschedule) {
              setState(() => _step = 1);
            } else if (_isReschedule) {
              context.go('/schedule?requestId=${widget.rescheduleRequestId}');
            } else {
              context.go(
                widget.stationId == null
                    ? '/home'
                    : '/station/${widget.stationId}',
              );
            }
          },
        ),
        _stepIndicator(),
        if (_loadingData || _loadingStation || _submitting)
          const LinearProgressIndicator(minHeight: 3),
        if (_loadError != null) ErrorBanner(_loadError!),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: _step == 2
              ? Column(
                  key: const ValueKey('booking-step-2'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (
                      var i = 0;
                      i < _buildStepTwoChildren().length;
                      i++
                    ) ...[if (i > 0) const Gap(14), _buildStepTwoChildren()[i]],
                  ],
                )
              : Column(
                  key: const ValueKey('booking-step-1'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(
                          value: true,
                          label: Text(l10n.bookingModeQuick),
                        ),
                        ButtonSegment(
                          value: false,
                          label: Text(l10n.bookingModeDetailed),
                        ),
                      ],
                      selected: {_quick},
                      showSelectedIcon: false,
                      onSelectionChanged: (selection) => setState(() {
                        _quick = selection.first;
                        if (_quick &&
                            _arrival.isBefore(_horizonStart().add(_slot))) {
                          final parked = _departure.difference(_arrival);
                          _arrival = _horizonStart().add(_slot);
                          _departure = _arrival.add(parked);
                        }
                        _clearQuote();
                      }),
                    ),
                    const Gap(14),
                    AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const IconBox(AppIcons.station, size: 48),
                              const Gap(12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    BoldText(
                                      _station?['name']?.toString() ??
                                          l10n.bookingNoStationSelected,
                                    ),
                                    MutedText(
                                      _station == null
                                          ? l10n.bookingLoadingStations
                                          : l10n.bookingStationMeta(
                                              '${_station?['cluster_id'] ?? ''}',
                                              stationHours,
                                              stationPower == null
                                                  ? '—'
                                                  : vnDec(stationPower, 1),
                                            ),
                                      size: 12,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (_stations.isNotEmpty &&
                              (_stations.length > 1 || _station == null)) ...[
                            const Gap(10),
                            DropdownButtonFormField<int>(
                              key: const Key('booking-station-picker'),
                              initialValue: (_station?['station_id'] as num?)
                                  ?.toInt(),
                              isExpanded: true,
                              isDense: true,
                              decoration: InputDecoration(
                                labelText: l10n.bookingChangeStation,
                              ),
                              items: [
                                for (final station in _stations)
                                  DropdownMenuItem(
                                    value: (station['station_id'] as num)
                                        .toInt(),
                                    child: Text(
                                      '${station['name'] ?? l10n.bookingStationShortFallback} · #${station['station_id']}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (id) {
                                if (id != null) _selectStation(id);
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Gap(14),
                    _Section(
                      label: l10n.bookingStep1Vehicle,
                      children: [
                        if (_vehicles.isEmpty) ...[
                          MutedText(l10n.bookingNoVehiclesPrompt, size: 13),
                          const Gap(8),
                          AppButton(
                            label: l10n.garageAddSubmit,
                            kind: AppButtonKind.soft,
                            height: 44,
                            onPressed: () => context.go('/garage'),
                          ),
                        ] else
                          DropdownButtonFormField<int>(
                            initialValue: (_vehicle?['vehicle_id'] as num?)
                                ?.toInt(),
                            isExpanded: true,
                            style: AppFonts.body(
                              size: 14,
                              weight: FontWeight.w600,
                            ),
                            items: [
                              for (final vehicle in _vehicles)
                                DropdownMenuItem(
                                  value: (vehicle['vehicle_id'] as num).toInt(),
                                  child: Text(
                                    '${vehicle['nickname'] ?? vehicle['model_name']} · ${vehicle['plate_number']}${vehicle['is_default'] == true ? l10n.bookingDefaultSuffix : ''}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (id) => setState(() {
                              _vehicle = _vehicles.firstWhere(
                                (vehicle) =>
                                    (vehicle['vehicle_id'] as num).toInt() ==
                                    id,
                              );
                              _socTarget =
                                  (_vehicle!['default_soc_target'] as num?)
                                      ?.toDouble() ??
                                  80;
                              if (_socNow >= _socTarget) {
                                _socNow = _socTarget - 10;
                              }
                              _clearQuote();
                            }),
                          ),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (_vehicle != null) ...[
                              if (_vehicleTypeLabel case final type?)
                                Pill.sky(type),
                              Pill.neutral(vehicleName),
                              Pill.neutral(_connector),
                              Pill.neutral(
                                l10n.bookingBatteryKwhPill(
                                  vnDec(_batteryKwh, 1),
                                ),
                              ),
                              Pill.neutral(
                                l10n.bookingMaxKwPill(vnDec(_maxKw, 1)),
                              ),
                            ],
                          ],
                        ),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            MutedText(l10n.bookingVehicleFromServer, size: 12),
                            LinkText(
                              l10n.profileManageVehicles,
                              size: 12,
                              onTap: () => context.go('/garage'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Gap(14),
                    if (_quick)
                      _quickSection(timeError: timeError, socOk: socOk),
                    if (!_quick) ...[
                      _Section(
                        label: l10n.bookingStep2Time,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _TimeTile(
                                  key: const Key('time-arrival'),
                                  label: l10n.bookingArrivalLabel,
                                  instant: _arrival,
                                  onTap: () => _pick(true),
                                ),
                              ),
                              const Gap(8),
                              Expanded(
                                child: _TimeTile(
                                  key: const Key('time-departure'),
                                  label: l10n.bookingDepartureLabel,
                                  instant: _departure,
                                  onTap: () => _pick(false),
                                  error: !timeOk,
                                ),
                              ),
                            ],
                          ),
                          if (timeError != null)
                            MutedText(
                              timeError,
                              color: AppColors.red,
                              size: 12,
                            ),
                          SwitchListTile(
                            key: const Key('hourly-rounding'),
                            contentPadding: EdgeInsets.zero,
                            value: _hourlyRounding,
                            onChanged: (value) => setState(() {
                              _hourlyRounding = value;
                              _clearQuote();
                            }),
                            title: BoldText(
                              l10n.bookingHourlyRoundingTitle,
                              size: 14,
                            ),
                            subtitle: MutedText(
                              l10n.bookingHourlyRoundingSub,
                              size: 12,
                            ),
                          ),
                        ],
                      ),
                      const Gap(14),
                      _Section(
                        label: l10n.bookingStep3Soc,
                        children: [
                          _SocSlider(
                            label: l10n.bookingCurrentSocLabel,
                            value: _socNow,
                            onChanged: (v) => setState(() {
                              _socNow = v;
                              _clearQuote();
                            }),
                          ),
                          _SocSlider(
                            label: l10n.bookingTargetSocLabel,
                            value: _socTarget,
                            onChanged: (v) => setState(() {
                              _socTarget = v;
                              _clearQuote();
                            }),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.bg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MutedText(
                                  l10n.bookingEnergyNeededLabel,
                                  size: 12,
                                ),
                                Text(
                                  socOk
                                      ? l10n.bookingEnergyFormula(
                                          '${_socTarget.round()}',
                                          '${_socNow.round()}',
                                          vnDec(_batteryKwh, 1),
                                          vnDec(_eta, 2),
                                          vnDec(_energy, 2),
                                        )
                                      : l10n.bookingErrSocOrder,
                                  style: AppFonts.numbers(
                                    size: 16,
                                    color: socOk
                                        ? AppColors.ink
                                        : AppColors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                    const Gap(14),
                    _Section(
                      label: l10n.bookingPrecheckLabel,
                      children: [
                        _Check(
                          ok: connectorOk,
                          title: l10n.bookingPrecheckConnectorTitle,
                          body: connectorOk
                              ? l10n.bookingPrecheckConnectorOk(
                                  _connector,
                                  '${_compatible.length}',
                                  codes,
                                )
                              : l10n.bookingPrecheckConnectorFail(_connector),
                        ),
                        _Check(
                          ok: socOk && timeOk,
                          title: l10n.bookingPrecheckSocTimeTitle,
                          body: socOk && timeOk
                              ? l10n.bookingPrecheckSocTimeOk(
                                  '${_socNow.round()}',
                                  '${_socTarget.round()}',
                                )
                              : l10n.bookingPrecheckSocTimeFail,
                        ),
                      ],
                    ),
                    if (_submitError != null) ...[
                      const Gap(14),
                      ErrorBanner(
                        _submitError!,
                        actions: [
                          if (_conflictingRequestId case final id?)
                            TextButton(
                              key: const Key('open-conflicting-request'),
                              onPressed: () =>
                                  context.go('/schedule?requestId=$id'),
                              child: Text(
                                l10n.bookingViewConflictRequest(
                                  requestRef(id).toLowerCase(),
                                ),
                              ),
                            ),
                          if (_quoteFallbackAvailable)
                            TextButton(
                              key: const Key('legacy-fallback-submit'),
                              onPressed: _submitting
                                  ? null
                                  : () => _submit(legacy: true),
                              child: Text(l10n.bookingFallbackAutoBook),
                            ),
                        ],
                      ),
                    ],
                    if (_suggestions.isNotEmpty) ...[
                      const Gap(14),
                      _Suggestions(
                        suggestions: _suggestions,
                        onTimeWindow: _applyTimeWindow,
                        onStation: _applyStation,
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class ScheduleOptionCard extends StatelessWidget {
  const ScheduleOptionCard({
    super.key,
    required this.option,
    required this.arrivalTime,
    required this.departureTime,
    required this.arrivalHour,
    required this.departureHour,
    required this.selected,
    this.aiCostVnd,
    this.onSelect,
    this.onEditCustom,
  });

  final Map<String, dynamic> option;
  final DateTime arrivalTime;
  final DateTime departureTime;
  final double arrivalHour;
  final double departureHour;
  final bool selected;
  final num? aiCostVnd;
  final VoidCallback? onSelect;
  final VoidCallback? onEditCustom;

  static TariffBand? _band(String? tier) => switch (tier?.toUpperCase()) {
    'OFF_PEAK' => TariffBand.offPeak,
    'NORMAL' => TariffBand.normal,
    'PEAK' => TariffBand.peak,
    _ => null,
  };

  List<TariffWindow> _tariffBands() {
    final raw = option['slots'];
    if (raw is! List) return const [];
    final bands = <TariffWindow>[];
    for (final item in raw.whereType<Map>()) {
      final band = _band(item['tariff_tier']?.toString());
      final dt = DateTime.tryParse(item['slot_start']?.toString() ?? '');
      if (band == null || dt == null) continue;
      final start = arrivalHour + dt.difference(arrivalTime).inMinutes / 60.0;
      final price = (asNum(item['unit_price_vnd']) ?? 0).round();
      final last = bands.lastOrNull;
      if (last != null &&
          last.band == band &&
          (last.end - start).abs() < 0.01) {
        bands[bands.length - 1] = TariffWindow(
          last.start,
          start + 0.25,
          band,
          last.price,
        );
      } else {
        bands.add(TariffWindow(start, start + 0.25, band, price));
      }
    }
    return bands;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final kind = option['option_kind']?.toString() ?? 'AI_RECOMMENDED';
    final isAi = kind == 'AI_RECOMMENDED';
    final alsoMatches = option['also_matches'] is List
        ? (option['also_matches'] as List)
        : const <Object?>[];
    final badgeText = optionCardBadgeWithMatches(kind, alsoMatches);
    final available = option['available'] != false;
    final startDt = DateTime.tryParse(
      option['charge_window_start']?.toString() ?? '',
    );
    final endDt = DateTime.tryParse(
      option['charge_window_end']?.toString() ?? '',
    );
    final durationMin = startDt != null && endDt != null
        ? endDt.difference(startDt).inMinutes
        : 0;
    final portCode = option['port_code']?.toString();
    final energyKwh = asNum(option['energy_kwh']);
    final expectedSoc = asNum(option['expected_soc']);
    final shortfallKwh = asNum(option['shortfall_kwh']) ?? 0;
    final totalVnd = asNum(option['total_vnd'] ?? option['energy_cost_vnd']);
    final reason = option['unavailable_reason']?.toString();

    final chargeStartHour = startDt == null
        ? null
        : arrivalHour + startDt.difference(arrivalTime).inMinutes / 60.0;
    final chargeEndHour = endDt == null
        ? null
        : arrivalHour + endDt.difference(arrivalTime).inMinutes / 60.0;

    final delta = !isAi && totalVnd != null && aiCostVnd != null
        ? (totalVnd - aiCostVnd!).round()
        : null;

    final borderColor = !available
        ? AppColors.border
        : selected
        ? AppColors.blue
        : AppColors.border;
    final bgColor = !available
        ? AppColors.bg
        : selected
        ? AppColors.sky100.withValues(alpha: 0.45)
        : Colors.white;

    return Opacity(
      opacity: available ? 1.0 : 0.62,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: borderColor,
            width: selected && available ? 2.0 : 1.0,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: available ? onSelect : null,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (isAi)
                              Pill.sky(badgeText, icon: AppIcons.ai)
                            else
                              Pill.neutral(badgeText),
                            if (!available)
                              Pill.danger(l10n.bookingOptionUnavailable),
                            if (available && shortfallKwh > 0.001)
                              Pill.danger(
                                l10n.bookingOptionShortfall(
                                  vnNum(shortfallKwh),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (available)
                        Icon(
                          selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: selected ? AppColors.blue : AppColors.muted,
                          size: 22,
                        ),
                    ],
                  ),
                  const Gap(10),
                  Text(
                    startDt != null && endDt != null
                        ? l10n.bookingOptionChargeArrow(
                            formatVietnamTime(startDt),
                            formatVietnamTime(endDt),
                          )
                        : optionKindLabel(kind),
                    style: AppFonts.display(
                      size: 22,
                      color: available ? AppColors.ink : AppColors.muted,
                    ),
                  ),
                  const Gap(2),
                  MutedText(
                    [
                      if (startDt != null) formatVietnamWeekdayDate(startDt),
                      if (durationMin > 0) formatDurationVi(durationMin),
                      if (portCode != null && portCode.isNotEmpty)
                        l10n.homePortLabel(portCode),
                    ].join(' · '),
                    size: 12,
                  ),
                  if (startDt != null && endDt != null) ...[
                    const Gap(10),
                    MiniTimelineBar(
                      arrivalHour: arrivalHour,
                      departureHour: departureHour,
                      chargeStartHour: chargeStartHour,
                      chargeEndHour: chargeEndHour,
                      tariffBands: _tariffBands(),
                      available: available,
                    ),
                  ],
                  if (available) ...[
                    const Gap(10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            [
                              if (energyKwh != null) '${vnNum(energyKwh)} kWh',
                              if (expectedSoc != null)
                                l10n.bookingOptionExpectedSoc(
                                  '${expectedSoc.round()}',
                                ),
                            ].join(' · '),
                            style: AppFonts.body(
                              size: 13,
                              weight: FontWeight.w600,
                              color: AppColors.body,
                            ),
                          ),
                        ),
                        if (totalVnd != null)
                          Text(
                            formatVnd(totalVnd),
                            style: AppFonts.numbers(
                              size: 18,
                              color: AppColors.ink,
                            ),
                          ),
                      ],
                    ),
                    if (delta != null && delta > 0) ...[
                      const Gap(4),
                      MutedText(
                        l10n.bookingOptionDeltaVsAi(formatVnd(delta)),
                        size: 12,
                        color: AppColors.warning,
                        weight: FontWeight.w600,
                      ),
                    ],
                  ],
                  if (!available && reason != null && reason.isNotEmpty) ...[
                    const Gap(8),
                    Text(
                      reason,
                      style: AppFonts.body(
                        size: 12,
                        color: AppColors.red,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (onEditCustom != null) ...[
                    const Gap(8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: onEditCustom,
                        icon: const Icon(AppIcons.clock, size: 16),
                        label: Text(l10n.bookingEditCustomStart),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheaperAlternativesCard extends StatelessWidget {
  const _CheaperAlternativesCard({
    super.key,
    required this.alternatives,
    required this.loading,
    required this.onSelect,
  });

  final List<Map<String, dynamic>> alternatives;
  final bool loading;
  final ValueChanged<Map<String, dynamic>> onSelect;

  String _tariffLine(BuildContext context, Map<String, dynamic> alt) {
    final l10n = context.l10n;
    final tier = alt['tariff_tier']?.toString().trim() ?? '';
    final unitPrice = asNum(alt['unit_price_vnd']);
    if (tier.isNotEmpty && unitPrice != null) {
      return l10n.bookingAltTariffPrice(
        tariffBandLabel(tier, l10n),
        formatVndPerKwh(unitPrice),
      );
    }
    return alt['tariff_summary']?.toString().trim() ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconBox(AppIcons.clock, size: 38),
              const Gap(10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BoldText(l10n.bookingAltTitle, size: 15),
                    const Gap(2),
                    MutedText(l10n.bookingAltSubtitle, size: 12),
                  ],
                ),
              ),
            ],
          ),
          const Gap(12),
          for (var i = 0; i < alternatives.length; i++) ...[
            if (i > 0) const Gap(10),
            _buildItem(context, alternatives[i], i),
          ],
          const Gap(10),
          MutedText(l10n.bookingAltHint, size: 11.5),
        ],
      ),
    );
  }

  Widget _buildItem(BuildContext context, Map<String, dynamic> alt, int index) {
    final l10n = context.l10n;
    final arrival = DateTime.tryParse(alt['arrival_time']?.toString() ?? '');
    final departure = DateTime.tryParse(
      alt['departure_time']?.toString() ?? '',
    );
    final totalVnd = asNum(alt['total_vnd'] ?? alt['energy_cost_vnd']);
    final savingVnd = asNum(alt['saving_vnd']);
    final savingRatio = asNum(alt['saving_ratio']);
    final savingPct = savingRatio != null && savingRatio > 0
        ? (savingRatio * 100).round()
        : null;
    final tariffText = _tariffLine(context, alt);
    final windowTitle = arrival != null && departure != null
        ? l10n.bookingAltWindow(
            formatVietnamTime(arrival),
            formatVietnamTime(departure),
          )
        : '';
    final metaParts = [
      if (arrival != null) formatVietnamWeekdayDate(arrival),
      if (tariffText.isNotEmpty) tariffText,
    ];

    return Material(
      color: AppColors.bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('cheaper-alt-$index'),
        onTap: loading ? null : () => onSelect(alt),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: BoldText(windowTitle, size: 14.5)),
                  if (totalVnd != null)
                    Text(
                      formatVnd(totalVnd),
                      style: AppFonts.numbers(size: 15, color: AppColors.ink),
                    ),
                ],
              ),
              if (metaParts.isNotEmpty) ...[
                const Gap(3),
                MutedText(metaParts.join(' · '), size: 12),
              ],
              const Gap(8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (savingVnd != null && savingVnd > 0)
                    Pill.success(
                      savingPct != null && savingPct > 0
                          ? l10n.bookingAltSavingWithPct(
                              formatVnd(savingVnd),
                              '$savingPct',
                            )
                          : l10n.bookingAltSaving(formatVnd(savingVnd)),
                    ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.bookingAltQuoteAction,
                        style: AppFonts.body(
                          size: 12.5,
                          weight: FontWeight.w700,
                          color: AppColors.blue,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.blue,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.stepNumber,
    required this.label,
    required this.active,
    required this.done,
    this.onTap,
  });

  final String stepNumber;
  final String label;
  final bool active;
  final bool done;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bg = active
        ? AppColors.sky200
        : done
        ? AppColors.successBg
        : AppColors.bg;
    final fg = active
        ? AppColors.skyInk
        : done
        ? AppColors.success
        : AppColors.muted;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (done)
                Icon(Icons.check_circle_rounded, size: 15, color: fg)
              else
                Text(
                  stepNumber,
                  style: AppFonts.body(
                    size: 12,
                    weight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              const Gap(6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.body(
                    size: 12,
                    weight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({
    required this.suggestions,
    required this.onTimeWindow,
    required this.onStation,
  });
  final List<Map<String, dynamic>> suggestions;
  final ValueChanged<Map<String, dynamic>> onTimeWindow;
  final ValueChanged<Map<String, dynamic>> onStation;

  String _window(Map<String, dynamic> suggestion) {
    final arrival = DateTime.tryParse(
      suggestion['arrival_time']?.toString() ?? '',
    );
    final departure = DateTime.tryParse(
      suggestion['departure_time']?.toString() ?? '',
    );
    if (arrival == null || departure == null) return '';
    return '${formatChargingDate(vietnamWallTime(arrival))} '
        '${formatVietnamTime(arrival)}–${formatVietnamTime(departure)}';
  }

  String _station(BuildContext context, Map<String, dynamic> suggestion) {
    final l10n = context.l10n;
    final distance = (suggestion['distance_km'] as num?)?.toDouble();
    final ports = (suggestion['compatible_ports'] as num?)?.toInt();
    return [
      suggestion['name']?.toString() ??
          l10n.bookingStationNumber('${suggestion['station_id'] ?? ''}'),
      if (distance != null) '${vnDec(distance, 1)} km',
      if (ports != null)
        l10n.bookingSuggestionPorts(
          '$ports',
          '${suggestion['connector_type'] ?? ''}',
        ),
    ].join(' · ').trim();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final windows = suggestions.where((s) => s['type'] == 'TIME_WINDOW');
    final stations = suggestions.where((s) => s['type'] == 'STATION');
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BoldText(l10n.bookingServerSuggestions, size: 14),
          for (final window in windows) ...[
            const Gap(10),
            AppButton(
              label: l10n.bookingUseWindow(_window(window)),
              icon: AppIcons.clock,
              kind: AppButtonKind.outline,
              height: 44,
              radius: 999,
              fontSize: 13,
              onPressed: () => onTimeWindow(window),
            ),
          ],
          if (stations.isNotEmpty) ...[
            const Gap(10),
            MutedText(l10n.bookingOtherStationsHint, size: 12),
            const Gap(6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final station in stations)
                  ActionChip(
                    avatar: const Icon(AppIcons.station, size: 16),
                    label: Text(_station(context, station)),
                    onPressed: () => onStation(station),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.children});
  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BoldText(label, size: 14),
        for (final c in children) ...[const Gap(12), c],
      ],
    ),
  );
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    super.key,
    required this.label,
    required this.instant,
    required this.onTap,
    this.error = false,
  });
  final String label;
  final DateTime instant;
  final VoidCallback onTap;
  final bool error;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      MutedText(label, size: 12, weight: FontWeight.w600, maxLines: 1),
      const Gap(6),
      Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: error ? AppColors.red : AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Row(
              children: [
                const Icon(AppIcons.clock, size: 17, color: AppColors.blue),
                const Gap(6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatVietnamTime(instant),
                        maxLines: 1,
                        style: AppFonts.body(size: 16, weight: FontWeight.w700),
                      ),
                      Text(
                        formatChargingDate(vietnamWallTime(instant)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.body(size: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

class _SocSlider extends StatelessWidget {
  const _SocSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Expanded(child: BoldText(label, size: 13)),
          Text(
            '${value.round()}%',
            style: AppFonts.body(
              size: 13,
              weight: FontWeight.w700,
              color: AppColors.blue,
            ),
          ),
        ],
      ),
      Slider(
        value: value,
        max: 100,
        divisions: 20,
        label: '${value.round()}%',
        onChanged: onChanged,
      ),
    ],
  );
}

class _Check extends StatelessWidget {
  const _Check({required this.ok, required this.title, required this.body});
  final bool ok;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ok ? AppColors.successBg : AppColors.redBg,
          shape: BoxShape.circle,
        ),
        child: Icon(
          ok ? Icons.check_rounded : Icons.close_rounded,
          size: 14,
          color: ok ? AppColors.success : AppColors.red,
        ),
      ),
      const Gap(10),
      Expanded(
        child: Text.rich(
          TextSpan(
            style: AppFonts.body(size: 13, color: AppColors.body, height: 1.45),
            children: [
              TextSpan(
                text: '$title: ',
                style: AppFonts.body(
                  size: 13,
                  weight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              TextSpan(text: body),
            ],
          ),
        ),
      ),
    ],
  );
}
