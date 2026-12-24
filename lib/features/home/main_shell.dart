import 'package:flutter/material.dart';
import '../chat/chat_screen.dart';
import '../food_log/food_log_screen.dart';
import '../profile/profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final GlobalKey<FoodLogScreenState> _foodLogKey =
  GlobalKey<FoodLogScreenState>();

  @override
  Widget build(BuildContext context) {
    final screens = [
      const ChatScreen(),
      FoodLogScreen(key: _foodLogKey),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFF2ECC71).withValues(alpha: 0.18),
        onDestinationSelected: (i) {
          setState(() => _index = i);
          if (i == 1) {
            // Refresh data log harian tiap kali tab dibuka
            _foodLogKey.currentState?.reload();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble, color: Color(0xFF2ECC71)),
            label: 'Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu, color: Color(0xFF2ECC71)),
            label: 'Log Harian',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: Color(0xFF2ECC71)),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}