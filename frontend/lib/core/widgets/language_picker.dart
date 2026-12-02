import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/app_theme.dart';

class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key, required this.selectedLanguageCode});

  final String? selectedLanguageCode;

  static const String systemLanguageCode = 'system';

  static const Map<String, String> languageNames = {
    'tr': 'Türkçe',
    'en': 'English',
    'de': 'Deutsch',
    'es': 'Español',
    'fr': 'Français',
  };

  static String displayName(String? languageCode) {
    return languageNames[languageCode] ?? 'English';
  }

  static Future<String?> show(
    BuildContext context, {
    required String? selectedLanguageCode,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppTheme.surfaceColor,
      builder: (_) =>
          LanguagePicker(selectedLanguageCode: selectedLanguageCode),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.selectLanguage,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              _buildLanguageTile(
                context,
                code: systemLanguageCode,
                title: l10n.systemLanguage,
                subtitle: l10n.systemLanguageDescription,
                icon: Icons.phone_android,
                selected: selectedLanguageCode == null,
              ),

              const Divider(),

              for (final language in languageNames.entries)
                _buildLanguageTile(
                  context,
                  code: language.key,
                  title: language.value,
                  selected: selectedLanguageCode == language.key,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageTile(
    BuildContext context, {
    required String code,
    required String title,
    required bool selected,
    String? subtitle,
    IconData? icon,
  }) {
    return ListTile(
      key: ValueKey('language_picker_$code'),
      selected: selected,
      selectedColor: AppTheme.primaryColor,
      selectedTileColor: AppTheme.primaryColor.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: icon != null
            ? Icon(icon, color: AppTheme.primaryColor)
            : Text(
                code.toUpperCase(),
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: Icon(
        selected ? Icons.check_circle : Icons.radio_button_unchecked,
        color: selected ? AppTheme.primaryColor : Colors.white38,
      ),
      onTap: () => Navigator.pop(context, code),
    );
  }
}
