import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import 'role_destinations.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  int index = 0;
  int screenVersion = 0;

  @override
  Widget build(BuildContext context) {
    final api = ref.watch(apiClientProvider);
    final session = ref.watch(sessionControllerProvider);
    final role = session.roleName;
    final items = destinationsForRole(role: role, api: api);
    final selectedIndex = index.clamp(0, items.length - 1).toInt();
    final selected = items[selectedIndex];
    final platform = role == 'platform_admin';
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final seed = platform ? const Color(0xFF17633A) : const Color(0xFF075E3B);
    final baseTheme = Theme.of(context);
    final roleTheme = baseTheme.copyWith(
      colorScheme: ColorScheme.fromSeed(seedColor: seed),
      scaffoldBackgroundColor: platform ? const Color(0xFFF7F8F7) : const Color(0xFFF3F7F4),
      appBarTheme: baseTheme.appBarTheme.copyWith(
        backgroundColor: platform ? Colors.white : seed,
        foregroundColor: platform ? const Color(0xFF17211A) : Colors.white,
      ),
    );
    final primaryIndices = _primaryIndices(platform, items.length);
    final bottomIndex = primaryIndices.indexOf(selectedIndex);

    return Theme(
      data: roleTheme,
      child: Builder(builder: (context) {
        return Scaffold(
          key: scaffoldKey,
          appBar: AppBar(
            title: Text(selected.label, style: const TextStyle(fontWeight: FontWeight.w700)),
            actions: [
              IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none), tooltip: 'Notifications'),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: platform ? Theme.of(context).colorScheme.primaryContainer : Colors.white24,
                  child: Text(_initials(session.userName), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: platform ? seed : Colors.white)),
                ),
              ),
            ],
          ),
          drawer: wide && platform ? null : _drawer(context, items, selectedIndex, platform, session.userName),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  height: 68,
                  selectedIndex: bottomIndex < 0 ? primaryIndices.length : bottomIndex,
                  onDestinationSelected: (value) {
                    if (value == primaryIndices.length) {
                      scaffoldKey.currentState?.openDrawer();
                    } else {
                      _select(primaryIndices[value]);
                    }
                  },
                  destinations: [
                    for (final itemIndex in primaryIndices)
                      NavigationDestination(icon: Icon(items[itemIndex].icon), label: _shortLabel(items[itemIndex].label)),
                    const NavigationDestination(icon: Icon(Icons.more_horiz), label: 'More'),
                  ],
                ),
          body: Row(children: [
            if (wide)
              NavigationRail(
                extended: MediaQuery.sizeOf(context).width >= 1280,
                backgroundColor: platform ? Colors.white : const Color(0xFFF8FAF8),
                selectedIndex: selectedIndex,
                onDestinationSelected: _select,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Container(width: 42, height: 42, decoration: BoxDecoration(color: seed, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.hotel_class, color: Colors.white)),
                ),
                destinations: [for (final item in items) NavigationRailDestination(icon: Icon(item.icon), label: Text(item.label))],
              ),
            if (wide) const VerticalDivider(width: 1),
            Expanded(
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.only(bottom: 16),
                child: KeyedSubtree(key: ValueKey('${selected.label}-$screenVersion'), child: selected.screen),
              ),
            ),
          ]),
        );
      }),
    );
  }

  Widget _drawer(BuildContext context, List<AppDestination> items, int selected, bool platform, String userName) {
    return NavigationDrawer(
      selectedIndex: selected,
      onDestinationSelected: (value) { _select(value); Navigator.of(context).pop(); },
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 18, 18),
          child: Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.hotel_class, color: Colors.white)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Hotel Haye', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
              Text(platform ? 'Platform administration' : 'Hotel operations', style: Theme.of(context).textTheme.bodySmall),
            ])),
          ]),
        ),
        for (final item in items) NavigationDrawerDestination(icon: Icon(item.icon), label: Text(item.label)),
        const Divider(),
        ListTile(leading: const Icon(CupertinoIcons.power), title: const Text('Sign out'), subtitle: Text(userName), onTap: ref.read(sessionControllerProvider.notifier).logout),
        const SizedBox(height: 20),
      ],
    );
  }

  void _select(int value) => setState(() { index = value; screenVersion++; });

  List<int> _primaryIndices(bool platform, int count) {
    final desired = platform ? <int>[0, 1, 2, 7] : <int>[0, 3, 2, 4];
    return desired.where((value) => value < count).toList();
  }

  String _shortLabel(String label) {
    if (label.contains('Dashboard')) return 'Dashboard';
    if (label.contains('Hotels')) return 'Hotels';
    if (label.contains('Permissions')) return 'Access';
    return label;
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }
}
