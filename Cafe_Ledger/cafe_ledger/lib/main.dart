import 'package:flutter/material.dart';
import 'pages/login_page.dart';
import 'pages/home_page.dart';
import 'services/auth_service.dart';

void main() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  runApp(const CafeLedgerApp());
}

class CafeLedgerApp extends StatelessWidget {
  const CafeLedgerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CafeLedger',
      routes: {
        '/': (_) => const _Gate(),
        '/login': (_) => const LoginPage(),
        '/home': (_) => const HomePage(),
      },
      initialRoute: '/',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF6C4F3D),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();
    if (auth.isLoggedIn) {
      Future.microtask(() => Navigator.of(context).pushReplacementNamed('/home'));
    } else {
      Future.microtask(() => Navigator.of(context).pushReplacementNamed('/login'));
    }
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
