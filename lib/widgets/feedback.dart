import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

/// Consistent user feedback helpers used by every screen:
/// green for success, red for errors, neutral for information.
class AppFeedback {
  AppFeedback._();

  static void success(BuildContext context, String message) =>
      _show(context, message, Colors.green.shade700, Icons.check_circle);

  static void error(BuildContext context, String message) =>
      _show(context, message, Colors.red.shade700, Icons.error_outline);

  static void info(BuildContext context, String message) =>
      _show(context, message, Colors.blueGrey.shade700, Icons.info_outline);

  static void _show(
    BuildContext context,
    String message,
    Color color,
    IconData icon,
  ) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: color,
          duration: const Duration(seconds: 4),
          content: Row(
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  /// Yes/no confirmation. Returns true only if the user pressed [confirmLabel].
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    minimumSize: const Size(88, 44),
                  )
                : FilledButton.styleFrom(minimumSize: const Size(88, 44)),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

/// Log-out button used in every app bar. Asks for confirmation, closes any
/// open screens so nothing from the old session stays visible, then signs out.
class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Log out',
      icon: const Icon(Icons.logout),
      onPressed: () async {
        final ok = await AppFeedback.confirm(
          context,
          title: 'Log out?',
          message: 'You will need to sign in again to report or manage incidents.',
          confirmLabel: 'Log out',
        );
        if (!ok || !context.mounted) return;
        // Read the provider before popping: this widget may be disposed after.
        final auth = context.read<AuthProvider>();
        Navigator.of(context).popUntil((route) => route.isFirst);
        await auth.logout();
      },
    );
  }
}
