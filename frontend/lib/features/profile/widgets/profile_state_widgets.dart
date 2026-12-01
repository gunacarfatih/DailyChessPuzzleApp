import '../../../l10n/generated/app_localizations.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

const _gold = AppTheme.profileGoldColor;
const _background = AppTheme.profileSurfaceColor;
const _border = AppTheme.profileBorderColor;
const _warning = AppTheme.warningColor;

/// İlk veri yüklenirken gösterilir.
class ProfileLoadingState extends StatelessWidget {
  final String? title;
  final String? message;
  final bool compact;

  const ProfileLoadingState({
    super.key,
    this.title,
    this.message,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return _ProfileStateContainer(
      compact: compact,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: compact ? 26 : 40,
            height: compact ? 26 : 40,
            child: const CircularProgressIndicator(
              color: _gold,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title ?? AppLocalizations.of(context).informationLoading,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: compact ? 13 : 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondaryColor,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// İlk yükleme başarısız olduğunda gösterilir.
class ProfileErrorState extends StatelessWidget {
  final String? title;
  final String message;
  final VoidCallback? onRetry;
  final bool isRetrying;
  final bool compact;
  final IconData icon;

  const ProfileErrorState({
    super.key,
    this.title,
    required this.message,
    this.onRetry,
    this.isRetrying = false,
    this.compact = false,
    this.icon = Icons.cloud_off_outlined,
  });

  @override
  Widget build(BuildContext context) {
    return _ProfileStateContainer(
      compact: compact,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StateIcon(icon: icon, color: _warning, compact: compact),
          const SizedBox(height: 16),
          Text(
            title ?? AppLocalizations.of(context).informationLoadFailed,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 14 : 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 18),
            _RetryButton(onRetry: onRetry, isRetrying: isRetrying),
          ],
        ],
      ),
    );
  }
}

/// Başarılı bir istek sonucunda veri bulunmadığında gösterilir.
class ProfileEmptyState extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final IconData actionIcon;
  final VoidCallback? onAction;
  final bool compact;

  const ProfileEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.actionIcon = Icons.refresh,
    this.onAction,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return _ProfileStateContainer(
      compact: compact,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StateIcon(icon: icon, color: _gold, compact: compact),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 14 : 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textSecondaryColor,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          if (onAction != null && actionLabel != null) ...[
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: onAction,
              icon: Icon(actionIcon, size: 18),
              label: Text(actionLabel!),
              style: _outlinedButtonStyle(),
            ),
          ],
        ],
      ),
    );
  }
}

/// Mevcut veriler korunurken yenileme durumunu gösterir.
///
/// Yenileme başarılı olduğunda görünmez.
/// Yenileme sırasında mevcut içeriği kapatmaz.
/// Yenileme başarısız olduğunda kullanıcıyı bilgilendirir.
class ProfileRefreshNotice extends StatelessWidget {
  final bool isRefreshing;
  final String? error;
  final VoidCallback? onRetry;
  final String? refreshingMessage;
  final String? errorTitle;
  final String? cachedDataMessage;

  const ProfileRefreshNotice({
    super.key,
    required this.isRefreshing,
    this.error,
    this.onRetry,
    this.refreshingMessage,
    this.errorTitle,
    this.cachedDataMessage,
  });

  @override
  Widget build(BuildContext context) {
    if (!isRefreshing && error == null) {
      return const SizedBox.shrink();
    }

    if (isRefreshing) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.sync, color: _gold, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    refreshingMessage ??
                        AppLocalizations.of(context).informationRefreshing,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const LinearProgressIndicator(
              color: _gold,
              backgroundColor: Colors.white12,
              minHeight: 3,
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _warning.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _warning.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: _warning, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  errorTitle ??
                      AppLocalizations.of(context).informationRefreshFailed,
                  style: const TextStyle(
                    color: _warning,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  error!,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  cachedDataMessage ??
                      AppLocalizations.of(context).cachedDataDescription,
                  style: const TextStyle(
                    color: AppTheme.textMutedColor,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh, size: 17),
                    label: Text(AppLocalizations.of(context).retry),
                    style: TextButton.styleFrom(foregroundColor: _gold),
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

/// Ortak durum kartlarının dış görünümü.
class _ProfileStateContainer extends StatelessWidget {
  final Widget child;
  final bool compact;

  const _ProfileStateContainer({required this.child, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 16 : 24,
        vertical: compact ? 20 : 36,
      ),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(compact ? 16 : 20),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }
}

/// Hata ve boş veri durumlarında kullanılan ortak ikon.
class _StateIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool compact;

  const _StateIcon({
    required this.icon,
    required this.color,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? 48 : 68,
      height: compact ? 48 : 68,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Icon(icon, color: color, size: compact ? 25 : 34),
    );
  }
}

/// Yeniden deneme sırasında tekrar tıklamayı engeller.
class _RetryButton extends StatelessWidget {
  final VoidCallback? onRetry;
  final bool isRetrying;

  const _RetryButton({required this.onRetry, required this.isRetrying});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: isRetrying ? null : onRetry,
      icon: isRetrying
          ? const SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(color: _gold, strokeWidth: 2),
            )
          : const Icon(Icons.refresh, size: 18),
      label: Text(
        isRetrying
            ? AppLocalizations.of(context).retrying
            : AppLocalizations.of(context).retry,
      ),
      style: _outlinedButtonStyle(),
    );
  }
}

ButtonStyle _outlinedButtonStyle() {
  return OutlinedButton.styleFrom(
    foregroundColor: _gold,
    minimumSize: const Size(0, AppTheme.minimumTouchSize),
    disabledForegroundColor: AppTheme.textMutedColor,
    side: BorderSide(color: _gold.withValues(alpha: 0.45)),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  );
}
