import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  static const Color _pillBg = Color(0xFF0F1C38);
  static const Color _activeColor = Color(0xFFFA932C);
  static const Color _inactiveColor = Color(0xFF8FA3B3);
  static const Color _darkBg = Color(0xFF0F1C38);
  static const Color _lightBg = Color(0xFFF4F7FA);

  void _onTap(int i) {
    setState(() => _index = i);
    if (i == 1) _foodLogKey.currentState?.reload();
  }

  Widget _navItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final isSelected = _index == index;
    final color = isSelected ? _activeColor : _inactiveColor;

    return Expanded(
      child: InkWell(
        onTap: () => _onTap(index),
        borderRadius: BorderRadius.circular(40),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(isSelected ? activeIcon : icon, color: color, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkTab = _index == 1;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
        isDarkTab ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDarkTab ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: isDarkTab ? _darkBg : _lightBg,
        systemNavigationBarIconBrightness:
        isDarkTab ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: isDarkTab ? _darkBg : _lightBg,
        body: IndexedStack(
          index: _index,
          children: [
            const ChatScreen(),
            FoodLogScreen(
              key: _foodLogKey,
              onOpenChat: () => _onTap(0),
              onOpenProfile: () => _onTap(2),
            ),
            const ProfileScreen(),
          ],
        ),
        bottomNavigationBar: ColoredBox(
          color: isDarkTab ? _darkBg : _lightBg,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Container(
                height: 68,
                decoration: BoxDecoration(
                  color: _pillBg,
                  borderRadius: BorderRadius.circular(40),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x550F1C38),
                      blurRadius: 20,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      _navItem(
                        index: 0,
                        icon: Icons.chat_bubble_outline_rounded,
                        activeIcon: Icons.chat_bubble_rounded,
                        label: 'Chat',
                      ),
                      _navItem(
                        index: 1,
                        icon: Icons.pie_chart_outline_rounded,
                        activeIcon: Icons.pie_chart_rounded,
                        label: 'Log Harian',
                      ),
                      _navItem(
                        index: 2,
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: 'Profil',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}