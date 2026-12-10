import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/feedback.dart';

/// Login and student registration on one screen, plus "Forgot password".
///
/// Only temporary form state (text, which mode is shown) lives here. The
/// actual sign-in work and the loading flag live in [AuthProvider].
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _isRegistering = false;
  bool _obscurePassword = true;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _toggleMode() {
    // Keep the typed email; clear only what belongs to the other mode.
    setState(() {
      _isRegistering = !_isRegistering;
      _confirmController.clear();
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    final auth = context.read<AuthProvider>();

    final error = _isRegistering
        ? await auth.register(
            fullName: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
          )
        : await auth.login(_emailController.text, _passwordController.text);

    if (!mounted) return;
    setState(() => _submitting = false);

    if (error != null) {
      AppFeedback.error(context, error);
    }
    // On success AuthGate swaps this screen for the dashboard automatically.
  }

  Future<void> _forgotPassword() async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _ResetPasswordDialog(initialEmail: _emailController.text),
    );

    if (email == null || !mounted) return;

    final error = await context.read<AuthProvider>().sendPasswordReset(email);
    if (!mounted) return;

    if (error == null) {
      AppFeedback.success(
        context,
        'If an account exists for $email, a reset link has been sent.',
      );
    } else {
      AppFeedback.error(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        size: 64,
                        color: AppTheme.seed,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        AppTheme.appName,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isRegistering
                            ? 'Create a student account to report campus incidents.'
                            : 'Sign in to report or manage campus incidents.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 28),
                      if (_isRegistering) ...[
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          decoration: AppTheme.input(
                            label: 'Full name',
                            icon: Icons.person_outline,
                          ),
                          validator: Validators.fullName,
                        ),
                        const SizedBox(height: AppTheme.gap),
                      ],
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.email],
                        decoration: AppTheme.input(
                          label: 'Email address',
                          icon: Icons.email_outlined,
                          helper: _isRegistering
                              ? 'Must be your @${Validators.aluDomain} address.'
                              : null,
                        ),
                        validator: _isRegistering
                            ? Validators.aluStudentEmail
                            : Validators.email,
                      ),
                      const SizedBox(height: AppTheme.gap),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: _isRegistering
                            ? TextInputAction.next
                            : TextInputAction.done,
                        autofillHints: [
                          _isRegistering
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        onFieldSubmitted: (_) {
                          if (!_isRegistering) _submit();
                        },
                        decoration: AppTheme.input(
                          label: 'Password',
                          icon: Icons.lock_outline,
                          helper: _isRegistering
                              ? 'At least 8 characters, with a letter and a number.'
                              : null,
                          suffix: IconButton(
                            tooltip: _obscurePassword
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: _isRegistering
                            ? Validators.newPassword
                            : Validators.loginPassword,
                      ),
                      if (_isRegistering) ...[
                        const SizedBox(height: AppTheme.gap),
                        TextFormField(
                          controller: _confirmController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: AppTheme.input(
                            label: 'Confirm password',
                            icon: Icons.lock_reset_outlined,
                          ),
                          validator: Validators.confirmPassword(
                            () => _passwordController.text,
                          ),
                        ),
                      ],
                      if (!_isRegistering)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _submitting ? null : _forgotPassword,
                            child: const Text('Forgot password?'),
                          ),
                        )
                      else
                        const SizedBox(height: 20),
                      LoadingButton(
                        label: _isRegistering ? 'Create account' : 'Log in',
                        loadingLabel: _isRegistering
                            ? 'Creating account…'
                            : 'Signing in…',
                        loading: _submitting,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _submitting ? null : _toggleMode,
                        child: Text(
                          _isRegistering
                              ? 'Already have an account? Log in'
                              : "New student? Create an account",
                        ),
                      ),
                      if (!_isRegistering) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Staff accounts are created by campus administration.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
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

/// Owns its own text controller so it is disposed only after the dialog's
/// closing animation has finished.
class _ResetPasswordDialog extends StatefulWidget {
  final String initialEmail;

  const _ResetPasswordDialog({required this.initialEmail});

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialEmail.trim());

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.pop(context, _controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset password'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Enter your account email and we'll send you a link to set a new password.",
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              onFieldSubmitted: (_) => _send(),
              decoration: AppTheme.input(
                label: 'Email address',
                icon: Icons.email_outlined,
              ),
              validator: Validators.email,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: _send,
          child: const Text('Send link'),
        ),
      ],
    );
  }
}
