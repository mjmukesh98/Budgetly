import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../core/navigation/app_routes.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/input_validators.dart';
import '../core/utils/responsive.dart';
import '../providers/auth_provider.dart';
import '../providers/network_provider.dart';
import '../widgets/brand_logo.dart';
import '../widgets/no_internet_dialog.dart';

enum AuthScreenMode {
  signIn,
  syncWithEmail,
}

class AuthScreenArgs {
  const AuthScreenArgs({
    this.initialMode = AuthScreenMode.signIn,
    this.allowGuestContinue = true,
  });

  final AuthScreenMode initialMode;
  final bool allowGuestContinue;
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    this.initialMode = AuthScreenMode.signIn,
    this.allowGuestContinue = true,
  });

  final AuthScreenMode initialMode;
  final bool allowGuestContinue;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late AuthScreenMode _mode;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String _passwordValue = '';

  bool get _isSyncMode => _mode == AuthScreenMode.syncWithEmail;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _passwordController.addListener(() {
      if (mounted) {
        setState(() => _passwordValue = _passwordController.text);
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _switchMode(AuthScreenMode mode) {
    if (_mode == mode) return;
    context.read<AuthProvider>().clearError();
    setState(() {
      _mode = mode;
      _formKey.currentState?.reset();
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (!await ensureInternetConnection(context)) return;
    if (!mounted) return;

    final auth = context.read<AuthProvider>();
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;
    final fullName = InputValidators.normalizeWhitespace(_nameController.text);

    final bool ok;
    if (_isSyncMode) {
      ok = await auth.linkOrCreateAccount(
        email: email,
        password: password,
        displayName: fullName,
      );
    } else {
      ok = await auth.signInWithEmail(email: email, password: password);
    }

    if (!mounted) return;
    if (!ok) {
      if (auth.errorMessage == AppStrings.authErrNetwork) {
        context.read<NetworkProvider>().markOffline();
        await showNoInternetDialog(context, allowContinueOffline: false);
      }
      return;
    }

    final message = _isSyncMode
        ? 'Your data is now synced with $email'
        : 'Signed in as $email';

    if (widget.allowGuestContinue) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    } else {
      Navigator.of(context).pop(true);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _continueAsGuest() async {
    FocusScope.of(context).unfocus();
    if (!await ensureInternetConnection(context)) return;
    if (!mounted) return;

    final auth = context.read<AuthProvider>();
    final ok = await auth.continueAsGuest();
    if (!mounted) return;
    if (!ok) {
      if (auth.errorMessage == AppStrings.authErrNetwork) {
        context.read<NetworkProvider>().markOffline();
        await showNoInternetDialog(context, allowContinueOffline: false);
      }
      return;
    }

    Navigator.of(context).pushReplacementNamed(AppRoutes.home);
  }

  Future<void> _handleForgotPassword() async {
    final emailError = InputValidators.validateEmail(_emailController.text);
    if (emailError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enter your email first: $emailError')),
      );
      return;
    }
    if (!await ensureInternetConnection(context)) return;
    if (!mounted) return;

    final email = _emailController.text.trim().toLowerCase();
    final auth = context.read<AuthProvider>();
    final ok = await auth.sendPasswordReset(email);
    if (!mounted) return;
    if (!ok && auth.errorMessage == AppStrings.authErrNetwork) {
      context.read<NetworkProvider>().markOffline();
      await showNoInternetDialog(context, allowContinueOffline: false);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Password reset link sent to $email'
              : (auth.errorMessage ?? AppStrings.couldNotSendResetEmail),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final network = context.watch<NetworkProvider>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final fColors = context.financialColors;
    final isWide = Responsive.of(context) == ScreenSizeClass.expanded;
    final isGuestLinking = auth.isSignedIn && auth.isAnonymous;

    if (network.shouldAutoPromptOffline) {
      network.markOfflinePromptHandled();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          showNoInternetDialog(context, allowContinueOffline: true);
        }
      });
    }

    final syncTitle = isGuestLinking
        ? AppStrings.syncGuestTitle
        : (_isSyncMode
            ? AppStrings.createCloudAccount
            : AppStrings.welcomeBack);
    final syncSubtitle = isGuestLinking
        ? AppStrings.syncGuestSubtitle
        : (_isSyncMode
            ? AppStrings.createAccountSubtitle
            : AppStrings.signInSubtitle);

    final formCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<AuthScreenMode>(
                segments: [
                  const ButtonSegment(
                    value: AuthScreenMode.signIn,
                    label: Text(AppStrings.signIn),
                    icon: Icon(Icons.login_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: AuthScreenMode.syncWithEmail,
                    label: Text(
                      isGuestLinking
                          ? AppStrings.syncEmail
                          : AppStrings.createAccount,
                    ),
                    icon: const Icon(Icons.cloud_sync_rounded, size: 18),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: auth.isBusy
                    ? null
                    : (selection) => _switchMode(selection.first),
              ),
              const SizedBox(height: 22),
              Text(
                syncTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                syncSubtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (isGuestLinking && _isSyncMode) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: fColors.incomeContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 20,
                        color: fColors.income,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppStrings.guestLinkPreservedNotice,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (auth.errorMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 20,
                        color: colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          auth.errorMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              if (_isSyncMode) ...[
                TextFormField(
                  controller: _nameController,
                  enabled: !auth.isBusy,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  maxLength: 60,
                  decoration: const InputDecoration(
                    labelText: AppStrings.fullNameLabel,
                    hintText: AppStrings.fullNameHint,
                    prefixIcon: Icon(Icons.person_outline_rounded),
                    counterText: '',
                  ),
                  validator: InputValidators.validateFullName,
                ),
                const SizedBox(height: 16),
              ],
              AutofillGroup(
                child: Column(
                  children: [
                    TextFormField(
                      controller: _emailController,
                      enabled: !auth.isBusy,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      inputFormatters: [NoWhitespaceFormatter()],
                      decoration: const InputDecoration(
                        labelText: AppStrings.emailLabel,
                        hintText: AppStrings.emailHint,
                        helperText: AppStrings.emailHelper,
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: InputValidators.validateEmail,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      enabled: !auth.isBusy,
                      obscureText: _obscurePassword,
                      textInputAction: _isSyncMode
                          ? TextInputAction.next
                          : TextInputAction.done,
                      autofillHints: [
                        _isSyncMode
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      inputFormatters: [NoWhitespaceFormatter()],
                      onFieldSubmitted: (_) {
                        if (!_isSyncMode) _submit();
                      },
                      decoration: InputDecoration(
                        labelText: AppStrings.passwordLabel,
                        hintText: _isSyncMode
                            ? AppStrings.passwordHintSignUp
                            : AppStrings.passwordHintSignIn,
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? AppStrings.showPasswordTooltip
                              : AppStrings.hidePasswordTooltip,
                          onPressed: () {
                            setState(
                                () => _obscurePassword = !_obscurePassword);
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) => InputValidators.validatePassword(
                        value,
                        enforceStrongFormat: _isSyncMode,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isSyncMode) ...[
                const SizedBox(height: 10),
                _PasswordFormatChecklist(password: _passwordValue),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmPasswordController,
                  enabled: !auth.isBusy,
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [NoWhitespaceFormatter()],
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: AppStrings.confirmPasswordLabel,
                    hintText: AppStrings.confirmPasswordHint,
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    suffixIcon: IconButton(
                      tooltip: _obscureConfirm
                          ? AppStrings.showPasswordTooltip
                          : AppStrings.hidePasswordTooltip,
                      onPressed: () {
                        setState(() => _obscureConfirm = !_obscureConfirm);
                      },
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) => InputValidators.validateConfirmPassword(
                    value,
                    _passwordController.text,
                  ),
                ),
              ] else ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: auth.isBusy ? null : _handleForgotPassword,
                    child: const Text(AppStrings.forgotPassword),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: auth.isBusy ? null : _submit,
                icon: auth.isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        _isSyncMode
                            ? Icons.cloud_upload_rounded
                            : Icons.login_rounded,
                      ),
                label: Text(
                  _isSyncMode
                      ? (isGuestLinking
                          ? AppStrings.linkAndSyncButton
                          : AppStrings.createAccountAndSyncButton)
                      : AppStrings.signInAndSyncButton,
                ),
              ),
              if (widget.allowGuestContinue) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        AppStrings.orDivider,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: auth.isBusy ? null : _continueAsGuest,
                  icon: const Icon(Icons.person_outline_rounded),
                  label: const Text(AppStrings.continueAsGuest),
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.guestSyncFootnote,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    final brandOverview = Column(
      crossAxisAlignment:
          isWide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        const BudgetlyLogo(size: 64),
        const SizedBox(height: 16),
        Text(
          AppStrings.appName,
          textAlign: isWide ? TextAlign.start : TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.authEmailSummary,
          textAlign: isWide ? TextAlign.start : TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        if (isWide) ...[
          const SizedBox(height: 24),
          const _FeatureRow(
            icon: Icons.cloud_sync_rounded,
            title: AppStrings.featureCloudTitle,
            subtitle: AppStrings.featureCloudSubtitle,
          ),
          const SizedBox(height: 14),
          const _FeatureRow(
            icon: Icons.pie_chart_outline_rounded,
            title: AppStrings.featureAnalyticsTitle,
            subtitle: AppStrings.featureAnalyticsSubtitle,
          ),
          const SizedBox(height: 14),
          const _FeatureRow(
            icon: Icons.security_rounded,
            title: AppStrings.featurePrivacyTitle,
            subtitle: AppStrings.featurePrivacySubtitle,
          ),
        ],
      ],
    );

    return Scaffold(
      appBar: widget.allowGuestContinue
          ? null
          : AppBar(
              title: Text(
                isGuestLinking
                    ? AppStrings.authAppBarGuest
                    : AppStrings.authAppBarAccount,
              ),
            ),
      body: Column(
        children: [
          const OfflineStatusBanner(),
          Expanded(
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (constraints.maxHeight - 40)
                            .clamp(0, double.infinity),
                      ),
                      child: ResponsiveContentContainer(
                        maxWidth: isWide ? 980 : 480,
                        child: Center(
                          child: isWide
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(flex: 5, child: brandOverview),
                                    const SizedBox(width: 36),
                                    Expanded(flex: 6, child: formCard),
                                  ],
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (widget.allowGuestContinue) ...[
                                      brandOverview,
                                      const SizedBox(height: 22),
                                    ],
                                    formCard,
                                  ],
                                ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordFormatChecklist extends StatelessWidget {
  const _PasswordFormatChecklist({required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fColors = context.financialColors;
    final strength = InputValidators.passwordStrength(password);

    final rules = [
      (AppStrings.passwordRuleChars, InputValidators.hasMinLength(password)),
      (AppStrings.passwordRuleLetter, InputValidators.hasLetter(password)),
      (AppStrings.passwordRuleNumber, InputValidators.hasDigit(password)),
      (
        AppStrings.passwordRuleNoSpaces,
        password.isEmpty || InputValidators.hasNoSpaces(password)
      ),
    ];

    final Color barColor;
    final String strengthLabel;
    if (strength >= 0.75) {
      barColor = fColors.income;
      strengthLabel = AppStrings.passwordStrengthStrong;
    } else if (strength >= 0.45) {
      barColor = fColors.warning;
      strengthLabel = AppStrings.passwordStrengthFair;
    } else {
      barColor = fColors.expense;
      strengthLabel = password.isEmpty
          ? AppStrings.passwordStrengthRequired
          : AppStrings.passwordStrengthWeak;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: password.isEmpty ? 0 : strength,
                  minHeight: 5,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              strengthLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: password.isEmpty
                    ? theme.colorScheme.onSurfaceVariant
                    : barColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: rules.map((rule) {
            final met = rule.$2;
            final color = met
                ? fColors.income
                : theme.colorScheme.onSurfaceVariant;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  met
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 14,
                  color: color,
                ),
                const SizedBox(width: 4),
                Text(
                  rule.$1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: met ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 20, color: colorScheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
