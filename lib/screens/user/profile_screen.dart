import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/api_content.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';
import '../../widgets/language_switcher.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.client});

  final ApiClient? client;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  ApiClient get _api => widget.client ?? apiClient;
  late Future<Map<String, dynamic>>? _profile = _api.accessToken == null
      ? null
      : _api.getMe();

  Future<void> _openEditProfileDialog(Map<String, dynamic> profile) async {
    final messenger = ScaffoldMessenger.of(context);
    final nameCtrl = TextEditingController(
      text: profile['full_name']?.toString() ?? '',
    );
    final phoneCtrl = TextEditingController(
      text: profile['phone']?.toString() ?? '',
    );
    final formKey = GlobalKey<FormState>();
    String? errorMessage;
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final l10n = context.l10n;
          return AlertDialog(
            title: Text(l10n.profileEditTitle),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.redBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          errorMessage!,
                          style: AppFonts.body(size: 12, color: AppColors.red),
                        ),
                      ),
                      const Gap(10),
                    ],
                    TextFormField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.profileFieldFullName,
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return l10n.profileErrFullNameRequired;
                        }
                        return null;
                      },
                    ),
                    const Gap(12),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: l10n.profileFieldPhone,
                        hintText: l10n.profilePhoneHint,
                        prefixIcon: const Icon(Icons.phone_outlined),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialogCtx),
                child: Text(l10n.commonCancel),
              ),
              AppButton(
                label: saving ? l10n.commonSaving : l10n.commonSaveChanges,
                expand: false,
                radius: 999,
                fontSize: 13,
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() {
                          saving = true;
                          errorMessage = null;
                        });
                        try {
                          await _api.updateProfile(
                            fullName: nameCtrl.text.trim(),
                            phone: phoneCtrl.text.trim().isEmpty
                                ? null
                                : phoneCtrl.text.trim(),
                          );
                          await _api.getMe();
                          if (dialogCtx.mounted) {
                            Navigator.pop(dialogCtx);
                          }
                          if (mounted) {
                            setState(() => _profile = _api.getMe());
                            messenger.showSnackBar(
                              SnackBar(content: Text(l10n.profileUpdated)),
                            );
                          }
                        } catch (err) {
                          if (dialogCtx.mounted) {
                            setDialogState(() {
                              saving = false;
                              errorMessage = describeError(err);
                            });
                          }
                        }
                      },
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openChangePasswordDialog() async {
    final messenger = ScaffoldMessenger.of(context);
    final curCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String? errorMessage;
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final l10n = context.l10n;
          return AlertDialog(
            title: Text(l10n.profileChangePasswordTitle),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.redBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          errorMessage!,
                          style: AppFonts.body(size: 12, color: AppColors.red),
                        ),
                      ),
                      const Gap(10),
                    ],
                    TextFormField(
                      controller: curCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: l10n.profileFieldCurrentPassword,
                        prefixIcon: const Icon(Icons.lock_clock_outlined),
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return l10n.profileErrCurrentPasswordRequired;
                        }
                        return null;
                      },
                    ),
                    const Gap(12),
                    TextFormField(
                      controller: newCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: l10n.profileFieldNewPassword,
                        helperText: l10n.profilePasswordHelper,
                        prefixIcon: const Icon(Icons.lock_outline),
                      ),
                      validator: (val) {
                        if (val == null ||
                            val.runes.length < 8 ||
                            val.runes.length > 128) {
                          return l10n.profileErrNewPasswordLength;
                        }
                        return null;
                      },
                    ),
                    const Gap(12),
                    TextFormField(
                      controller: confirmCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: l10n.profileFieldConfirmNewPassword,
                        prefixIcon: const Icon(Icons.check_circle_outline),
                      ),
                      validator: (val) {
                        if (val != newCtrl.text) {
                          return l10n.profileErrConfirmMismatch;
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialogCtx),
                child: Text(l10n.commonCancel),
              ),
              AppButton(
                label: saving
                    ? l10n.profileChangingPassword
                    : l10n.profileChangePasswordTitle,
                expand: false,
                radius: 999,
                fontSize: 13,
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() {
                          saving = true;
                          errorMessage = null;
                        });
                        try {
                          await _api.changePassword(
                            currentPassword: curCtrl.text,
                            newPassword: newCtrl.text,
                          );
                          if (dialogCtx.mounted) {
                            Navigator.pop(dialogCtx);
                          }
                          if (mounted) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(l10n.profilePasswordChanged),
                              ),
                            );
                          }
                        } catch (err) {
                          if (dialogCtx.mounted) {
                            setDialogState(() {
                              saving = false;
                              errorMessage = describeError(err);
                            });
                          }
                        }
                      },
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _profile,
    builder: (context, snapshot) {
      final l10n = context.l10n;
      final profile = snapshot.data;
      return UserScaffold(
        tab: UserTab.profile,
        showSimulationTag: false,
        gap: 10,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        children: [
          Text(l10n.profileTitle, style: AppFonts.display(size: 26)),
          if (_profile == null)
            SignInCard(l10n.profileSignInPrompt)
          else if (snapshot.connectionState == ConnectionState.waiting)
            const LinearProgressIndicator()
          else if (snapshot.hasError)
            ApiErrorCard(
              error: snapshot.error!,
              onRetry: () => setState(() => _profile = _api.getMe()),
            )
          else if (profile != null)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const IconBox(AppIcons.profile, size: 44),
                    title: BoldText(
                      profile['full_name']?.toString() ?? l10n.profileTitle,
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MutedText(profile['email']?.toString() ?? ''),
                        if (profile['phone'] != null &&
                            profile['phone'].toString().isNotEmpty)
                          MutedText(profile['phone'].toString(), size: 13),
                      ],
                    ),
                    trailing: Pill(
                      profile['role']?.toString() ?? l10n.commonNone,
                    ),
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: l10n.profileEditTitle,
                          kind: AppButtonKind.soft,
                          height: 38,
                          fontSize: 13,
                          icon: Icons.edit_outlined,
                          onPressed: () => _openEditProfileDialog(profile),
                        ),
                      ),
                      const Gap(8),
                      Expanded(
                        child: AppButton(
                          label: l10n.profileChangePasswordTitle,
                          kind: AppButtonKind.outline,
                          height: 38,
                          fontSize: 13,
                          icon: Icons.lock_outline_rounded,
                          onPressed: _openChangePasswordDialog,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const LanguageSelectorCard(),
          if (_api.accessToken != null) ...[
            _NavRow(
              icon: Icons.directions_car_outlined,
              label: l10n.profileManageVehicles,
              onTap: () => context.go('/garage'),
            ),
            _NavRow(
              icon: Icons.notifications_none_rounded,
              label: l10n.profileNotifications,
              onTap: () => context.go('/notifications'),
            ),
            if (_api.role case 'HOST' || 'ADMIN')
              _NavRow(
                icon: Icons.dashboard_outlined,
                label: _api.role == 'HOST'
                    ? l10n.portalHostTitle
                    : l10n.portalAdminTitle,
                onTap: () =>
                    context.go(_api.role == 'HOST' ? '/host' : '/admin'),
              ),
            AppButton(
              label: l10n.commonSignOut,
              kind: AppButtonKind.outline,
              onPressed: () {
                _api.logout();
                context.go('/login');
              },
            ),
          ],
        ],
      );
    },
  );
}

class _NavRow extends StatelessWidget {
  const _NavRow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.blue),
          const Gap(10),
          Expanded(child: BoldText(label)),
          const Icon(
            Icons.chevron_right_rounded,
            size: 22,
            color: AppColors.muted,
          ),
        ],
      ),
    ),
  );
}
