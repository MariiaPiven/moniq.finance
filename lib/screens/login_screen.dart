import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'main_navigation.dart';
import '../database_helper.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  
  bool _isLoading = false; 

  // Спільна функція для обох кнопок (isLogin = true для входу, false для реєстрації)
  void _handleAuth(bool isLogin) async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Будь ласка, введіть E-mail та Password!')),
      );
      return;
    }

    setState(() {
      _isLoading = true; 
    });

    int? userId;
    
    // Перевіряємо, що саме натиснули
    try {
      if (isLogin) {
        userId = await DatabaseHelper.loginUser(email, password);
      } else {
        userId = await DatabaseHelper.registerUser(email, password);
      }
    } catch (e) {
      userId = null;
    }

    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    if (userId != null) {
      if (isLogin) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => MainNavigation(userId: userId!)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Реєстрація успішна! Тепер натисніть "Увійти".')),
        );
      }
    } else {
      String errorMsg = isLogin
          ? 'Помилка! Перевірте дані або зареєструйтесь.'
          : 'Помилка реєстрації! Можливо, така пошта вже є.';

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMsg)));
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE8F5E9), Color(0xFFA5D6A7), Color(0xFF81C784)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text("Welcome to..", style: TextStyle(fontSize: 24)),
              Text(
                "Moniq",
                style: GoogleFonts.greatVibes(
                  fontSize: 72,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF3E4E3A),
                  letterSpacing: 2.0,
                ),
              ),
              const SizedBox(height: 50),
              
              TextField(
                controller: _emailController, 
                decoration: const InputDecoration(
                  labelText: 'E-mail',
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.black54)),
                ),
              ),
              const SizedBox(height: 20),
              
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.black54)),
                ),
              ),
              const SizedBox(height: 60),
              
              // Блок з кнопками
              _isLoading
                  ? const CircularProgressIndicator(color: Color(0xFF3E4E3A)) 
                  : Column(
                      children: [
                        // Кнопка 1: Увійти
                        ElevatedButton(
                          onPressed: () => _handleAuth(true), // Передаємо true
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6B8E61),
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 50), // Розтягуємо на всю ширину
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          ),
                          child: const Text('Увійти', style: TextStyle(fontSize: 18)),
                        ),
                        const SizedBox(height: 15), // Відступ між кнопками
                        
                        // Кнопка 2: Зареєструватися
                        OutlinedButton(
                          onPressed: () => _handleAuth(false), // Передаємо false
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF3E4E3A), // Темно-зелений текст
                            side: const BorderSide(color: Color(0xFF6B8E61), width: 2), // Обводка
                            minimumSize: const Size(double.infinity, 50), // Розтягуємо на всю ширину
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          ),
                          child: const Text('Зареєструватися', style: TextStyle(fontSize: 18)),
                        ),
                      ],
                    ),
            ],
          ),
        ),
      ),
    );
  }
}