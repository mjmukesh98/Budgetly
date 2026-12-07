import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/utils/app_feedback.dart';
import '../providers/network_provider.dart';

Future<bool> showNoInternetDialog(
  BuildContext context, {
  bool allowContinueOffline = true,
  Future<void> Function()? onRestored,
}) async {
  final network = context.read<NetworkProvider>();
  if (network.isDialogOpen) return false;

  network.setDialogOpen(true);
  try {
    final restored = await showDialog<bool>(
      context: context,
      barrierDismissible: allowContinueOffline,
      builder: (_) => _NoInternetDialog(
        allowContinueOffline: allowContinueOffline,
      ),
    );

    if (restored == true && context.mounted) {
      if (onRestored != null) {
        await onRestored();
      }
      if (context.mounted) {
        AppFeedback.showSuccess(context, AppStrings.connectionRestored);
      }
      return true;
    }
    return false;
  } finally {
    network.setDialogOpen(false);
  }
}

Future<bool> ensureInternetConnection(
  BuildContext context, {
  bool allowContinueOffline = false,
  Future<void> Function()? onRestored,
}) async {
  final network = context.read<NetworkProvider>();
  if (!network.monitoringEnabled) return true;

  final online = await network.checkNow();
  if (online) return true;
  if (!context.mounted) return false;

  return showNoInternetDialog(
    context,
    allowContinueOffline: allowContinueOffline,
    onRestored: onRestored,
  );
}

class OfflineStatusBanner extends StatelessWidget {
  const OfflineStatusBanner({
    super.key,
    this.onRestored,
  });

  final Future<void> Function()? onRestored;

  @override
  Widget build(BuildContext context) {
    final network = context.watch<NetworkProvider>();
    if (!network.monitoringEnabled || network.isOnline) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 18,
              color: colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppStrings.offlineBannerMessage,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onErrorContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: network.isChecking
                  ? null
                  : () async {
                      final restored = await network.checkNow();
                      if (!context.mounted) return;
                      if (restored) {
                        if (onRestored != null) {
                          await onRestored!();
                        }
                        if (context.mounted) {
                          AppFeedback.showSuccess(
                            context,
                            AppStrings.connectionRestored,
                          );
                        }
                      } else {
                        await showNoInternetDialog(
                          context,
                          allowContinueOffline: true,
                          onRestored: onRestored,
                        );
                      }
                    },
              style: TextButton.styleFrom(
                foregroundColor: colorScheme.onErrorContainer,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: network.isChecking
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.onErrorContainer,
                      ),
                    )
                  : const Text(AppStrings.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoInternetDialog extends StatefulWidget {
  const _NoInternetDialog({required this.allowContinueOffline});

  final bool allowContinueOffline;

  @override
  State<_NoInternetDialog> createState() => _NoInternetDialogState();
}

class _NoInternetDialogState extends State<_NoInternetDialog> {
  bool _isRetrying = false;
  bool _stillOffline = false;

  Future<void> _retry() async {
    if (_isRetrying) return;
    setState(() {
      _isRetrying = true;
      _stillOffline = false;
    });

    final online = await context.read<NetworkProvider>().checkNow();
    if (!mounted) return;

    if (online) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isRetrying = false;
        _stillOffline = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AlertDialog(
      icon: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.wifi_off_rounded,
          size: 28,
          color: colorScheme.onErrorContainer,
        ),
      ),
      title: const Text(
        AppStrings.noInternetTitle,
        textAlign: TextAlign.center,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.allowContinueOffline
                ? AppStrings.noInternetMessage
                : AppStrings.noInternetActionMessage,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (_stillOffline) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                AppStrings.noInternetStillOffline,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: _isRetrying ? null : () => Navigator.of(context).pop(false),
          child: Text(
            widget.allowContinueOffline
                ? AppStrings.continueOffline
                : AppStrings.cancel,
          ),
        ),
        FilledButton.icon(
          onPressed: _isRetrying ? null : _retry,
          icon: _isRetrying
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded, size: 18),
          label: const Text(AppStrings.tryAgain),
        ),
      ],
    );
  }
}
