import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../providers/app_state.dart';
import 'home_screen.dart';
import 'blood_bank_dashboard_screen.dart';
import 'map_screen.dart';
import 'requests_screen.dart';
import 'hospitals_screen.dart';
import 'profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  void _onTabSelected(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final isBloodBank = appState.isBloodBankAccount;

    final List<Widget> screens = [
      isBloodBank
          ? BloodBankDashboardScreen(onSelectTab: _onTabSelected)
          : HomeScreen(onSelectTab: _onTabSelected),
      const MapScreen(),
      const RequestsScreen(),
      const HospitalsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          backgroundColor: Theme.of(context).cardTheme.color,
          indicatorColor: AppTheme.primaryLightRed.withValues(alpha: 0.4),
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
          },
          destinations: [
            NavigationDestination(
              icon: Icon(isBloodBank ? Icons.dashboard_outlined : Icons.home_outlined),
              selectedIcon: Icon(
                isBloodBank ? Icons.dashboard : Icons.home,
                color: AppTheme.primaryRed,
              ),
              label: isBloodBank
                  ? AppStrings.tr(appState.isBangla, 'Bank Hub', 'ব্যাংক হাব')
                  : AppStrings.tr(appState.isBangla, 'Home', 'হোম'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.map_outlined),
              selectedIcon: const Icon(Icons.map, color: AppTheme.primaryRed),
              label: AppStrings.tr(appState.isBangla, 'Map', 'মানচিত্র'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.emergency_outlined),
              selectedIcon: const Icon(Icons.emergency, color: AppTheme.primaryRed),
              label: AppStrings.tr(appState.isBangla, 'Requests', 'অনুরোধ'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.local_hospital_outlined),
              selectedIcon: const Icon(Icons.local_hospital, color: AppTheme.primaryRed),
              label: AppStrings.tr(appState.isBangla, 'Hospitals', 'হাসপাতাল'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person, color: AppTheme.primaryRed),
              label: AppStrings.tr(appState.isBangla, 'Profile', 'প্রোফাইল'),
            ),
          ],
        ),
      ),
    );
  }
}
