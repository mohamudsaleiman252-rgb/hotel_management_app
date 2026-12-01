import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import 'module_screens.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;
  final pages = const [
    DashboardScreen(),
    RoomsScreen(),
    CustomersScreen(),
    CheckInScreen(),
    CheckOutScreen(),
    PaymentsScreen(),
    ReportsScreen(),
    SettingsScreen(),
  ];
  final titles = const [
    'Dashboard',
    'Rooms',
    'Customers',
    'Check-in',
    'Check-out',
    'Payments',
    'Reports',
    'Settings',
  ];
  final icons = const [
    Icons.dashboard_rounded,
    Icons.bed_rounded,
    Icons.people_rounded,
    Icons.login_rounded,
    Icons.logout_rounded,
    Icons.payments_rounded,
    Icons.bar_chart_rounded,
    Icons.settings_rounded,
  ];

  void selectIndex(int value) {
    setState(() => index = value);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 900;
    final compact = MediaQuery.of(context).size.width < 600;
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[index]),
        actions: [
          IconButton(
            onPressed: () => context.read<AppState>().refresh(),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: compact ? _drawer(context) : null,
      body: Row(
        children: [
          if (wide) _navigationRail(),
          Expanded(
            child: IndexedStack(index: index, children: pages),
          ),
        ],
      ),
      bottomNavigationBar: compact
          ? NavigationBar(
              selectedIndex: index > 4 ? 5 : index,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard),
                  label: 'Home',
                ),
                NavigationDestination(icon: Icon(Icons.bed), label: 'Rooms'),
                NavigationDestination(
                  icon: Icon(Icons.people),
                  label: 'Customers',
                ),
                NavigationDestination(
                  icon: Icon(Icons.login),
                  label: 'Check-in',
                ),
                NavigationDestination(icon: Icon(Icons.logout), label: 'Out'),
                NavigationDestination(
                  icon: Icon(Icons.more_horiz),
                  label: 'More',
                ),
              ],
              onDestinationSelected: (i) {
                setState(() => index = i == 5 ? 5 : i);
              },
            )
          : null,
    );
  }

  Widget _navigationRail() => Container(
    width: 220,
    color: Colors.white,
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const ListTile(
            leading: Icon(Icons.apartment, color: Color(0xFF123B70), size: 38),
            title: Text(
              'BARIGA AFRICA HOTEL',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(),
          for (int i = 0; i < titles.length; i++)
            ListTile(
              selected: i == index,
              selectedTileColor: const Color(0xFFEAF1FB),
              leading: Icon(
                icons[i],
                color: i == index ? const Color(0xFF123B70) : null,
              ),
              title: Text(titles[i]),
              onTap: () => setState(() => index = i),
            ),
        ],
      ),
    ),
  );

  Widget _drawer(BuildContext context) => Drawer(
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const ListTile(
            leading: Icon(Icons.apartment, color: Color(0xFF123B70)),
            title: Text(
              'BARIGA AFRICA HOTEL',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(),
          for (int i = 0; i < titles.length; i++)
            ListTile(
              selected: i == index,
              leading: Icon(icons[i]),
              title: Text(titles[i]),
              onTap: () {
                setState(() => index = i);
                Navigator.pop(context);
              },
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout'),
            onTap: () => context.read<AppState>().logout(),
          ),
        ],
      ),
    ),
  );
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.stats;
    final cards = [
      (
        'Total Rooms',
        '${s['total_rooms'] ?? 0}',
        Icons.meeting_room_rounded,
        const Color(0xFF2563EB),
      ),
      (
        'Available',
        '${s['available_rooms'] ?? 0}',
        Icons.check_circle_rounded,
        const Color(0xFF16A34A),
      ),
      (
        'Occupied',
        '${s['occupied_rooms'] ?? 0}',
        Icons.hotel_rounded,
        const Color(0xFFEA580C),
      ),
      (
        'Customers',
        '${s['total_customers'] ?? 0}',
        Icons.people_alt_rounded,
        const Color(0xFF7C3AED),
      ),
      (
        'Today Check-ins',
        '${s['checkins'] ?? 0}',
        Icons.login_rounded,
        const Color(0xFF0891B2),
      ),
      (
        'Today Check-outs',
        '${s['checkouts'] ?? 0}',
        Icons.logout_rounded,
        const Color(0xFFDB2777),
      ),
      (
        'Revenue',
        '\$${((s['revenue'] ?? 0) as num).toStringAsFixed(2)}',
        Icons.attach_money_rounded,
        const Color(0xFFCA8A04),
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Welcome back, ${state.currentUser?['full_name'] ?? 'Manager'}',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF123B70),
          ),
        ),
        const SizedBox(height: 4),
        const Text('Here is your hotel performance today.'),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (_, c) {
            final cols = c.maxWidth > 1100
                ? 4
                : c.maxWidth > 600
                ? 3
                : 2;
            return GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: cols,
              childAspectRatio: cols == 2 ? 1.35 : 1.55,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                for (final c in cards) _statCard(c.$1, c.$2, c.$3, c.$4),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _quick(
              context,
              'Manage Rooms',
              Icons.bed_rounded,
              () => _openModule(context, 1),
            ),
            _quick(
              context,
              'New Check-in',
              Icons.login_rounded,
              () => _openModule(context, 3),
            ),
            _quick(
              context,
              'Check-out',
              Icons.logout_rounded,
              () => _openModule(context, 4),
            ),
            _quick(
              context,
              'Add Payment',
              Icons.payments_rounded,
              () => _openModule(context, 5),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Occupancy overview',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: ((s['total_rooms'] ?? 0) == 0
                      ? 0
                      : ((s['occupied_rooms'] ?? 0) as num) /
                            ((s['total_rooms'] ?? 1) as num)),
                  minHeight: 12,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: 8),
                Text(
                  '${s['occupied_rooms'] ?? 0} of ${s['total_rooms'] ?? 0} rooms occupied',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) =>
      Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: .12),
                foregroundColor: color,
                child: Icon(icon),
              ),
              const Spacer(),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(title, style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ),
      );
  Widget _quick(
    BuildContext context,
    String label,
    IconData icon,
    VoidCallback action,
  ) => FilledButton.icon(
    onPressed: action,
    icon: Icon(icon),
    label: Text(label),
    style: FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
  void _openModule(BuildContext context, int i) {
    final shell = context.findAncestorStateOfType<_AppShellState>();
    shell?.selectIndex(i);
  }
}
