import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/guardx_components.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final restoredFuture = ref.read(authControllerProvider.notifier).restoreSession();
    await Future.delayed(const Duration(milliseconds: 1100));
    final restored = await restoredFuture;
    if (!mounted) return;
    if (restored) {
      context.go('/home');
    } else if (ref.read(hasSeenOnboardingProvider)) {
      context.go('/home');
    } else {
      context.go('/onboarding');
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: GuardXColors.heroGradient),
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween(begin: 0.88, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const GuardXLogo(size: 86),
                const SizedBox(height: 22),
                Text(
                  'GuardX',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Intelligence that protects.',
                  style: GoogleFonts.rubik(
                    fontSize: 14.5,
                    color: GuardXColors.darkTextSecondary,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 36),
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: GuardXColors.electricCyan),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
