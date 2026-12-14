import '../../../l10n/generated/app_localizations.dart';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/storage/auth_storage.dart';
import '../services/practice_api_service.dart';

class PracticeThemePicker extends StatefulWidget {
  const PracticeThemePicker({
    super.key,
    required this.selectedThemes,
    required this.enabled,
    required this.onChanged,
  });

  static const int maximumThemes = 10;

  final Set<String> selectedThemes;
  final bool enabled;
  final ValueChanged<Set<String>> onChanged;

  @override
  State<PracticeThemePicker> createState() => _PracticeThemePickerState();
}

class _PracticeThemePickerState extends State<PracticeThemePicker> {
  AppLocalizations get _l10n => AppLocalizations.of(context);

  final _api = PracticeApiService();
  final _searchController = TextEditingController();

  final int _generation = AuthStorage.instance.sessionGeneration;

  CancelToken? _cancelToken;

  List<String> _themes = const [];
  String _query = '';

  bool _loading = true;
  bool _failed = false;

  bool get _authIsCurrent =>
      AuthStorage.instance.sessionGeneration == _generation;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _cancelToken?.cancel();

    final token = CancelToken();
    _cancelToken = token;

    setState(() {
      _loading = true;
      _failed = false;
    });

    try {
      final response = await _api.getThemes(cancelToken: token);

      if (!mounted || !_authIsCurrent || _cancelToken != token) {
        return;
      }

      if (!response.success || response.data == null) {
        throw StateError('Unable to load themes');
      }

      final themes = response.data!.toSet().toList()
        ..sort((a, b) => _label(a).compareTo(_label(b)));

      setState(() {
        _themes = themes;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || !_authIsCurrent || _cancelToken != token) {
        return;
      }

      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  String _label(String value) {
    final spaced = value.replaceAllMapped(
      RegExp(r'([a-z0-9])([A-Z])'),
      (match) => '${match[1]} ${match[2]}',
    );

    if (spaced.isEmpty) return spaced;

    return spaced[0].toUpperCase() + spaced.substring(1);
  }

  void _toggle(String theme) {
    if (!widget.enabled || !_authIsCurrent) {
      return;
    }

    final updated = <String>{...widget.selectedThemes};

    if (updated.contains(theme)) {
      updated.remove(theme);
    } else if (updated.length < PracticeThemePicker.maximumThemes) {
      updated.add(theme);
    }

    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selectedThemes;
    final query = _query.trim().toLowerCase();

    final visibleThemes = _themes
        .where(
          (theme) =>
              theme.toLowerCase().contains(query) ||
              _label(theme).toLowerCase().contains(query),
        )
        .toList();

    return Card(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _l10n.practicePuzzleThemes,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '${selected.length}/'
                  '${PracticeThemePicker.maximumThemes}',
                ),
              ],
            ),

            SizedBox(height: 8),

            if (selected.isEmpty)
              Text(_l10n.practiceAllThemes)
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final theme in selected)
                    InputChip(
                      label: Text(_label(theme)),
                      onDeleted: widget.enabled ? () => _toggle(theme) : null,
                    ),
                ],
              ),

            if (selected.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: widget.enabled
                      ? () => widget.onChanged(<String>{})
                      : null,
                  child: Text(_l10n.practiceClearSelection),
                ),
              ),

            SizedBox(height: 8),

            if (_loading)
              LinearProgressIndicator()
            else if (_failed)
              Column(
                children: [
                  Text(_l10n.practiceThemesFailed),
                  TextButton.icon(
                    onPressed: _load,
                    icon: Icon(Icons.refresh),
                    label: Text(_l10n.practiceRetry),
                  ),
                ],
              )
            else ...[
              TextField(
                controller: _searchController,
                enabled: widget.enabled,
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: _l10n.practiceSearchThemes,
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (value) => setState(() => _query = value),
              ),

              SizedBox(height: 8),

              if (visibleThemes.isEmpty)
                Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(_l10n.practiceNoThemes),
                )
              else
                SizedBox(
                  height: 240,
                  child: Scrollbar(
                    child: ListView.builder(
                      primary: false,
                      itemCount: visibleThemes.length,
                      itemBuilder: (context, index) {
                        final theme = visibleThemes[index];

                        final checked = selected.contains(theme);

                        final canSelect =
                            widget.enabled &&
                            (checked ||
                                selected.length <
                                    PracticeThemePicker.maximumThemes);

                        return CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(_label(theme)),
                          value: checked,
                          onChanged: canSelect ? (_) => _toggle(theme) : null,
                        );
                      },
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _searchController.dispose();
    super.dispose();
  }
}
