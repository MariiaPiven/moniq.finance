import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Імпортуємо ваші існуючі файли з правильними назвами
import 'home_screen.dart'; 
import 'savings_screen.dart'; 
import 'analytics_screen.dart';
import 'profile_screen.dart';

class MainNavigation extends StatefulWidget {
  final int userId;
  const MainNavigation({super.key, required this.userId});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  // Ваш HomeScreen залишається першою вкладкою без жодних змін назви
  // 1. Додаємо слово late
  late final List<Widget> _screens = [
    HomeScreen(userId: widget.userId),
    AnalyticsScreen(userId: widget.userId), // Екран 2: Аналітика
    SavingsScreen(                          // Екран 3: Заощадження
      onBackToHome: () {
        setState(() {
          _selectedIndex = 0; // Перемикає на першу вкладку (Гаманець)
        });
      },
      userId: widget.userId,
    ),
    ProfileScreen(userId: widget.userId),             // Екран 4: Профіль
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
        
      
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5)),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF3E4E3A),
          unselectedItemColor: Colors.grey,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_wallet_outlined),
              activeIcon: Icon(Icons.account_balance_wallet),
              label: 'Гаманець',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart),
              label: 'Аналітика',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.savings_outlined),
              activeIcon: Icon(Icons.savings),
              label: 'Заощадження',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Профіль',
            ),
          ],
        ),
      ),
    );
  }
}

class ProfilePlaceholder extends StatelessWidget {
  const ProfilePlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F5E9),
      appBar: AppBar(
        title: Text("Профіль", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.green[900])),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Center(
        child: Text("Тут будуть налаштування профілю", 
          style: GoogleFonts.inter(fontSize: 18, color: Colors.green[700])),
      ),
    );
  }
}