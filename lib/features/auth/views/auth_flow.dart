import 'package:flutter/foundation.dart' show kIsWeb;

import '../../../core/constants/app_preferences.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/account_header.dart';
import '../../../core/widgets/ios_widgets.dart';
import '../../../core/constants/app_theme.dart' show iosRoute;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../dashboard/views/main_shell.dart';
import '../viewmodel/auth_viewmodel.dart';
import '../../report_submission/viewmodel/report_viewmodel.dart';
import '../repository/auth_repository.dart';

bool _wideWeb(BuildContext context) =>
    kIsWeb && MediaQuery.sizeOf(context).width >= 1024;

AppBar _authBar(BuildContext context, {Widget? title}) => AppBar(
  title: title,
  forceMaterialTransparency: _wideWeb(context),
  actions: const [_AccountActions()],
);

class _AccountActions extends StatelessWidget {
  const _AccountActions();

  static const _flags = {'en': '🇬🇧', 'ms': '🇲🇾', 'zh': '🇨🇳'};

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<AppPreferences?>();
    if (preferences == null) return const SizedBox.shrink();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: tr(context, dark ? 'Light' : 'Dark'),
          icon: Icon(
            dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          ),
          onPressed: () =>
              preferences.setTheme(dark ? ThemeMode.light : ThemeMode.dark),
        ),
        PopupMenuButton<String>(
          tooltip: tr(context, 'Language'),
          initialValue: preferences.locale.languageCode,
          onSelected: preferences.setLanguage,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              _flags[preferences.locale.languageCode] ?? _flags['en']!,
              style: const TextStyle(fontSize: 22),
            ),
          ),
          itemBuilder: (_) => [
            for (final item in AppPreferences.languages.entries)
              PopupMenuItem(
                value: item.key,
                child: Text('${_flags[item.key]}  ${item.value}'),
              ),
          ],
        ),
      ],
    );
  }
}

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _busy = false;
  String? _message;

  Future<void> _run(Future<void> Function(AuthViewModel) action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action(context.read<AuthViewModel>());
    } on AuthException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } catch (_) {
      if (mounted)
        setState(() => _message = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Tr('Verify email'),
      actions: const [_AccountActions()],
    ),
    body: AnimatedAmbientBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              children: [
                const AccountHeader(),
                const SizedBox(height: 24),
                const Tr(
                  'Open the verification link in your email, then return here. Check your spam folder or resend the email if needed.',
                  textAlign: TextAlign.center,
                ),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Tr(_message!, textAlign: TextAlign.center),
                  ),
                const SizedBox(height: 16),
                CustomButton(
                  label: 'I verified my email',
                  isLoading: _busy,
                  onPressed: () => _run((auth) async {
                    await auth.confirmEmailVerification();
                    if (!mounted) return;
                    context.read<ReportViewModel>().onLogin(
                      auth.currentUser!.id,
                    );
                    Navigator.of(context).pushAndRemoveUntil(
                      iosRoute(const MainShell()),
                      (_) => false,
                    );
                  }),
                ),
                IosTextButton(
                  onPressed: _busy
                      ? null
                      : () => _run((auth) async {
                          await auth.resendVerificationEmail();
                          if (mounted)
                            setState(
                              () => _message = 'Verification email sent.',
                            );
                        }),
                  child: const Tr('Resend verification email'),
                ),
                IosTextButton(
                  onPressed: _busy
                      ? null
                      : () => _run((auth) async {
                          await auth.logout();
                          if (mounted)
                            Navigator.of(context).pushAndRemoveUntil(
                              iosRoute(const LoginScreen()),
                              (_) => false,
                            );
                        }),
                  child: const Tr('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final vm = context.read<AuthViewModel>();
    final success = await vm.login(
      _emailController.text,
      _passwordController.text,
    );

    if (!mounted) return;
    if (vm.verificationPending) {
      Navigator.of(
        context,
      ).pushAndRemoveUntil(iosRoute(const VerifyEmailScreen()), (_) => false);
      return;
    }
    if (success) {
      context.read<ReportViewModel>().onLogin(vm.currentUser!.id);
      Navigator.of(context).pushReplacement(iosRoute(const MainShell()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();

    return Scaffold(
      extendBodyBehindAppBar: _wideWeb(context),
      appBar: _authBar(context),
      body: AnimatedAmbientBackground(
        tint: AmbientTint.login,
        child: SafeArea(
          top: !_wideWeb(context),
          child: _AuthLayout(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (MediaQuery.sizeOf(context).width < 1024)
                        const AccountHeader()
                      else
                        Tr(
                          'Login',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      const SizedBox(height: 28),
                      CustomTextField(
                        label: 'Email',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: Icons.email_outlined,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Enter your email';
                          }
                          if (!v.contains('@')) return 'Enter a valid email';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        label: 'Password',
                        controller: _passwordController,
                        obscureText: true,
                        prefixIcon: Icons.lock_outline,
                        validator: (v) => v == null || v.isEmpty
                            ? 'Enter your password'
                            : null,
                      ),
                      if (vm.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          tr(context, vm.errorMessage!),
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ],
                      const SizedBox(height: 24),
                      CustomButton(
                        label: 'Login',
                        isLoading: vm.isLoading,
                        onPressed: _submit,
                      ),
                      IosTextButton(
                        onPressed: vm.isLoading
                            ? null
                            : () {
                                Navigator.of(context).push(
                                  iosRoute(
                                    PasswordResetScreen(
                                      initialEmail: _emailController.text
                                          .trim(),
                                    ),
                                  ),
                                );
                              },
                        child: const Tr('Forgot password?'),
                      ),
                      const SizedBox(height: 8),
                      IosTextButton(
                        onPressed: () {
                          context.read<AuthViewModel>().clearError();
                          Navigator.of(context)
                              .push(iosRoute(const RegisterScreen()));
                        },
                        child: const Tr("Don't have an account? Register"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final vm = context.read<AuthViewModel>();
    final success = await vm.register(
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;
    if (vm.verificationPending) {
      Navigator.of(
        context,
      ).pushAndRemoveUntil(iosRoute(const VerifyEmailScreen()), (_) => false);
      return;
    }
    if (success) {
      context.read<ReportViewModel>().onLogin(vm.currentUser!.id);
      // Clear the whole stack (login + register) and go to the dashboard
      Navigator.of(context)
          .pushAndRemoveUntil(iosRoute(const MainShell()), (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();

    return Scaffold(
      extendBodyBehindAppBar: _wideWeb(context),
      appBar: _authBar(context, title: const Tr('Create Account')),
      body: AnimatedAmbientBackground(
        tint: AmbientTint.register,
        fromTint: AmbientTint.login,
        child: SafeArea(
          top: !_wideWeb(context),
          child: _AuthLayout(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (MediaQuery.sizeOf(context).width < 1024)
                        const AccountHeader()
                      else
                        Tr(
                          'Create Account',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      const SizedBox(height: 24),
                      CustomTextField(
                        validateWhileEditing: true,
                        label: 'Username',
                        controller: _nameController,
                        prefixIcon: Icons.person_outline,
                        validator: (v) {
                          final length = (v ?? '').trim().length;
                          return length < 2 || length > 50
                              ? 'Use 2 to 50 characters.'
                              : null;
                        },
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        validateWhileEditing: true,
                        label: 'Email',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: Icons.email_outlined,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty)
                            return 'Enter your email';
                          final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(v.trim());
                          if (!ok) return 'Enter a valid email';
                          final domain = v.trim().split('@').last.toLowerCase();
                          const allowed = {
                            'gmail.com',
                            'outlook.com',
                            'hotmail.com',
                            'live.com',
                            'yahoo.com',
                            'yahoo.com.my',
                            'ymail.com',
                            'icloud.com',
                            'me.com',
                          };
                          return allowed.contains(domain)
                              ? null
                              : 'Use Gmail, Outlook, Hotmail, Live, Yahoo, Ymail, iCloud, or Me.';
                        },
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        validateWhileEditing: true,
                        label: 'Password',
                        controller: _passwordController,
                        obscureText: true,
                        prefixIcon: Icons.lock_outline,
                        validator: (v) => AuthViewModel.passwordError(v ?? ''),
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        validateWhileEditing: true,
                        label: 'Confirm password',
                        controller: _confirmController,
                        obscureText: true,
                        prefixIcon: Icons.lock_outline,
                        validator: (v) {
                          if (v == null || v.isEmpty)
                            return 'Confirm your password';
                          return v != _passwordController.text
                              ? 'Passwords do not match'
                              : null;
                        },
                      ),
                      if (vm.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          tr(context, vm.errorMessage!),
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ],
                      const SizedBox(height: 24),
                      CustomButton(
                        label: 'Register',
                        isLoading: vm.isLoading,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({
    super.key,
    this.initialEmail = '',
    this.fromTint = AmbientTint.login,
  });

  final AmbientTint fromTint;

  final String initialEmail;

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || !_formKey.currentState!.validate()) return;
    final auth = context.read<AuthViewModel>();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await auth.sendPasswordReset(_email.text.trim());
      if (mounted) setState(() => _sent = true);
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not request a reset. Try again.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: _wideWeb(context),
      appBar: _authBar(context, title: const Tr('Reset password')),
      body: AnimatedAmbientBackground(
        tint: AmbientTint.reset,
        fromTint: widget.fromTint,
        child: SafeArea(
          top: !_wideWeb(context),
          child: _AuthLayout(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (MediaQuery.sizeOf(context).width < 1024)
                        const AccountHeader()
                      else
                        Tr(
                          'Reset password',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      const SizedBox(height: 24),
                      if (_sent) ...[
                        const Tr(
                          'If an account exists for that email, a password reset link will arrive shortly.',
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Tr('Done'),
                        ),
                      ] else ...[
                        CustomTextField(
                          label: 'Account email',
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                    .hasMatch(email)
                                ? null
                                : 'Enter a valid email address';
                          },
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              tr(context, _error!),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        CustomButton(
                          label: 'Send reset link',
                          isLoading: _sending,
                          onPressed: _send,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthLayout extends StatelessWidget {
  const _AuthLayout({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < 1024) return Center(child: child);
    final theme = Theme.of(context);
    // Extend the background under the toolbar while keeping both columns clear of its controls.
    final inset = EdgeInsets.only(top: MediaQuery.paddingOf(context).top);
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: Container(
            padding: inset,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 1.1,
                colors: [
                  theme.colorScheme.primaryContainer.withValues(alpha: .55),
                  Colors.transparent,
                ],
              ),
            ),
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(44),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const HealthEmblem(size: 160),
                    const SizedBox(height: 24),
                    Text(
                      'What The Health',
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Tr(
                      'Track local outbreaks, report symptoms and follow your review status.',
                      style: theme.textTheme.titleLarge?.copyWith(
                        height: 1.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 6,
          child: Padding(
            padding: inset,
            child: Center(
              child: Card(
                child: Padding(padding: const EdgeInsets.all(18), child: child),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
