import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/ios_widgets.dart';
import '../repository/auth_repository.dart';
import '../viewmodel/auth_viewmodel.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _old = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _old.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AuthViewModel>().changePassword(_old.text, _next.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Tr('Password changed.')));
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted)
        setState(() {
          _busy = false;
          _error = e is AuthException
              ? e.message
              : 'Something went wrong. Please try again.';
        });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Tr('Change password')),
    body: AnimatedAmbientBackground(
      tint: AmbientTint.profile,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: IosCard(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _form,

                    onChanged: () {
                      if (_error != null) setState(() => _error = null);
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const HealthSymbol(Icons.lock_outline),
                        const SizedBox(height: 24),
                        CustomTextField(
                          label: 'Old password',
                          controller: _old,
                          obscureText: true,
                          enabled: !_busy,
                          validateWhileEditing: true,
                          validator: (v) => v == null || v.isEmpty
                              ? 'Enter your password'
                              : null,
                        ),
                        const SizedBox(height: 18),
                        CustomTextField(
                          label: 'New password',
                          controller: _next,
                          obscureText: true,
                          enabled: !_busy,
                          validateWhileEditing: true,
                          validator: (v) =>
                              AuthViewModel.passwordError(v ?? ''),
                        ),
                        const SizedBox(height: 18),
                        CustomTextField(
                          label: 'Confirm new password',
                          controller: _confirm,
                          obscureText: true,
                          enabled: !_busy,
                          validateWhileEditing: true,
                          validator: (v) => v == null || v.isEmpty
                              ? 'Confirm your password'
                              : v != _next.text
                              ? 'Passwords do not match'
                              : null,
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Semantics(
                              liveRegion: true,
                              child: Tr(
                                _error!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 22),
                        CustomButton(
                          label: 'Change password',
                          onPressed: _save,
                          isLoading: _busy,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
