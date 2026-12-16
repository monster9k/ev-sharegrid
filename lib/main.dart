import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'data/api.dart';
import 'data/locale_controller.dart';
import 'l10n/l10n.dart';
import 'router.dart';
import 'theme.dart';
import 'widgets/web_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  GoogleFonts.config.allowRuntimeFetching = false;
  await Future.wait([
    apiClient.restoreSession(),
    appLocaleController.load(),
    AppFonts.preload(),
  ]);
  runApp(EvShareGridApp(localeController: appLocaleController));
}

class EvShareGridApp extends StatefulWidget {
  const EvShareGridApp({
    super.key,
    this.initialLocation,
    this.api,
    this.localeController,
  });

  final String? initialLocation;
  final ApiClient? api;
  final LocaleController? localeController;

  @override
  State<EvShareGridApp> createState() => _EvShareGridAppState();
}

class _EvShareGridAppState extends State<EvShareGridApp> {
  late ApiClient _client = widget.api ?? apiClient;
  late GoRouter _router = buildRouter(
    initialLocation: widget.initialLocation,
    api: widget.api,
  );
  late LocaleController _localeController =
      widget.localeController ?? appLocaleController;

  @override
  void initState() {
    super.initState();
    _attachLocaleController();
  }

  void _attachLocaleController() {
    if (widget.localeController == null) {
      _localeController.load();
    } else {
      appLocaleController.setLocaleSync(_localeController.value);
      _localeController.addListener(_syncGlobalLocale);
    }
  }

  @override
  void didUpdateWidget(covariant EvShareGridApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.api != oldWidget.api ||
        widget.initialLocation != oldWidget.initialLocation) {
      _router.dispose();
      _client = widget.api ?? apiClient;
      _router = buildRouter(
        initialLocation: widget.initialLocation,
        api: widget.api,
      );
    }
    if (widget.localeController != oldWidget.localeController) {
      if (oldWidget.localeController != null) {
        oldWidget.localeController!.removeListener(_syncGlobalLocale);
      }
      _localeController = widget.localeController ?? appLocaleController;
      _attachLocaleController();
    }
  }

  void _syncGlobalLocale() {
    appLocaleController.setLocaleSync(_localeController.value);
  }

  @override
  void dispose() {
    _router.dispose();
    if (widget.localeController != null) {
      _localeController.removeListener(_syncGlobalLocale);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Locale>(
    valueListenable: _localeController,
    builder: (context, locale, _) => MaterialApp.router(
      title: 'EV ShareGrid',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: locale,
      supportedLocales: LocaleController.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => LocaleScope(
        controller: _localeController,
        child: PortalSession(client: _client, child: child!),
      ),
      routerConfig: _router,
    ),
  );
}
