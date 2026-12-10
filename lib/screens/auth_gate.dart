import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/feedback.dart';
import 'auth/auth_screen.dart';
import 'staff/staff_home_screen.dart';
import 'student/student_home_screen.dart';

/// Decides which screen to show from the session state held in
/// [AuthProvider]. Because the provider listens to Firebase continuously, the
/// app reacts automatically to login, logout, registration and role changes.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    switch (auth.status) {
      case SessionStatus.initializing:
      case SessionStatus.loadingProfile:
        return const _LoadingScreen();
      case SessionStatus.signedOut:
        return const AuthScreen();
      case SessionStatus.emailNotVerified:
        return _VerifyEmailScreen(email: auth.pendingEmail ?? 'your inbox');
      case SessionStatus.profileProblem:
        return _ProfileProblemScreen(
          message: auth.problem ?? 'There is a problem with your account.',
        );
      case SessionStatus.signedIn:
        final user = auth.user!;
        return user.isStaff
            ? const StaffHomeScreen()
            : const StudentHomeScreen();
    }
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield_outlined, size: 56, color: AppTheme.seed),
            SizedBox(height: 16),
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading your account…'),
          ],
        ),
      ),
    );
  }
}

class _VerifyEmailScreen extends StatelessWidget {
  final String email;

  const _VerifyEmailScreen({required this.email});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.mark_email_unread_outlined,
                    size: 56, color: AppTheme.seed),
                const SizedBox(height: 16),
                const Text(
                  'Verify your email',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  "We sent a verification link to $email. Open it, then come back and press \"I've verified\".",
                  textAlign: TextAlign.center,
                ),
                if (auth.problem != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    auth.problem!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.orange.shade800),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: auth.isBusy ? null : auth.refreshEmailVerification,
                  icon: const Icon(Icons.refresh),
                  label: const Text("I've verified"),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: auth.isBusy
                      ? null
                      : () async {
                          final error = await auth.resendVerificationEmail();
                          if (!context.mounted) return;
                          if (error == null) {
                            AppFeedback.success(context, 'Verification email sent.');
                          } else {
                            AppFeedback.error(context, error);
                          }
                        },
                  child: const Text('Resend email'),
                ),
                TextButton(
                  onPressed: auth.isBusy ? null : auth.logout,
                  child: const Text('Log out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileProblemScreen extends StatelessWidget {
  final String message;

  const _ProfileProblemScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.manage_accounts_outlined,
                    size: 56, color: Colors.orange.shade800),
                const SizedBox(height: 16),
                const Text(
                  'We could not open your account',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: auth.retryProfile,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: auth.logout,
                  child: const Text('Log out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
