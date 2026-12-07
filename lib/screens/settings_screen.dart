import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/navigation/app_routes.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_feedback.dart';
import '../core/utils/formatters.dart';
import '../core/utils/input_validators.dart';
import '../core/utils/responsive.dart';
import '../providers/auth_provider.dart';
import '../providers/budget_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';
import '../services/export_service.dart';
import '../widgets/no_internet_dialog.dart';
import 'auth_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.exportService});

  final ExportService? exportService;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isExporting = false;

  ExportService get _exportService => widget.exportService ?? ExportService();

  Future<void> _openAuthScreen(
    BuildContext context, {
    required AuthScreenMode mode,
  }) async {
    await Navigator.of(context).pushNamed(
      AppRoutes.login,
      arguments: AuthScreenArgs(
        initialMode: mode,
        allowGuestContinue: false,
      ),
    );
  }

  Future<void> _showEditProfileDialog(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => _EditProfileDialog(
        initialName: auth.displayName ?? '',
      ),
    );

    if (newName == null || !context.mounted) return;
    if (!await ensureInternetConnection(context)) return;
    if (!context.mounted) return;
    final ok = await auth.updateDisplayName(newName);
    if (!context.mounted) return;

    if (ok) {
      AppFeedback.showSuccess(context, AppStrings.displayNameUpdated);
    } else {
      AppFeedback.showError(
        context,
        auth.errorMessage ?? AppStrings.errProfileUpdate,
      );
    }
  }

  Future<void> _showChangePasswordDialog(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final result = await showDialog<({String currentPassword, String newPassword})>(
      context: context,
      builder: (context) => const _ChangePasswordDialog(),
    );

    if (result == null || !context.mounted) return;
    if (!await ensureInternetConnection(context)) return;
    if (!context.mounted) return;
    final ok = await auth.changePassword(
      currentPassword: result.currentPassword,
      newPassword: result.newPassword,
    );
    if (!context.mounted) return;

    if (ok) {
      AppFeedback.showSuccess(context, AppStrings.passwordChangedSuccess);
    } else {
      AppFeedback.showError(
        context,
        auth.errorMessage ?? AppStrings.errPasswordChange,
      );
    }
  }

  Future<void> _sendVerificationEmail(BuildContext context) async {
    if (!await ensureInternetConnection(context)) return;
    if (!context.mounted) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.sendEmailVerification();
    if (!context.mounted) return;

    if (ok) {
      AppFeedback.showSuccess(context, AppStrings.verificationEmailSent);
    } else {
      AppFeedback.showError(
        context,
        auth.errorMessage ?? AppStrings.errEmailVerification,
      );
    }
  }

  Future<void> _refreshVerification(BuildContext context) async {
    if (!await ensureInternetConnection(context)) return;
    if (!context.mounted) return;
    final auth = context.read<AuthProvider>();
    final verified = await auth.refreshEmailVerification();
    if (!context.mounted) return;

    if (auth.errorMessage != null) {
      AppFeedback.showError(context, auth.errorMessage!);
    } else if (verified) {
      AppFeedback.showSuccess(context, AppStrings.emailVerificationRefreshed);
    } else {
      AppFeedback.showSuccess(context, AppStrings.emailStillUnverified);
    }
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final isGuest = context.read<AuthProvider>().isAnonymous;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.signOutDialogTitle),
        content: Text(
          isGuest
              ? AppStrings.signOutGuestConfirm
              : AppStrings.signOutEmailConfirm,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AppStrings.signOutBtn),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      if (!await ensureInternetConnection(context)) return;
      if (!context.mounted) return;
      context.read<ExpenseProvider>().clearFilters();
      final auth = context.read<AuthProvider>();
      await auth.signOut();
      if (!context.mounted) return;
      if (auth.errorMessage != null) {
        AppFeedback.showError(context, auth.errorMessage!);
        return;
      }
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.login,
        (_) => false,
      );
    }
  }

  Future<void> _exportAllCsv(BuildContext context) async {
    if (_isExporting) return;
    final allTx = context.read<ExpenseProvider>().allTransactions;
    final currencyCode = context.read<SettingsProvider>().currencyCode;

    if (allTx.isEmpty) {
      AppFeedback.showError(context, AppStrings.exportNothingToExport);
      return;
    }

    setState(() => _isExporting = true);
    try {
      await _exportService.exportTransactionsCsv(
        transactions: allTx,
        currencyCode: currencyCode,
      );
      if (context.mounted) {
        AppFeedback.showSuccess(context, AppStrings.exportCsvSuccess);
      }
    } catch (e) {
      debugPrint('CSV export failed: $e');
      if (context.mounted) {
        AppFeedback.showError(context, AppStrings.exportFailedPrefix);
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportMonthlyPdf(BuildContext context) async {
    if (_isExporting) return;
    final expenseProvider = context.read<ExpenseProvider>();
    final currencyCode = context.read<SettingsProvider>().currencyCode;
    final auth = context.read<AuthProvider>();
    final monthlyTx = expenseProvider.monthlyTransactions;

    if (monthlyTx.isEmpty) {
      AppFeedback.showError(context, AppStrings.exportNothingToExport);
      return;
    }

    final ownerLabel = auth.displayName?.trim().isNotEmpty == true
        ? auth.displayName!.trim()
        : auth.email;

    setState(() => _isExporting = true);
    try {
      await _exportService.exportMonthlyPdf(
        transactions: monthlyTx,
        summary: expenseProvider.currentMonthSummary,
        breakdown: expenseProvider.currentMonthBreakdown,
        month: expenseProvider.selectedMonth,
        currencyCode: currencyCode,
        ownerLabel: ownerLabel,
      );
      if (context.mounted) {
        AppFeedback.showSuccess(context, AppStrings.exportPdfSuccess);
      }
    } catch (e) {
      debugPrint('PDF export failed: $e');
      if (context.mounted) {
        AppFeedback.showError(context, AppStrings.exportFailedPrefix);
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.clearAllDialogTitle),
        content: const Text(AppStrings.clearAllDialogContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AppStrings.clearAll),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      if (!await ensureInternetConnection(context)) return;
      if (!context.mounted) return;
      try {
        await context.read<ExpenseProvider>().clearAll();
        if (!context.mounted) return;
        await context.read<BudgetProvider>().reloadAfterReset();
        if (!context.mounted) return;
        AppFeedback.showSuccess(context, AppStrings.clearAllDone);
      } catch (e) {
        debugPrint('Failed to clear data: $e');
        if (!context.mounted) return;
        AppFeedback.showError(context, AppStrings.errClearAllData);
      }
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final requiresPassword = auth.isEmailSynced;

    final result = await showDialog<({bool confirmed, String? password})>(
      context: context,
      builder: (context) => _DeleteAccountDialog(
        requiresPassword: requiresPassword,
      ),
    );

    if (result == null || !result.confirmed || !context.mounted) return;
    if (!await ensureInternetConnection(context)) return;
    if (!context.mounted) return;

    final ok = await auth.deleteAccount(currentPassword: result.password);
    if (!context.mounted) return;

    if (!ok) {
      AppFeedback.showError(
        context,
        auth.errorMessage ?? AppStrings.errDeleteAccount,
      );
      return;
    }

    context.read<ExpenseProvider>().clearFilters();
    AppFeedback.showSuccess(context, AppStrings.deleteAccountSuccess);
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (_) => false,
    );
  }

  Future<void> _updateThemeMode(BuildContext context, ThemeMode mode) async {
    if (!await ensureInternetConnection(context)) return;
    if (!context.mounted) return;
    try {
      await context.read<SettingsProvider>().setThemeMode(mode);
    } catch (e) {
      debugPrint('Failed to update theme mode: $e');
      if (!context.mounted) return;
      AppFeedback.showError(context, AppStrings.errSaveSettings);
    }
  }

  Future<void> _updateCurrencyCode(BuildContext context, String code) async {
    if (!await ensureInternetConnection(context)) return;
    if (!context.mounted) return;
    try {
      await context.read<SettingsProvider>().setCurrencyCode(code);
    } catch (e) {
      debugPrint('Failed to update currency code: $e');
      if (!context.mounted) return;
      AppFeedback.showError(context, AppStrings.errSaveSettings);
    }
  }

  String _initialsFor(AuthProvider auth) {
    final name = auth.displayName?.trim() ?? '';
    if (name.isNotEmpty) {
      final parts = name.split(RegExp(r'\s+'));
      if (parts.length >= 2) {
        return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
      }
      return name[0].toUpperCase();
    }
    final email = auth.email?.trim() ?? '';
    if (email.isNotEmpty) return email[0].toUpperCase();
    return 'G';
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final fColors = context.financialColors;
    final isEmailSynced = auth.isEmailSynced;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.titleSettings)),
      body: Column(
        children: [
          const OfflineStatusBanner(),
          Expanded(
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: ResponsiveContentContainer(
                  maxWidth: 640,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (auth.isFirebaseEnabled) ...[
                  Text(
                    AppStrings.cloudSyncAndAccount,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isEmailSynced
                                      ? fColors.incomeContainer
                                      : fColors.warningContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isEmailSynced
                                          ? Icons.cloud_done_rounded
                                          : Icons.cloud_upload_outlined,
                                      size: 14,
                                      color: isEmailSynced
                                          ? fColors.income
                                          : fColors.warning,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isEmailSynced
                                          ? AppStrings.syncedWithEmail
                                          : AppStrings.guestSessionBadge,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: isEmailSynced
                                            ? fColors.income
                                            : fColors.warning,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isEmailSynced) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: auth.isEmailVerified
                                        ? fColors.incomeContainer
                                        : colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    auth.isEmailVerified
                                        ? AppStrings.emailVerifiedBadge
                                        : AppStrings.emailNotVerifiedBadge,
                                    style:
                                        theme.textTheme.labelSmall?.copyWith(
                                      color: auth.isEmailVerified
                                          ? fColors.income
                                          : colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                              const Spacer(),
                              if (auth.isBusy)
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              else if (isEmailSynced && !auth.isEmailVerified)
                                IconButton(
                                  tooltip:
                                      AppStrings.refreshVerificationTooltip,
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () =>
                                      _refreshVerification(context),
                                  icon: const Icon(Icons.refresh_rounded,
                                      size: 18),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: colorScheme.primaryContainer,
                                child: Text(
                                  _initialsFor(auth),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      auth.isAnonymous
                                          ? AppStrings.syncWithEmailTitle
                                          : (auth.displayName
                                                      ?.trim()
                                                      .isNotEmpty ==
                                                  true
                                              ? auth.displayName!.trim()
                                              : AppStrings.noNameSet),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      auth.isAnonymous
                                          ? AppStrings.syncWithEmailDesc
                                          : '${auth.email ?? ''}${auth.email != null ? ' · ' : ''}UID: ${auth.uid != null ? auth.uid!.substring(0, auth.uid!.length > 10 ? 10 : auth.uid!.length) : ''}…',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              if (auth.isAnonymous)
                                FilledButton.icon(
                                  onPressed: auth.isBusy
                                      ? null
                                      : () => _openAuthScreen(
                                            context,
                                            mode: AuthScreenMode.syncWithEmail,
                                          ),
                                  icon: const Icon(Icons.cloud_sync_rounded),
                                  label:
                                      const Text(AppStrings.syncWithEmailBtn),
                                ),
                              if (isEmailSynced) ...[
                                FilledButton.tonalIcon(
                                  onPressed: auth.isBusy
                                      ? null
                                      : () => _showEditProfileDialog(context),
                                  icon: const Icon(Icons.edit_outlined,
                                      size: 18),
                                  label: const Text(AppStrings.editProfile),
                                ),
                                OutlinedButton.icon(
                                  onPressed: auth.isBusy
                                      ? null
                                      : () =>
                                          _showChangePasswordDialog(context),
                                  icon: const Icon(Icons.lock_reset_rounded,
                                      size: 18),
                                  label: const Text(AppStrings.changePassword),
                                ),
                                if (!auth.isEmailVerified)
                                  OutlinedButton.icon(
                                    onPressed: auth.isBusy
                                        ? null
                                        : () =>
                                            _sendVerificationEmail(context),
                                    icon: const Icon(
                                      Icons.mark_email_read_outlined,
                                      size: 18,
                                    ),
                                    label:
                                        const Text(AppStrings.verifyEmailBtn),
                                  ),
                              ],
                              OutlinedButton.icon(
                                onPressed: auth.isBusy
                                    ? null
                                    : () => _openAuthScreen(
                                          context,
                                          mode: AuthScreenMode.signIn,
                                        ),
                                icon: const Icon(Icons.login_rounded, size: 18),
                                label: Text(
                                  auth.isAnonymous
                                      ? AppStrings.signIn
                                      : AppStrings.switchAccountBtn,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: auth.isBusy
                                    ? null
                                    : () => _confirmSignOut(context),
                                icon: const Icon(Icons.logout_rounded, size: 18),
                                label: const Text(AppStrings.signOutBtn),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                Text(
                  AppStrings.appearanceSection,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.themeModeLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.system,
                                label: Text(AppStrings.themeSystem),
                                icon: Icon(Icons.brightness_auto_rounded),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                label: Text(AppStrings.themeLight),
                                icon: Icon(Icons.light_mode_rounded),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                label: Text(AppStrings.themeDark),
                                icon: Icon(Icons.dark_mode_rounded),
                              ),
                            ],
                            selected: {settings.themeMode},
                            onSelectionChanged: (values) =>
                                _updateThemeMode(context, values.first),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  AppStrings.preferencesSection,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.currencyLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: AppFormatters.currencySymbols.entries
                              .map((entry) {
                            return ChoiceChip(
                              selected: settings.currencyCode == entry.key,
                              label: Text('${entry.value} ${entry.key}'),
                              onSelected: (_) =>
                                  _updateCurrencyCode(context, entry.key),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  AppStrings.exportSection,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.table_chart_outlined),
                        title: const Text(AppStrings.exportAllCsvTitle),
                        subtitle: const Text(AppStrings.exportAllCsvSubtitle),
                        trailing: _isExporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.ios_share_rounded, size: 20),
                        onTap:
                            _isExporting ? null : () => _exportAllCsv(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.picture_as_pdf_outlined),
                        title: const Text(AppStrings.exportMonthlyPdfTitle),
                        subtitle:
                            const Text(AppStrings.exportMonthlyPdfSubtitle),
                        trailing: _isExporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.ios_share_rounded, size: 20),
                        onTap: _isExporting
                            ? null
                            : () => _exportMonthlyPdf(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  AppStrings.dataManagementSection,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.delete_sweep_rounded,
                          color: colorScheme.error,
                        ),
                        title: Text(
                          AppStrings.clearAllTitle,
                          style: TextStyle(color: colorScheme.error),
                        ),
                        subtitle: const Text(AppStrings.clearAllSubtitle),
                        onTap: () => _confirmClearAll(context),
                      ),
                      if (auth.isFirebaseEnabled && auth.isSignedIn) ...[
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.person_remove_outlined,
                            color: colorScheme.error,
                          ),
                          title: Text(
                            AppStrings.deleteAccountTitle,
                            style: TextStyle(color: colorScheme.error),
                          ),
                          subtitle: const Text(AppStrings.deleteAccountSubtitle),
                          onTap: auth.isBusy
                              ? null
                              : () => _confirmDeleteAccount(context),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    AppStrings.appVersionLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text(AppStrings.editProfile),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: TextFormField(
            controller: _nameController,
            keyboardType: TextInputType.name,
            textCapitalization: TextCapitalization.words,
            maxLength: 60,
            decoration: const InputDecoration(
              labelText: AppStrings.displayNameLabel,
              hintText: AppStrings.fullNameHint,
              prefixIcon: Icon(Icons.person_outline_rounded),
              counterText: '',
            ),
            validator: InputValidators.validateFullName,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(
                InputValidators.normalizeWhitespace(_nameController.text),
              );
            }
          },
          child: const Text(AppStrings.save),
        ),
      ],
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text(AppStrings.changePassword),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _currentController,
                obscureText: _obscureCurrent,
                textInputAction: TextInputAction.next,
                inputFormatters: [NoWhitespaceFormatter()],
                decoration: InputDecoration(
                  labelText: AppStrings.currentPasswordLabel,
                  hintText: AppStrings.currentPasswordHint,
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscureCurrent
                        ? AppStrings.showPasswordTooltip
                        : AppStrings.hidePasswordTooltip,
                    onPressed: () =>
                        setState(() => _obscureCurrent = !_obscureCurrent),
                    icon: Icon(
                      _obscureCurrent
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (v) => InputValidators.validatePassword(
                  v,
                  enforceStrongFormat: false,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _newController,
                obscureText: _obscureNew,
                textInputAction: TextInputAction.next,
                inputFormatters: [NoWhitespaceFormatter()],
                decoration: InputDecoration(
                  labelText: AppStrings.newPasswordLabel,
                  hintText: AppStrings.newPasswordHint,
                  prefixIcon: const Icon(Icons.lock_reset_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscureNew
                        ? AppStrings.showPasswordTooltip
                        : AppStrings.hidePasswordTooltip,
                    onPressed: () => setState(() => _obscureNew = !_obscureNew),
                    icon: Icon(
                      _obscureNew
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (v) => InputValidators.validatePassword(
                  v,
                  enforceStrongFormat: true,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _confirmController,
                obscureText: _obscureConfirm,
                textInputAction: TextInputAction.done,
                inputFormatters: [NoWhitespaceFormatter()],
                decoration: InputDecoration(
                  labelText: AppStrings.confirmNewPasswordLabel,
                  hintText: AppStrings.confirmPasswordHint,
                  prefixIcon: const Icon(Icons.check_circle_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscureConfirm
                        ? AppStrings.showPasswordTooltip
                        : AppStrings.hidePasswordTooltip,
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                    icon: Icon(
                      _obscureConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (v) => InputValidators.validateConfirmPassword(
                  v,
                  _newController.text,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop((
                currentPassword: _currentController.text,
                newPassword: _newController.text,
              ));
            }
          },
            child: const Text(AppStrings.save),
        ),
      ],
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.requiresPassword});

  final bool requiresPassword;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      scrollable: true,
      title: const Text(AppStrings.deleteAccountDialogTitle),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.requiresPassword
                    ? AppStrings.deleteAccountConfirmEmail
                    : AppStrings.deleteAccountConfirmGuest,
              ),
              if (widget.requiresPassword) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  inputFormatters: [NoWhitespaceFormatter()],
                  decoration: InputDecoration(
                    labelText: AppStrings.currentPasswordLabel,
                    hintText: AppStrings.currentPasswordHint,
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? AppStrings.showPasswordTooltip
                          : AppStrings.hidePasswordTooltip,
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return AppStrings.errCurrentPasswordRequired;
                    }
                    return null;
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.error,
            foregroundColor: colorScheme.onError,
          ),
          onPressed: () {
            if (!widget.requiresPassword || _formKey.currentState!.validate()) {
              Navigator.of(context).pop((
                confirmed: true,
                password: widget.requiresPassword
                    ? _passwordController.text
                    : null,
              ));
            }
          },
          child: const Text(AppStrings.deleteAccountBtn),
        ),
      ],
    );
  }
}

