import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/api.dart';
import '../l10n/l10n.dart';
import 'common.dart';

class ApiErrorCard extends StatelessWidget {
  const ApiErrorCard({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ErrorBanner(
      describeError(error, fallback: l10n.apiErrLoadFallback),
      actions: [
        if (error is ApiException && (error as ApiException).statusCode == 401)
          TextButton(
            onPressed: () => context.go('/login'),
            child: Text(l10n.commonSignIn),
          )
        else if (onRetry != null)
          TextButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
      ],
    );
  }
}

class SignInCard extends StatelessWidget {
  const SignInCard(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MutedText(message),
        TextButton(
          onPressed: () => context.go('/login'),
          child: Text(context.l10n.commonSignIn),
        ),
      ],
    ),
  );
}
