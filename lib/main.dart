import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/authorized_screen.dart';
import 'services/auth_storage.dart';
import 'services/auth_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthStorage.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Login',
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: const AuthGate(),
    );
  }
}


class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _loading = true;
  bool _isAuthorized = false;
  String _userId = '';

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final result = await checkAuth();
    if (mounted) {
      setState(() {
        _loading = false;
        _isAuthorized = result.isAuthorized;
        _userId = result.userId ?? '';
      });
    }
  }

  void _onLoginSuccess() {
    setState(() {
      _isAuthorized = true;
      _userId = '';
    });
    _loadUserId();
  }

  Future<void> _loadUserId() async {
    final uid = await AuthStorage.getUserId();
    if (mounted) setState(() => _userId = uid ?? '');
  }

  Future<void> _onLogout() async {
    await AuthStorage.clear();
    if (mounted) {
      setState(() {
        _isAuthorized = false;
        _userId = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: kAccentColor),
        ),
      );
    }
    if (_isAuthorized) {
      return AuthorizedScreen(
        userId: _userId,
        onLogout: _onLogout,
      );
    }
    return LoginScreen(onSuccess: _onLoginSuccess);
  }
}
