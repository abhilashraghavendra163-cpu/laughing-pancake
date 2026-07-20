import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/modules/dashboard/screens/dashboard_screen.dart';
import 'package:avm_app/modules/personal_finance/screens/finance_screen.dart';
import 'package:avm_app/modules/rental/screens/rental_screen.dart';
import 'package:avm_app/modules/debts/screens/debts_screen.dart';
import 'package:avm_app/modules/crm/screens/crm_screen.dart';
import 'package:avm_app/modules/tasks/screens/tasks_screen.dart';
import 'package:avm_app/modules/documents/screens/documents_screen.dart';
import 'package:avm_app/modules/settings/screens/settings_screen.dart';
import 'package:avm_app/modules/reminders/screens/reminders_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const DashboardScreen(),
    const FinanceScreen(),
    const RentalScreen(),
    const DebtsScreen(),
    const MoreMenuScreen(), // Leads to CRM, Tasks, Reminders, Documents, Settings
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Finance',
          ),
          NavigationDestination(
            icon: Icon(Icons.home_work_outlined),
            selectedIcon: Icon(Icons.home_work),
            label: 'Rentals',
          ),
          NavigationDestination(
            icon: Icon(Icons.handshake_outlined),
            selectedIcon: Icon(Icons.handshake),
            label: 'Debts',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_outlined),
            selectedIcon: Icon(Icons.menu),
            label: 'More',
          ),
        ],
      ),
    );
  }
}

// Simple Grid Menu for "More" screen, linking other secondary modules
class MoreMenuScreen extends StatelessWidget {
  const MoreMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = [
      {'title': 'Client CRM', 'icon': Icons.people, 'color': Colors.blue, 'screen': const CrmScreen()},
      {'title': 'Task Manager', 'icon': Icons.task_alt, 'color': Colors.orange, 'screen': const TasksScreen()},
      {'title': 'Reminders', 'icon': Icons.alarm, 'color': Colors.red, 'screen': const RemindersScreen()},
      {'title': 'Documents', 'icon': Icons.folder, 'color': Colors.teal, 'screen': const DocumentsScreen()},
      {'title': 'Settings', 'icon': Icons.settings, 'color': Colors.grey, 'screen': const SettingsScreen()},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('AVM APP - MODULES'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.1,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => item['screen'] as Widget),
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: (item['color'] as Color).withOpacity(0.1),
                        child: Icon(item['icon'] as IconData, size: 30, color: item['color'] as Color),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item['title'] as String,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
