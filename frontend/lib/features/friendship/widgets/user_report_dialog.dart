import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../../l10n/generated/app_localizations.dart';

import '../models/social_enums.dart';
import '../models/social_user.dart';
import '../models/social_target_request.dart';
import '../models/user_report.dart';
import '../providers/friendship_provider.dart';

Future<bool?> openUserReportDialog(BuildContext context, SocialUser user) {
  final provider = context.read<FriendshipProvider>();
  final generation = context.read<AuthProvider>().sessionGeneration;

  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      final auth = dialogContext.watch<AuthProvider>();

      if (!auth.isLoggedIn || auth.sessionGeneration != generation) {
        final route = ModalRoute.of(dialogContext);
        final navigator = Navigator.of(dialogContext);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!dialogContext.mounted ||
              !navigator.mounted ||
              route == null ||
              !route.isActive) {
            return;
          }

          navigator.removeRoute(route);
        });

        return const SizedBox.shrink();
      }

      return ChangeNotifierProvider.value(
        value: provider,
        child: UserReportDialog(user: user),
      );
    },
  );
}

class UserReportDialog extends StatefulWidget {
  const UserReportDialog({super.key, required this.user});

  final SocialUser user;

  @override
  State<UserReportDialog> createState() => _UserReportDialogState();
}

class _UserReportDialogState extends State<UserReportDialog> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();

  UserReportReason? _reason;

  bool _sending = false;
  String? _error;

  String _label(UserReportReason reason) {
    return switch (reason) {
      UserReportReason.harassment => AppLocalizations.of(
        context,
      ).socialHarassment,
      UserReportReason.spam => AppLocalizations.of(context).socialSpam,
      UserReportReason.inappropriateContent => AppLocalizations.of(
        context,
      ).socialInappropriateContent,
      UserReportReason.impersonation => AppLocalizations.of(
        context,
      ).socialImpersonation,
      UserReportReason.cheating => AppLocalizations.of(context).socialCheating,
      UserReportReason.other => AppLocalizations.of(context).socialOther,
    };
  }

  Future<void> _submit() async {
    final reason = _reason;

    if (_sending || reason == null) return;

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = context.read<FriendshipProvider>();
    final description = _description.text.trim();

    setState(() {
      _sending = true;
      _error = null;
    });

    final success = await provider.reportUser(
      UserReportRequest(
        target: SocialTargetRequest.fromUser(widget.user),
        reason: reason,
        description: description.isEmpty ? null : description,
      ),
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop(true);
      return;
    }

    final failure = provider.mutationError('report:${widget.user.publicId}');

    setState(() {
      _sending = false;

      _error = failure?.errorCode == 'USER_REPORT_COOLDOWN'
          ? AppLocalizations.of(context).socialReportCooldown
          : AppLocalizations.of(context).socialReportFailed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FriendshipProvider>();

    return PopScope(
      canPop: !_sending,
      child: AlertDialog(
        title: Text(AppLocalizations.of(context).socialReportUser),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.user.username,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<UserReportReason>(
                    initialValue: _reason,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)
                          .socialReportReason,
                      border: OutlineInputBorder(),
                    ),
                    items: UserReportReason.values.map((reason) {
                      return DropdownMenuItem(
                        value: reason,
                        child: Text(
                          _label(reason),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: _sending
                        ? null
                        : (reason) {
                            setState(() {
                              _reason = reason;
                              _error = null;
                            });
                          },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _description,
                    enabled: !_sending,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 1000,
                    decoration: InputDecoration(
                      labelText: _reason == UserReportReason.other
                          ? AppLocalizations.of(context)
                                .socialDescriptionRequired
                          : AppLocalizations.of(context)
                                .socialDescriptionOptional,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final text = (value ?? '').trim();

                      if (_reason == UserReportReason.other && text.isEmpty) {
                        return AppLocalizations.of(context)
                            .socialProvideDescription;
                      }

                      if (text.length > 1000) {
                        return AppLocalizations.of(context)
                            .socialDescriptionTooLong;
                      }

                      return null;
                    },
                  ),
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  if (_sending) const LinearProgressIndicator(),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _sending ? null : () => Navigator.of(context).pop(false),
            child: Text(AppLocalizations.of(context).cancel),
          ),
          FilledButton(
            onPressed: _sending || provider.isMutating || _reason == null
                ? null
                : _submit,
            child: Text(AppLocalizations.of(context).socialSubmitReport),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }
}
