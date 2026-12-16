import 'package:flutter/material.dart';

import '../data/locale_controller.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import 'common.dart';

class LanguageTogglePill extends StatelessWidget {
  const LanguageTogglePill({super.key, this.onSky = false});

  final bool onSky;

  @override
  Widget build(BuildContext context) {
    final controller = LocaleScope.of(context);
    final isEn = controller.value.languageCode == 'en';
    return Container(
      key: const ValueKey('language-toggle-pill'),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: onSky ? Colors.white.withValues(alpha: 0.88) : Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: onSky ? Colors.white : AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CompactLangChip(
            key: const ValueKey('lang-pill-vi'),
            label: 'VI',
            selected: !isEn,
            onTap: () => controller.setLocale(const Locale('vi')),
          ),
          const Gap(2),
          _CompactLangChip(
            key: const ValueKey('lang-pill-en'),
            label: 'EN',
            selected: isEn,
            onTap: () => controller.setLocale(const Locale('en')),
          ),
        ],
      ),
    );
  }
}

class _CompactLangChip extends StatelessWidget {
  const _CompactLangChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.sky200 : Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Text(
            label,
            style: AppFonts.body(
              size: 12,
              weight: FontWeight.w800,
              color: selected ? AppColors.skyInk : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class LanguageSelectorCard extends StatelessWidget {
  const LanguageSelectorCard({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = LocaleScope.of(context);
    final isEn = controller.value.languageCode == 'en';
    final l10n = context.l10n;
    return AppCard(
      key: const ValueKey('profile-language-card'),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.language_rounded,
                size: 18,
                color: AppColors.blue,
              ),
              const Gap(8),
              Expanded(child: BoldText(l10n.languageSectionTitle, size: 14)),
            ],
          ),
          const Gap(8),
          Row(
            children: [
              Expanded(
                child: _LangOptionButton(
                  key: const ValueKey('lang-option-vi'),
                  label: l10n.languageVietnamese,
                  selected: !isEn,
                  onTap: () => controller.setLocale(const Locale('vi')),
                ),
              ),
              const Gap(8),
              Expanded(
                child: _LangOptionButton(
                  key: const ValueKey('lang-option-en'),
                  label: l10n.languageEnglish,
                  selected: isEn,
                  onTap: () => controller.setLocale(const Locale('en')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LangOptionButton extends StatelessWidget {
  const _LangOptionButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.sky200 : AppColors.bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? AppColors.skyInk.withValues(alpha: 0.25)
                  : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: AppFonts.body(
              size: 13,
              weight: FontWeight.w700,
              color: selected ? AppColors.skyInk : AppColors.body,
            ),
          ),
        ),
      ),
    );
  }
}
