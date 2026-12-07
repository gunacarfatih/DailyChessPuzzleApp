part of '../profile_watch_page.dart';

mixin _WatchStates on _ProfileWatchBase {
  // ---------------------------------------------------------
  // LOADING STATE
  // ---------------------------------------------------------

  Widget _buildLoadingState() {
    return _buildStateLayout(
      ProfileLoadingState(title: AppLocalizations.of(context).watchPreparing),
    );
  }

  Widget _buildErrorState(String message) {
    if (_notFound) {
      return _buildStateLayout(
        ProfileEmptyState(
          title: AppLocalizations.of(context).watchSolutionNotFound,
          message: message,
          icon: Icons.history,
          actionLabel: AppLocalizations.of(context).goBack,
          actionIcon: Icons.arrow_back,
          onAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    return _buildStateLayout(
      ProfileErrorState(
        title: AppLocalizations.of(context).watchLoadFailed,
        message: message,
        isRetrying: _loading,
        onRetry: () {
          if (!_loading && !_sessionInvalidated) {
            unawaited(_load());
          }
        },
      ),
    );
  }

  Widget _buildSessionChangedState() {
    return _buildStateLayout(
      ProfileEmptyState(
        icon: Icons.lock_outline,
        title: AppLocalizations.of(context).watchSessionChanged,
        message: AppLocalizations.of(context).watchSessionChangedDescription,
        actionIcon: Icons.arrow_back,
        actionLabel: AppLocalizations.of(context).goBack,
        onAction: () => Navigator.of(context).pop(),
      ),
    );
  }

  Widget _buildStateLayout(Widget child) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingXl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: child,
        ),
      ),
    );
  }
}
