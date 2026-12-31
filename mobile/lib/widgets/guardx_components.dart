import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';

/// Branded GuardX shield logo mark.
class GuardXLogo extends StatelessWidget {
  const GuardXLogo({super.key, this.size = 38});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: GuardXColors.midnightNavy,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: GuardXColors.electricCyan.withValues(alpha: 0.45),
          width: 1.4,
        ),
        boxShadow: GuardXShadows.cyanGlow.take(1).toList(),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.56, size * 0.56),
          painter: _ShieldPainter(),
        ),
      ),
    );
  }
}

class _ShieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = GuardXColors.softLavender
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(w * 0.5, h * 0.06)
      ..lineTo(w * 0.14, h * 0.22)
      ..lineTo(w * 0.14, h * 0.48)
      ..cubicTo(w * 0.14, h * 0.72, w * 0.30, h * 0.88, w * 0.5, h * 0.96)
      ..cubicTo(w * 0.70, h * 0.88, w * 0.86, h * 0.72, w * 0.86, h * 0.48)
      ..lineTo(w * 0.86, h * 0.22)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = GuardXColors.deepTeal.withValues(alpha: 0.25)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(path, stroke);
    canvas.drawLine(Offset(w * 0.37, h * 0.38), Offset(w * 0.63, h * 0.64), stroke);
    canvas.drawLine(Offset(w * 0.63, h * 0.38), Offset(w * 0.37, h * 0.64), stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Consistent GuardX App Bar for secondary screens.
class GuardXAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GuardXAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.showBack = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool showBack;

  @override
  Size get preferredSize => Size.fromHeight(subtitle != null ? 68 : 58);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppBar(
      automaticallyImplyLeading: showBack,
      backgroundColor: isDark ? GuardXColors.darkBackground : GuardXColors.lightBackground,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: isDark ? GuardXColors.darkTextPrimary : GuardXColors.lightTextPrimary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 1),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.rubik(
                fontSize: 12,
                color: isDark ? GuardXColors.darkTextSecondary : GuardXColors.lightTextSecondary,
              ),
            ),
          ],
        ],
      ),
      actions: actions,
    );
  }
}

/// Glass-inspired rounded container with subtle outline and soft depth.
class PremiumCard extends StatelessWidget {
  const PremiumCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(GuardXSpacing.lg),
    this.gradient,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(GuardXRadius.lg);
    final box = Container(
      decoration: BoxDecoration(
        color: gradient == null
            ? (isDark ? GuardXColors.darkSurfaceLow : GuardXColors.lightSurface)
            : null,
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ??
              (isDark ? GuardXColors.darkOutline : GuardXColors.lightOutline),
          width: 1,
        ),
        boxShadow: GuardXShadows.softCard(isDark),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    return box;
  }
}

/// Primary electric cyan CTA button.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.color,
    this.foregroundColor,
    this.expanded = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final Color? color;
  final Color? foregroundColor;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? GuardXColors.electricCyan;
    final fg = foregroundColor ?? GuardXColors.midnightNavy;
    final child = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 19, color: fg),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          );

    final btn = SizedBox(
      height: 50,
      width: expanded ? double.infinity : null,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withValues(alpha: 0.45),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GuardXRadius.md)),
        ),
        child: child,
      ),
    );
    return btn;
  }
}

/// Compact pill badge for semantic status indicators.
class SafetyStatusBadge extends StatelessWidget {
  const SafetyStatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.filled = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(GuardXRadius.pill),
        border: Border.all(color: color.withValues(alpha: filled ? 1 : 0.42)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: filled ? Colors.white : color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              color: filled ? Colors.white : color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Section heading with optional action button.
class FeatureSectionHeader extends StatelessWidget {
  const FeatureSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: isDark ? GuardXColors.darkTextPrimary : GuardXColors.lightTextPrimary,
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel!,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: GuardXColors.electricCyan,
              ),
            ),
          ),
      ],
    );
  }
}

/// Compact horizontal quick-action tile.
class QuickActionTile extends StatelessWidget {
  const QuickActionTile({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(GuardXRadius.md),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.14 : 0.1),
              borderRadius: BorderRadius.circular(GuardXRadius.md),
              border: Border.all(color: color.withValues(alpha: 0.35)),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 72,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                height: 1.2,
                color: isDark ? GuardXColors.darkTextPrimary : GuardXColors.lightTextPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Polished empty state with icon, copy, and optional CTA.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: GuardXColors.electricCyan.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(color: GuardXColors.electricCyan.withValues(alpha: 0.28)),
              ),
              child: Icon(icon, size: 32, color: GuardXColors.electricCyan),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
                color: isDark ? GuardXColors.darkTextPrimary : GuardXColors.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 13.5,
                color: isDark ? GuardXColors.darkTextSecondary : GuardXColors.lightTextSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              PrimaryButton(label: actionLabel!, onPressed: onAction, expanded: false),
            ],
          ],
        ),
      ),
    );
  }
}

/// Friendly error state with retry action (never shows raw stacktraces/JSON).
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.message,
    this.title = 'Unable to load right now',
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: PremiumCard(
          borderColor: GuardXColors.caution.withValues(alpha: 0.45),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 38, color: GuardXColors.caution),
              const SizedBox(height: 10),
              Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(message, style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
              if (onRetry != null) ...[
                const SizedBox(height: 14),
                PrimaryButton(label: 'Try Again', icon: Icons.refresh, onPressed: onRetry, expanded: false),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated shimmer-like loading skeleton card.
class LoadingSkeleton extends StatefulWidget {
  const LoadingSkeleton({super.key, this.height = 96, this.radius = GuardXRadius.lg});
  final double height;
  final double radius;

  @override
  State<LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<LoadingSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final alpha = 0.06 + (_ctrl.value * 0.08);
        return Container(
          height: widget.height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: (isDark ? Colors.white : Colors.black).withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}

/// Subtle fade + vertical slide entrance animation for polished screen feel.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offsetY = 12,
  });

  final Widget child;
  final Duration delay;
  final double offsetY;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );
  late final Animation<double> _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: Offset(0, widget.offsetY / 100),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _ctrl.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

/// Polished 5-tab bottom navigation bar with an elevated central SOS trigger.
class GuardXBottomNavigation extends StatelessWidget {
  const GuardXBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? GuardXColors.darkSurfaceLowest.withValues(alpha: 0.98) : Colors.white,
        border: Border(
          top: BorderSide(color: isDark ? GuardXColors.darkOutline : GuardXColors.lightOutline),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withValues(alpha: 0.4) : const Color(0x1434306B),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 74,
          child: Row(
            children: [
              _NavItem(
                label: 'Home',
                icon: currentIndex == 0 ? Icons.home_rounded : Icons.home_outlined,
                selected: currentIndex == 0,
                onTap: () => onTap(0),
              ),
              _NavItem(
                label: 'Map',
                icon: currentIndex == 1 ? Icons.map_rounded : Icons.map_outlined,
                selected: currentIndex == 1,
                onTap: () => onTap(1),
              ),
              // Central distinctive SOS button
              Expanded(
                child: Semantics(
                  button: true,
                  label: 'Open Emergency SOS',
                  child: GestureDetector(
                    onTap: () => onTap(2),
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Transform.translate(
                          offset: const Offset(0, -10),
                          child: AnimatedContainer(
                            duration: GuardXMotion.fast,
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              gradient: GuardXColors.sosGradient,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: currentIndex == 2
                                    ? Colors.white
                                    : GuardXColors.coralRed.withValues(alpha: 0.45),
                                width: currentIndex == 2 ? 2.5 : 1.5,
                              ),
                              boxShadow: GuardXShadows.emergencyGlow,
                            ),
                            child: const Icon(Icons.sos_rounded, color: Colors.white, size: 27),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _NavItem(
                label: 'Copilot',
                icon: currentIndex == 3 ? Icons.auto_awesome_rounded : Icons.auto_awesome_outlined,
                selected: currentIndex == 3,
                onTap: () => onTap(3),
              ),
              _NavItem(
                label: 'Profile',
                icon: currentIndex == 4 ? Icons.person_rounded : Icons.person_outline_rounded,
                selected: currentIndex == 4,
                onTap: () => onTap(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? GuardXColors.softLavender : GuardXColors.midnightIndigo;
    final inactiveColor = isDark ? GuardXColors.darkTextMuted : GuardXColors.lightTextSecondary;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: GuardXMotion.fast,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: selected ? activeColor.withValues(alpha: isDark ? 0.16 : 0.10) : Colors.transparent,
                  borderRadius: BorderRadius.circular(GuardXRadius.pill),
                ),
                child: Icon(icon, size: 22, color: selected ? activeColor : inactiveColor),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? activeColor : inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
