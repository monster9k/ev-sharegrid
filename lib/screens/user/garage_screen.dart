import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';
import '../../data/plates.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/api_content.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';

class GarageScreen extends StatefulWidget {
  const GarageScreen({super.key, this.client});

  final ApiClient? client;

  @override
  State<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends State<GarageScreen> {
  ApiClient get _api => widget.client ?? apiClient;
  late var _modelsFuture = _api.getVehicleModels();
  List<Map<String, dynamic>>? _vehicles;
  List<Map<String, dynamic>> _models = [];
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadVehicles();
    _loadModels();
  }

  Future<void> _loadModels() async {
    try {
      final models = await _modelsFuture;
      if (mounted) setState(() => _models = models);
    } catch (_) {}
  }

  Future<void> _loadVehicles() async {
    if (_api.accessToken == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      List<Map<String, dynamic>> list;
      try {
        list = await _api.getVehicles();
      } catch (_) {
        final me = await _api.refreshMe();
        list =
            (me['vehicles'] as List?)
                ?.whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList() ??
            [];
      }
      if (mounted) {
        setState(() {
          _vehicles = list;
        });
      }
    } catch (err) {
      if (mounted) setState(() => _error = err);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setDefault(Map<String, dynamic> vehicle) async {
    final id = (vehicle['vehicle_id'] as num).toInt();
    try {
      await _api.updateVehicle(id, isDefault: true);
      await _api.refreshMe();
      if (!mounted) return;
      final label = vehicle['nickname'] ?? vehicle['plate_number'] ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.garageDefaultSet(label))),
      );
      await _loadVehicles();
    } catch (err) {
      if (!mounted) return;
      final msg = describeError(err);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.garageDefaultSetError(msg))),
      );
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> vehicle) async {
    final l10n = context.l10n;
    final id = (vehicle['vehicle_id'] as num).toInt();
    final plate =
        vehicle['plate_number'] ??
        vehicle['license_plate'] ??
        l10n.garageThisVehicle;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.garageDeleteTitle(plate)),
        content: Text(ctx.l10n.garageDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            child: Text(ctx.l10n.garageDeleteConfirm),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _api.deleteVehicle(id);
      await _api.refreshMe();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.garageDeleted(plate))),
      );
      await _loadVehicles();
    } catch (err) {
      if (!mounted) return;
      final msg = describeError(err);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.garageDeleteError(msg))),
      );
    }
  }

  void _openVehicleFormDialog({Map<String, dynamic>? editingVehicle}) {
    showDialog<void>(
      context: context,
      builder: (ctx) => _VehicleFormDialog(
        editingVehicle: editingVehicle,
        models: _models,
        onSave: (modelId, plate, nickname, socTarget, isDefault) async {
          if (editingVehicle != null) {
            final id = (editingVehicle['vehicle_id'] as num).toInt();
            await _api.updateVehicle(
              id,
              modelId: modelId,
              licensePlate: plate,
              nickname: nickname,
              defaultSocTarget: socTarget,
              isDefault: isDefault,
            );
          } else {
            await _api.createVehicle(
              modelId: modelId,
              licensePlate: plate,
              nickname: nickname,
              defaultSocTarget: socTarget,
              isDefault: isDefault,
            );
          }
          await _api.refreshMe();
          await _loadVehicles();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = _api.currentUser;
    final vehicles =
        _vehicles ??
        (profile?['vehicles'] as List?)
            ?.whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList() ??
        const [];

    return UserScaffold(
      tab: UserTab.profile,
      showSimulationTag: false,
      children: [
        MobileHeader(
          title: l10n.garageTitle,
          onBack: () => context.go('/profile'),
          trailing: profile != null
              ? AppButton(
                  label: l10n.garageAddButton,
                  expand: false,
                  height: 38,
                  radius: 999,
                  fontSize: 13,
                  onPressed: () => _openVehicleFormDialog(),
                )
              : null,
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null)
          ApiErrorCard(error: _error!, onRetry: _loadVehicles),
        if (profile == null)
          SignInCard(l10n.garageSignInPrompt)
        else if (vehicles.isEmpty && !_loading)
          AppCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  children: [
                    const Icon(
                      Icons.directions_car_outlined,
                      size: 44,
                      color: AppColors.muted,
                    ),
                    const Gap(10),
                    BoldText(l10n.garageEmptyTitle, size: 15),
                    const Gap(4),
                    MutedText(l10n.garageEmptyBody, size: 13),
                    const Gap(14),
                    AppButton(
                      label: l10n.garageAddNow,
                      radius: 999,
                      fontSize: 13,
                      onPressed: () => _openVehicleFormDialog(),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          for (final vehicle in vehicles)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: BoldText(
                            '${vehicle['brand'] ?? ''} ${vehicle['model_name'] ?? l10n.garageModelFallback}',
                            size: 16,
                          ),
                        ),
                        if (vehicle['is_default'] == true)
                          Pill(
                            l10n.garageDefaultBadge,
                            bg: AppColors.successBg,
                            fg: AppColors.success,
                          ),
                      ],
                    ),
                    const Gap(6),
                    Text(
                      '${vehicle['nickname'] != null ? '${vehicle['nickname']} · ' : ''}${vehicle['plate_number'] ?? vehicle['license_plate'] ?? '—'}',
                      style: AppFonts.body(
                        size: 14,
                        weight: FontWeight.w600,
                        color: AppColors.navy,
                      ),
                    ),
                    const Gap(4),
                    MutedText(
                      vehicle['default_soc_target'] != null
                          ? l10n.garageVehicleSpecsWithTarget(
                              vehicle['connector_type'] ?? 'CCS2',
                              vnNum(vehicle['battery_kwh']),
                              vnNum(vehicle['max_kw']),
                              vnNum(vehicle['default_soc_target']),
                            )
                          : l10n.garageVehicleSpecs(
                              vehicle['connector_type'] ?? 'CCS2',
                              vnNum(vehicle['battery_kwh']),
                              vnNum(vehicle['max_kw']),
                            ),
                      size: 12,
                    ),
                    const Gap(12),
                    Row(
                      children: [
                        if (vehicle['is_default'] != true) ...[
                          AppButton(
                            label: l10n.garageSetDefaultButton,
                            expand: false,
                            kind: AppButtonKind.outline,
                            radius: 999,
                            fontSize: 12,
                            onPressed: () => _setDefault(vehicle),
                          ),
                          const Gap(8),
                        ],
                        AppButton(
                          label: l10n.garageEditShort,
                          expand: false,
                          kind: AppButtonKind.ghost,
                          radius: 999,
                          fontSize: 12,
                          onPressed: () =>
                              _openVehicleFormDialog(editingVehicle: vehicle),
                        ),
                        const Spacer(),
                        AppButton(
                          label: l10n.commonDelete,
                          expand: false,
                          kind: AppButtonKind.dangerText,
                          radius: 999,
                          fontSize: 12,
                          onPressed: () => _confirmDelete(vehicle),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        const Gap(10),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _modelsFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ApiErrorCard(
                error: snapshot.error!,
                onRetry: () =>
                    setState(() => _modelsFuture = _api.getVehicleModels()),
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ],
    );
  }
}

class _VehicleFormDialog extends StatefulWidget {
  const _VehicleFormDialog({
    this.editingVehicle,
    required this.models,
    required this.onSave,
  });

  final Map<String, dynamic>? editingVehicle;
  final List<Map<String, dynamic>> models;
  final Future<void> Function(
    int modelId,
    String plate,
    String? nickname,
    double socTarget,
    bool isDefault,
  )
  onSave;

  @override
  State<_VehicleFormDialog> createState() => _VehicleFormDialogState();
}

class _VehicleFormDialogState extends State<_VehicleFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late int? _selectedModelId;
  late TextEditingController _plateCtrl;
  late TextEditingController _nickCtrl;
  late bool _isDefault;
  late double _socTarget;
  bool _saving = false;
  String? _errorMessage;

  String? get _vehicleType => widget.models
      .where((model) => model['model_id'] == _selectedModelId)
      .firstOrNull?['vehicle_type']
      ?.toString();

  @override
  void initState() {
    super.initState();
    final v = widget.editingVehicle;
    _selectedModelId =
        (v?['model_id'] as num?)?.toInt() ??
        (widget.models.isNotEmpty
            ? (widget.models.first['model_id'] as num).toInt()
            : null);
    _plateCtrl = TextEditingController(
      text:
          v?['plate_number']?.toString() ??
          v?['license_plate']?.toString() ??
          '',
    );
    _nickCtrl = TextEditingController(text: v?['nickname']?.toString() ?? '');
    _isDefault = v?['is_default'] == true;
    _socTarget = (asNum(v?['default_soc_target']) ?? 80)
        .toDouble()
        .clamp(10, 100)
        .toDouble();
  }

  @override
  void dispose() {
    _plateCtrl.dispose();
    _nickCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedModelId == null) {
      setState(() => _errorMessage = context.l10n.garageErrModelRequired);
      return;
    }
    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    try {
      await widget.onSave(
        _selectedModelId!,
        normalizePlate(_plateCtrl.text, _vehicleType) ??
            _plateCtrl.text.trim().toUpperCase(),
        _nickCtrl.text.trim().isEmpty ? null : _nickCtrl.text.trim(),
        _socTarget,
        _isDefault,
      );
      if (mounted) Navigator.pop(context);
    } catch (err) {
      if (mounted) {
        setState(() {
          _errorMessage = describeError(err);
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isEditing = widget.editingVehicle != null;

    return AlertDialog(
      title: Text(
        isEditing ? l10n.garageDialogEditTitle : l10n.garageDialogAddTitle,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.redBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: AppFonts.body(size: 12, color: AppColors.red),
                  ),
                ),
                const Gap(10),
              ],
              DropdownButtonFormField<int>(
                initialValue: _selectedModelId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.garageFieldModel,
                  prefixIcon: const Icon(Icons.electric_car),
                ),
                items: [
                  for (final m in widget.models)
                    DropdownMenuItem<int>(
                      value: (m['model_id'] as num).toInt(),
                      child: Text(
                        '${m['brand']} ${m['model_name']} (${m['connector_type']})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (val) => setState(() => _selectedModelId = val),
                validator: (val) =>
                    val == null ? l10n.garageErrModelRequired : null,
              ),
              const Gap(12),
              TextFormField(
                controller: _plateCtrl,
                decoration: InputDecoration(
                  labelText: l10n.garageFieldPlate,
                  hintText: _vehicleType == 'MOTORBIKE'
                      ? l10n.garagePlateHintMotorbike
                      : l10n.garagePlateHintCar,
                  prefixIcon: const Icon(Icons.badge_outlined),
                  errorMaxLines: 3,
                ),
                textCapitalization: TextCapitalization.characters,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  }
                },
                validator: (val) => plateError(val ?? '', _vehicleType),
              ),
              const Gap(12),
              TextFormField(
                controller: _nickCtrl,
                decoration: InputDecoration(
                  labelText: l10n.garageFieldNickname,
                  hintText: l10n.garageNicknameHint,
                  prefixIcon: const Icon(Icons.edit_note),
                ),
              ),
              const Gap(12),
              Text(
                l10n.garageDefaultSocLabel(vnNum(_socTarget)),
                style: AppFonts.body(size: 13, weight: FontWeight.w600),
              ),
              Slider(
                key: const Key('vehicle-default-soc'),
                value: _socTarget,
                min: 10,
                max: 100,
                divisions: 18,
                label: '${vnNum(_socTarget)}%',
                semanticFormatterCallback: (value) =>
                    l10n.garageDefaultSocSemantics(vnNum(value)),
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _socTarget = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.garageSetDefaultSwitch),
                value: _isDefault,
                onChanged: (val) => setState(() => _isDefault = val),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        AppButton(
          label: _saving
              ? l10n.commonSaving
              : (isEditing ? l10n.commonSaveChanges : l10n.garageAddSubmit),
          expand: false,
          radius: 999,
          fontSize: 13,
          onPressed: _saving ? null : _submit,
        ),
      ],
    );
  }
}
