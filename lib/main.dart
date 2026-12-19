import 'package:flutter/material.dart';

import 'models/auth_user.dart';
import 'screens/login_screen.dart';
import 'screens/student_home_screen.dart';
import 'services/auth_service.dart';
import 'screens/club_home_screen.dart';
import 'screens/admin_home_screen.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR', null);
  runApp(const KampusLinkApp());
}

class KampusLinkApp extends StatelessWidget {
  const KampusLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KampusLink',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: const AuthGateScreen(),
    );
  }
}

class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({super.key});

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  AuthUser? _currentUser = AuthService.currentUser;
  bool _isCheckingSession = true;

  @override
  void initState() {
    super.initState();
    _restoreUserSession();
  }

  Future<void> _restoreUserSession() async {
    final restoredUser = await AuthService.restoreSession();

    if (!mounted) return;

    setState(() {
      _currentUser = restoredUser;
      _isCheckingSession = false;
    });
  }

  void _handleLoginSuccess(AuthUser user) {
    setState(() {
      _currentUser = user;
    });
  }

  Future<void> _handleLogout() async {
    await AuthService.logout();

    if (!mounted) return;

    setState(() {
      _currentUser = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingSession) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = _currentUser;

    if (user == null) {
      return LoginScreen(onLoginSuccess: _handleLoginSuccess);
    }

    if (user.isStudent) {
      return StudentHomeScreen(
        authToken: AuthService.accessToken,
        userDisplayName: user.displayName,
        universityName: user.universityName,
        currentUser: user,
        onLogout: _handleLogout,
      );
    }
    if (user.isClubRepresentative) {
      return ClubHomeScreen(
        authToken: AuthService.accessToken,
        userDisplayName: user.displayName,
        universityName: user.universityName,
        onLogout: _handleLogout,
      );
    }
    if (user.isAdmin) {
      return AdminHomeScreen(
        authToken: AuthService.accessToken,
        userDisplayName: user.displayName,
        onLogout: _handleLogout,
      );
    }

    return const Scaffold(body: Center(child: Text('Unsupported user role')));
  }
}
