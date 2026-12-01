import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'database/database_service.dart';
import 'providers/app_state.dart';
import 'screens/auth_screen.dart';
import 'screens/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseService.instance.database;
  final state = AppState();
  await state.init();
  runApp(ChangeNotifierProvider.value(value: state, child: const HotelApp()));
}

class HotelApp extends StatelessWidget {
  const HotelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BARIGA AFRICA HOTEL',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF123B70),
          primary: const Color(0xFF123B70),
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7FC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF123B70),
          foregroundColor: Colors.white,
        ),
      ),
      home: context.watch<AppState>().currentUser == null
          ? const AuthScreen()
          : const AppShell(),
    );
  }
}
