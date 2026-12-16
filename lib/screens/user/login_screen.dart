import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../data/api.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/language_switcher.dart';
import '../../widgets/web_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.client});
  final ApiClient? client;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _confirmation = TextEditingController();
  bool _registering = false;
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  void _selectDemo(String email) {
    _password.clear();
    _email.text = email;
    setState(() => _error = null);
  }

  @override
  void initState() {
    super.initState();
    (widget.client ?? apiClient).markIntroSeen();
  }

  @override
  void dispose() {
    _name.dispose();
    _confirmation.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validate(AppLocalizations l10n) {
    if (_registering &&
        (_name.text.trim().isEmpty || _name.text.trim().runes.length > 100)) {
      return l10n.loginErrNameLength;
    }
    final email = _email.text.trim();
    if (email.runes.length > 100 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return l10n.loginErrEmailInvalid;
    }
    if (_registering &&
        (_password.text.runes.length < 8 ||
            _password.text.runes.length > 128)) {
      return l10n.loginErrPasswordLength;
    }
    if (_registering && _password.text != _confirmation.text) {
      return l10n.loginErrPasswordMismatch;
    }
    return _password.text.isEmpty ? l10n.loginErrPasswordRequired : null;
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = context.l10n;
    final error = _validate(l10n);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = widget.client ?? apiClient;
      if (_registering) {
        await api.register(
          fullName: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
        );
      } else {
        await api.login(email: _email.text.trim(), password: _password.text);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _errorMessage(error, context.l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _errorMessage(Object error, AppLocalizations l10n) {
    final profile = error is ProfileLoadException;
    final cause = error is ProfileLoadException ? error.cause : error;
    final message = switch (cause) {
      ApiException(statusCode: 401) when !profile && !_registering =>
        l10n.loginErrWrongCredentials,
      ApiException(statusCode: 409 || 422 || 429) when !profile =>
        cause.message,
      ApiException() => cause.userMessage,
      TimeoutException() => l10n.apiErrTimeout,
      http.ClientException() => l10n.loginErrNetwork,
      FormatException() => l10n.loginErrInvalidData,
      _ => l10n.loginErrActionFailed,
    };
    if (!profile) return message;
    final action = _registering
        ? l10n.loginActionCreatedAccount
        : l10n.loginActionAuthenticated;
    return l10n.loginProfileLoadFailed(action, message);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final demoAccounts = [
      (l10n.loginDemoDriver, 'user1@sharegrid.vn'),
      (l10n.loginDemoHost, 'host1@sharegrid.vn'),
      (l10n.loginDemoAdmin, 'admin@sharegrid.vn'),
    ];
    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(
              24,
              56 + MediaQuery.paddingOf(context).top,
              24,
              36,
            ),
            decoration: const BoxDecoration(
              color: AppColors.sky200,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [BrandMark(), LanguageTogglePill(onSky: true)],
                ),
                const Gap(14),
                Text(
                  l10n.loginWelcome,
                  style: AppFonts.display(
                    size: 32,
                    height: 1.18,
                    color: AppColors.skyInk,
                  ),
                ),
                const Gap(14),
                MutedText(
                  l10n.loginSubtitle,
                  size: 15,
                  color: AppColors.skyInk,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: false, label: Text(l10n.commonSignIn)),
                    ButtonSegment(
                      value: true,
                      label: Text(l10n.loginTabRegister),
                    ),
                  ],
                  selected: {_registering},
                  onSelectionChanged: _busy
                      ? null
                      : (selection) => setState(() {
                          _registering = selection.single;
                          _error = null;
                          _password.clear();
                          _confirmation.clear();
                        }),
                ),
                const Gap(18),
                if ((widget.client ?? apiClient).sessionExpired) ...[
                  Text(l10n.loginSessionExpired),
                  const Gap(12),
                ],
                if (_registering) ...[
                  _Labeled(
                    label: l10n.loginFieldFullName,
                    child: TextField(
                      controller: _name,
                      enabled: !_busy,
                      keyboardType: TextInputType.name,
                      autofillHints: const [AutofillHints.name],
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  const Gap(14),
                ],
                _Labeled(
                  label: l10n.loginFieldEmail,
                  child: TextField(
                    key: const ValueKey('auth-email'),
                    enabled: !_busy,
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.username],
                    style: AppFonts.body(size: 15, weight: FontWeight.w600),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                ),
                const Gap(14),
                _Labeled(
                  label: l10n.loginFieldPassword,
                  child: TextField(
                    key: const ValueKey('auth-password'),
                    enabled: !_busy,
                    controller: _password,
                    obscureText: _obscure,
                    autofillHints: [
                      _registering
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    style: AppFonts.body(size: 15, weight: FontWeight.w600),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        AppIcons.lock,
                        color: AppColors.muted,
                      ),
                      suffixIcon: IconButton(
                        tooltip: _obscure
                            ? l10n.loginShowPassword
                            : l10n.loginHidePassword,
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    onSubmitted: _registering ? null : (_) => _submit(),
                  ),
                ),
                if (_registering) ...[
                  const Gap(14),
                  _Labeled(
                    label: l10n.loginFieldConfirmPassword,
                    child: TextField(
                      controller: _confirmation,
                      enabled: !_busy,
                      obscureText: _obscure,
                      autofillHints: const [AutofillHints.newPassword],
                      onSubmitted: (_) => _submit(),
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const Gap(12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.redBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _error!,
                      style: AppFonts.body(size: 13, color: AppColors.red),
                    ),
                  ),
                ],
                if (_busy) ...[
                  const Gap(12),
                  const LinearProgressIndicator(minHeight: 3),
                ],
                const Gap(18),
                AppButton(
                  label: _busy
                      ? l10n.loginSubmitting
                      : (_registering
                            ? l10n.loginCreateAccount
                            : l10n.loginEnterApp),
                  height: 54,
                  onPressed: _busy ? null : _submit,
                ),
                const Gap(12),
                MutedText(
                  kIsWeb ? l10n.loginSessionHintWeb : l10n.loginSessionHintApp,
                  size: 12,
                ),
                if (!_registering) ...[
                  const Gap(20),
                  _Label(l10n.loginDemoTitle),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (label, email) in demoAccounts)
                        OutlinedButton(
                          onPressed: _busy ? null : () => _selectDemo(email),
                          child: Text(label),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Labeled extends StatelessWidget {
  const _Labeled({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(child: _Label(label)),
      Semantics(label: label, child: child),
    ],
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: BoldText(text, size: 13),
  );
}
