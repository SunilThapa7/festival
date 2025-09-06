import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:admin/services/auth_service.dart';
import 'package:admin/services/user_service.dart';
import 'package:admin/ui/login_screen.dart';
import 'package:admin/ui/signup_screen.dart';
import 'package:admin/ui/dashboard_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  final supabaseUrl = dotenv.env['SUPABASE_URL'];
  final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'];
  if (supabaseUrl == null || supabaseAnonKey == null) {
    runApp(const _EnvErrorApp());
    return;
  }
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Admin - Nepali Festival Wishes',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal)),
      home: const AuthGate(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        '/dashboard': (context) => const DashboardScreen(),
      },
      debugShowCheckedModeBanner: false,
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _recorded = false;
  @override
  void initState() {
    super.initState();
    AuthService().onAuthStateChange.listen((state) {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = AuthService().currentSession;
    if (session == null) {
      return const LoginScreen();
    }
    if (!_recorded) {
      _recorded = true;
      // Fire and forget; no need to await
      UserService().upsertProfile();
      UserService().recordLoginEvent();
    }
    return const DashboardScreen();
  }
}

class _EnvErrorApp extends StatelessWidget {
  const _EnvErrorApp();
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text('Missing SUPABASE_URL or SUPABASE_ANON_KEY in .env',
                style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
      ),
    );
  }
}
