import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:my_app/bottomnavigationbar.dart';
import 'package:my_app/provider/authprovider.dart';
import 'package:provider/provider.dart';
import 'package:my_app/login_screen.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => authprovider(),
      child: (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
          ? const CupertinoApp(
              debugShowCheckedModeBanner: false,
              title: 'FLASH USDT',
              home: AuthGate(),
            )
          : MaterialApp(
              title: 'FLASH USDT',
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
                useMaterial3: true,
                fontFamily: 'Poppins',
              ),
              home: const AuthGate(),
            ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      await context
          .read<authprovider>()
          .restoreSession()
          .timeout(const Duration(seconds: 12));
    } catch (error, stackTrace) {
      debugPrint('Session restore failed; showing sign-in screen: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return context.watch<authprovider>().token == null
        ? LoginScreen()
        : HomePage();
  }
}
