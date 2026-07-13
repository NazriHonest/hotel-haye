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

    return Scaffold(
      appBar: AppBar(
        title: Text(selected.label),
        actions: [
          Center(child: Text(session.userName)),
          IconButton(
            onPressed: ref.read(sessionControllerProvider.notifier).logout,
            icon: const Icon(CupertinoIcons.power),
            tooltip: 'Sign out',
          ),
        ],
      ),
      drawer: NavigationDrawer(
        selectedIndex: selectedIndex,
        onDestinationSelected: (value) {
          setState(() {
            index = value;
            screenVersion++;
          });
          Navigator.of(context).pop();
        },
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 16, 12),
            child: Text(
              'Hotel Haye',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          for (final item in items)
            NavigationDrawerDestination(
              icon: Icon(item.icon),
              label: Text(item.label),
            ),
        ],
      ),
      body: KeyedSubtree(
        key: ValueKey('${selected.label}-$screenVersion'),
        child: selected.screen,
      ),
    );
  }
}
