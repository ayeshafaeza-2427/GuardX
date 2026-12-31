import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/guardx_components.dart';

class _SlideData {
  const _SlideData({
    required this.icon,
    required this.accent,
    required this.tag,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final Color accent;
  final String tag;
  final String title;
  final String body;
}

const _slides = [
  _SlideData(
    icon: Icons.radar_rounded,
    accent: GuardXColors.softLavender,
    tag: 'SAFETY INTELLIGENCE',
    title: 'Know before you go.',
    body: 'See explainable safety scores, community hazard reports, and estimated SafeRoute comparisons.',
  ),
  _SlideData(
    icon: Icons.emergency_share_rounded,
    accent: GuardXColors.coralRed,
    tag: 'PROTECTED HOLD-TO-SOS',
    title: 'Rapid, deliberate alerts.',
    body: 'Hold 2 seconds (3s cancel window) to log GPS, alert your Guardian Circle in-app, open SMS composer, or call 112.',
  ),
  _SlideData(
    icon: Icons.auto_awesome_rounded,
    accent: GuardXColors.deepTeal,
    tag: 'GEMINI AI & PRIVACY',
    title: 'Private by design.',
    body: 'Ask GuardX Copilot in 4 languages, store encrypted evidence, and share live location only with explicit consent.',
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _finish({required bool openAuth}) {
    ref.read(hasSeenOnboardingProvider.notifier).state = true;
    if (!openAuth) {
      ref.read(authControllerProvider.notifier).continueAsGuest();
    }
    context.go(openAuth ? '/auth' : '/home');
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _slides.length - 1;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: GuardXColors.heroGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                Row(
                  children: [
                    const GuardXLogo(size: 36),
                    const SizedBox(width: 10),
                    Text(
                      'GuardX',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => _finish(openAuth: false),
                      child: const Text('Explore as guest', style: TextStyle(color: GuardXColors.darkTextSecondary)),
                    ),
                  ],
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageCtrl,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemCount: _slides.length,
                    itemBuilder: (_, i) {
                      final s = _slides[i];
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 132,
                            height: 132,
                            decoration: BoxDecoration(
                              color: s.accent.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                              border: Border.all(color: s.accent.withValues(alpha: 0.45), width: 1.8),
                              boxShadow: [
                                BoxShadow(
                                  color: s.accent.withValues(alpha: 0.25),
                                  blurRadius: 42,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Icon(s.icon, size: 60, color: s.accent),
                          ),
                          const SizedBox(height: 36),
                          SafetyStatusBadge(label: s.tag, color: s.accent),
                          const SizedBox(height: 16),
                          Text(
                            s.title,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.body,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.rubik(
                              fontSize: 14.5,
                              height: 1.5,
                              color: GuardXColors.darkTextSecondary,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _slides.length,
                    (i) => AnimatedContainer(
                      duration: GuardXMotion.normal,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _index == i ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _index == i ? GuardXColors.electricCyan : GuardXColors.darkOutline,
                        borderRadius: BorderRadius.circular(GuardXRadius.pill),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: isLast ? 'Get Started' : 'Next',
                  icon: isLast ? Icons.arrow_forward_rounded : null,
                  onPressed: () {
                    if (isLast) {
                      _finish(openAuth: true);
                    } else {
                      _pageCtrl.nextPage(duration: GuardXMotion.normal, curve: Curves.easeOutCubic);
                    }
                  },
                ),
                const SizedBox(height: 10),
                if (isLast)
                  TextButton(
                    onPressed: () => _finish(openAuth: false),
                    child: const Text('Continue as guest', style: TextStyle(color: GuardXColors.electricCyan)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
