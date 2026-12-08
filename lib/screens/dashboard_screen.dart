import 'package:flutter/material.dart';

import '../models/user.dart';
import '../utils/app_colors.dart';
import 'add_habit_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'insights_screen.dart';
import 'profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.user, this.welcomeMessage});

  final User user;
  final String? welcomeMessage;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  int _refreshSignal = 0;

  @override
  void initState() {
    super.initState();
    final message = widget.welcomeMessage;
    if (message != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(message)));
        }
      });
    }
  }

  void _refreshScreens() => setState(() => _refreshSignal++);

  Future<void> _addHabit() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddHabitScreen(userId: widget.user.id)),
    );
    if (saved == true && mounted) _refreshScreens();
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ProfileScreen(userId: widget.user.id)),
    );
    if (mounted) _refreshScreens();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: IndexedStack(
        index: _selectedIndex,
        children: [
          HomeScreen(
            userId: widget.user.id,
            refreshSignal: _refreshSignal,
            onChanged: _refreshScreens,
            onOpenProfile: _openProfile,
          ),
          InsightsScreen(userId: widget.user.id, refreshSignal: _refreshSignal),
          HistoryScreen(userId: widget.user.id, refreshSignal: _refreshSignal),
        ],
      ),
    ),
    floatingActionButton: _selectedIndex == 0
        ? FloatingActionButton.extended(
            onPressed: _addHabit,
            backgroundColor: AppColors.green,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('New habit'),
          )
        : null,
    bottomNavigationBar: NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: (index) => setState(() => _selectedIndex = index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.insights_outlined),
          selectedIcon: Icon(Icons.insights_rounded),
          label: 'Insights',
        ),
        NavigationDestination(
          icon: Icon(Icons.history_outlined),
          selectedIcon: Icon(Icons.history_rounded),
          label: 'History',
        ),
      ],
    ),
  );
}
