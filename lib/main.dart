import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/incident_provider.dart';
import 'screens/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/image_upload_service.dart';
import 'services/incident_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    debugPrint('[CampusCare] Firebase failed to start: $error');
    runApp(const StartupErrorApp());
    return;
  }

  runApp(CampusCareApp(authProvider: AuthProvider(AuthService())));
}

/// Root widget. Registers the services and state objects with Provider so any
/// screen can reach them, and wires the incident list to the session.
class CampusCareApp extends StatefulWidget {
  final AuthProvider authProvider;

  const CampusCareApp({super.key, required this.authProvider});

  @override
  State<CampusCareApp> createState() => _CampusCareAppState();
}

class _CampusCareAppState extends State<CampusCareApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  SessionStatus? _lastStatus;

  @override
  void initState() {
    super.initState();
    widget.authProvider.addListener(_onSessionChanged);
  }

  /// If the session ends for ANY reason (logout, account disabled, token
  /// expired), close every pushed screen so no data from the previous session
  /// remains visible behind the login screen.
  void _onSessionChanged() {
    final status = widget.authProvider.status;
    if (status != _lastStatus && status != SessionStatus.signedIn) {
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
    _lastStatus = status;
  }

  @override
  void dispose() {
    widget.authProvider.removeListener(_onSessionChanged);
    widget.authProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<IncidentService>(create: (_) => IncidentService()),
        Provider<ImageUploadService>(create: (_) => ImageUploadService()),
        ChangeNotifierProvider<AuthProvider>.value(value: widget.authProvider),
        // Rebinds the live incident list whenever the signed-in user changes.
        ChangeNotifierProxyProvider<AuthProvider, IncidentProvider>(
          create: (context) =>
              IncidentProvider(context.read<IncidentService>()),
          update: (_, auth, incidents) => incidents!..bindUser(auth.user),
        ),
      ],
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        debugShowCheckedModeBanner: false,
        title: AppTheme.appName,
        theme: AppTheme.light(),
        home: const AuthGate(),
      ),
    );
  }
}

/// Shown if Firebase cannot start (e.g. misconfiguration), instead of a crash.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off_outlined, size: 56, color: Colors.red),
                SizedBox(height: 16),
                Text(
                  'CampusCare could not start',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'Please check your internet connection and reopen the app.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
