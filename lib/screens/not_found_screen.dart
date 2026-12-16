import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key, required this.path, required this.home});

  final String path;
  final String home;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const IconBox(
                    Icons.explore_off_outlined,
                    size: 64,
                    iconSize: 30,
                  ),
                  const Gap(16),
                  Text(
                    l10n.notFoundTitle,
                    textAlign: TextAlign.center,
                    style: AppFonts.display(size: 22),
                  ),
                  const Gap(8),
                  MutedText(l10n.notFoundBody(path), align: TextAlign.center),
                  const Gap(20),
                  AppButton(
                    label: l10n.notFoundGoHome,
                    icon: Icons.home_outlined,
                    expand: false,
                    radius: 999,
                    onPressed: () => context.go(home),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
