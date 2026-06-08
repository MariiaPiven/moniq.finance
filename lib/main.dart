import 'package:flutter/material.dart';
import 'screens/login_screen.dart'; 
import 'database_helper.dart';

void main() {
  DatabaseHelper.initConnection();
  // Ми прибрали async та Firebase.initializeApp(), щоб уникнути помилок вебу
  runApp(const MyFinanceApp());
}

class MyFinanceApp extends StatelessWidget {
  const MyFinanceApp({super.key});

  @override
  Widget build(BuildContext context) {  
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Гейміфікація Фінансів',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}