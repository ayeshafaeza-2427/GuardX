import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../widgets/guardx_components.dart';

/// Persistent 5-tab application shell: Home | Safety Map | SOS | Copilot | Profile.
class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key, required this.child});
  final Widget child;

  int _indexForLocation(String location) {
    if (location.startsWith('/map')) return 1;
    if (location.startsWith('/sos')) return 2;
    if (location.startsWith('/copilot')) return 3;
    if (location.startsWith('/profile')) return 4;
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/home');
      case 1:
        context.go('/map');
      case 2:
        context.go('/sos');
      case 3:
        context.go('/copilot');
      case 4:
        context.go('/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final currentIndex = _indexForLocation(location);

    return Scaffold(
      body: child,
      bottomNavigationBar: GuardXBottomNavigation(
        currentIndex: currentIndex,
        onTap: (i) => _onTap(context, i),
      ),
    );
  }
}
