import '../../l10n/generated/app_localizations.dart';

import 'package:flutter/material.dart';

import '../constants/country_catalog.dart';
import '../localization/country_names.dart';
import '../theme/app_theme.dart';

class CountryPicker extends StatefulWidget {
  const CountryPicker({
    super.key,
    this.selectedCountryCode,
    required this.languageCode,
  });

  final String? selectedCountryCode;
  final String languageCode;

  static Future<String?> show(
    BuildContext context, {
    String? selectedCountryCode,
    String? languageCode,
  }) {
    final resolvedLanguage =
        languageCode ?? Localizations.localeOf(context).languageCode;

    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppTheme.surfaceColor,
      builder: (context) => CountryPicker(
        selectedCountryCode: selectedCountryCode,
        languageCode: resolvedLanguage,
      ),
    );
  }

  @override
  State<CountryPicker> createState() => _CountryPickerState();
}

class _CountryPickerState extends State<CountryPicker> {
  final TextEditingController _searchController = TextEditingController();

  late final String _languageCode;
  late final String? _selectedCountryCode;
  late final List<_CountryItem> _countries;

  String _query = '';

  static const String _turkishAlphabet = 'abcçdefgğhıijklmnoöprsştuüvyz';

  static const Map<String, String> _accentReplacements = {
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'å': 'a',
    'æ': 'ae',
    'ç': 'c',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ğ': 'g',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ı': 'i',
    'ñ': 'n',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ø': 'o',
    'œ': 'oe',
    'ş': 's',
    'ß': 'ss',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ý': 'y',
    'ÿ': 'y',
  };

  @override
  void initState() {
    super.initState();

    final language = widget.languageCode.trim().toLowerCase();

    _languageCode = CountryNames.supportedLanguages.contains(language)
        ? language
        : 'en';

    _selectedCountryCode = CountryCatalog.normalize(widget.selectedCountryCode);

    _countries = CountryCatalog.codes.map((code) {
      final name = CountryNames.nameOf(code, _languageCode) ?? code;

      final englishName = CountryNames.nameOf(code, 'en') ?? code;

      return _CountryItem(
        code: code,
        name: name,
        englishName: englishName,
        flag: CountryCatalog.flagEmoji(code),
      );
    }).toList();

    _countries.sort(_compareCountries);
  }

  String _lowercase(String value) {
    if (_languageCode == 'tr') {
      return value.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();
    }

    return value.replaceAll('İ', 'i').toLowerCase();
  }

  String _normalizeSearch(String value) {
    final lower = _lowercase(value.trim());

    return lower.runes.map((rune) {
      final character = String.fromCharCode(rune);

      return _accentReplacements[character] ?? character;
    }).join();
  }

  String _sortKey(String value) {
    final lower = _lowercase(value);

    if (_languageCode == 'tr') {
      return lower.runes.map((rune) {
        final character = String.fromCharCode(rune);
        final index = _turkishAlphabet.indexOf(character);

        if (index >= 0) {
          return String.fromCharCode(0x0100 + index);
        }

        return character;
      }).join();
    }

    if (_languageCode == 'es') {
      return lower.runes.map((rune) {
        final character = String.fromCharCode(rune);

        if (character == 'ñ') {
          return 'n\u0001';
        }

        return _accentReplacements[character] ?? character;
      }).join();
    }

    return _normalizeSearch(lower);
  }

  int _compareCountries(_CountryItem first, _CountryItem second) {
    final comparison = _sortKey(first.name).compareTo(_sortKey(second.name));

    if (comparison != 0) {
      return comparison;
    }

    return first.code.compareTo(second.code);
  }

  List<_CountryItem> get _filteredCountries {
    final query = _normalizeSearch(_query);

    if (query.isEmpty) {
      return _countries;
    }

    return _countries
        .where((country) {
          return _normalizeSearch(country.name).contains(query) ||
              _normalizeSearch(country.englishName).contains(query) ||
              country.code.toLowerCase().contains(query);
        })
        .toList(growable: false);
  }

  void _clearSearch() {
    _searchController.clear();

    setState(() {
      _query = '';
    });
  }

  void _selectCountry(String code) {
    Navigator.of(context).pop(code);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final countries = _filteredCountries;
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: FractionallySizedBox(
        heightFactor: 0.90,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingLg,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppLocalizations.of(context).selectCountry,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: AppLocalizations.of(context).close,
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingLg,
                ),
                child: TextField(
                  key: const ValueKey('country_picker_search'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (value) {
                    setState(() {
                      _query = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: AppLocalizations.of(context).searchCountry,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: AppLocalizations.of(context).clearSearch,
                            onPressed: _clearSearch,
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              const Divider(),
              Expanded(
                child: countries.isEmpty
                    ? _buildEmptyState(theme)
                    : ListView.builder(
                        key: const ValueKey('country_picker_list'),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingSm,
                          vertical: AppTheme.spacingSm,
                        ),
                        itemCount: countries.length,
                        itemBuilder: (context, index) {
                          return _buildCountryTile(countries[index], theme);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCountryTile(_CountryItem country, ThemeData theme) {
    final isSelected = country.code == _selectedCountryCode;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingXs),
      child: ListTile(
        key: ValueKey('country_picker_${country.code}'),
        selected: isSelected,
        selectedColor: AppTheme.primaryColor,
        selectedTileColor: AppTheme.primaryColor.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.mediumRadius),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spacingLg,
          vertical: AppTheme.spacingXs,
        ),
        leading: SizedBox(
          width: 40,
          child: Center(
            child: ExcludeSemantics(
              child: Text(country.flag, style: const TextStyle(fontSize: 28)),
            ),
          ),
        ),
        title: Text(
          country.name,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected
                ? AppTheme.primaryColor
                : AppTheme.textPrimaryColor,
          ),
        ),
        subtitle: Text(
          country.code,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppTheme.textMutedColor,
          ),
        ),
        trailing: isSelected
            ? const Icon(Icons.check_circle, color: AppTheme.primaryColor)
            : null,
        onTap: () => _selectCountry(country.code),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off,
              size: 48,
              color: AppTheme.textMutedColor,
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              AppLocalizations.of(context).noCountriesFound,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountryItem {
  const _CountryItem({
    required this.code,
    required this.name,
    required this.englishName,
    required this.flag,
  });

  final String code;
  final String name;
  final String englishName;
  final String flag;
}
