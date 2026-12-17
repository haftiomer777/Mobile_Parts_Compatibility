import 'package:flutter/material.dart';
import 'data/app_database.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.instance.database;
  runApp(const PhoneSparesApp());
}

class PhoneSparesApp extends StatelessWidget {
  const PhoneSparesApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Phone Spares',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    builder: (context, child) => Directionality(
      textDirection: TextDirection.rtl,
      child: child ?? const SizedBox.shrink(),
    ),
    home: const HomeScreen(),
  );
}
