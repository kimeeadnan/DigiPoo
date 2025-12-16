// lib/screen/main/main_navigator.dart

import 'package:flutter/material.dart';
// We need to import all the screens that the navigator will display!
import 'package:digipoo/screen/main/home_page.dart';
import 'package:digipoo/screen/main/history_page.dart';
import 'package:digipoo/screen/main/profile_page.dart';
import 'package:digipoo/screen/main/settings_page.dart';

// ==================== MAIN NAVIGATOR (BOTTOM BAR) ====================
class MainNavigator extends StatefulWidget {
  const MainNavigator({super.key});

  @override
  State<MainNavigator> createState() => _MainNavigatorState();
}

class _MainNavigatorState extends State<MainNavigator> {
  int _currentIndex = 0;

  // The list of pages shown by the NavigationBar
  final List<Widget> _pages = [
    HomePage(),
    HistoryPage(),
    ProfilePage(),
    SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Analyze',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            selectedIcon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
