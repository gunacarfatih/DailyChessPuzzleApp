import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

class MessageComposer extends StatefulWidget {
  const MessageComposer({
    super.key,
    required this.enabled,
    this.sendEnabled = true,
    required this.onSend,
    this.onTypingChanged,
  });

  final bool enabled;
  final bool sendEnabled;
  final Future<bool> Function(String content) onSend;
  final ValueChanged<bool>? onTypingChanged;

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _sending = false;

  bool get _canSend =>
      widget.enabled &&
      widget.sendEnabled &&
      !_sending &&
      _controller.text.trim().isNotEmpty &&
      _controller.text.trim().length <= 1000;

  Future<void> _send() async {
    if (!_canSend) return;

    final draft = _controller.value;
    final content = draft.text.trim();
    _controller.clear();
    widget.onTypingChanged?.call(false);

    _focusNode.requestFocus();

    setState(() => _sending = true);

    try {
      final accepted = await widget.onSend(content);

      if (!mounted) return;

      if (!accepted && _controller.text.isEmpty) {
        _controller.value = draft;
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                enabled: widget.enabled,
                focusNode: _focusNode,
                minLines: 1,
                maxLines: 5,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                keyboardType: TextInputType.multiline,
                onChanged: (value) {
                  setState(() {});
                  widget.onTypingChanged?.call(value.trim().isNotEmpty);
                },
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context).messagingWriteMessage,
                  counterText: '',
                  filled: true,
                  fillColor: colors.surfaceContainerHighest,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 15,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(26),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(26),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(26),
                    borderSide: BorderSide(color: colors.primary, width: 1.5),
                  ),
                ),
              ),
            ),
            SizedBox(width: 8),
            TextFieldTapRegion(
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  minimumSize: const Size(52, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                tooltip: AppLocalizations.of(context).messagingSend,
                onPressed: _canSend ? _send : null,
                icon: _sending
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(Icons.send_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
