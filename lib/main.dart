import 'package:flutter/material.dart';

import 'models/auth_user.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

void main() {
  runApp(const KampusLinkApp());
}

class KampusLinkApp extends StatelessWidget {
  const KampusLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KampüsLink',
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

  void _handleLoginSuccess(AuthUser user) {
    setState(() {
      _currentUser = user;
    });
  }

  void _handleLogout() {
    AuthService.logout();
    setState(() {
      _currentUser = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = _currentUser;
    if (user == null) {
      return LoginScreen(
        onLoginSuccess: _handleLoginSuccess,
      );
    }

    final isClubRep = user.role == 'CLUB_REP';
    final roleLabel = isClubRep ? 'Kulüp Temsilcisi' : 'Öğrenci';

    return Scaffold(
      appBar: AppBar(
        title: Text('KampüsLink - $roleLabel'),
        actions: [
          IconButton(
            onPressed: _handleLogout,
            tooltip: 'Çıkış Yap',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isClubRep ? Icons.groups_outlined : Icons.event_available_outlined,
                size: 56,
              ),
              const SizedBox(height: 16),
              Text(
                'Hoş geldin, ${user.displayName}',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Rol: ${user.role}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Text(
                isClubRep
                    ? 'Kulüp temsilcisi ekranı modülüyle entegre edilecek.'
                    : 'Öğrenci ana ekranı modülüyle entegre edilecek.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}