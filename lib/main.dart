import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const S2LPParserApp());
}

class S2LPParserApp extends StatelessWidget {
  const S2LPParserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'S2-LP SPI 패킷 파서',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.grey,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.grey[100],
        cardTheme: CardTheme(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Colors.grey[300]!),
          ),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.grey[800],
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}