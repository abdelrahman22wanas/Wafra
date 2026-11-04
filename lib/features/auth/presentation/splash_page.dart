import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/motion.dart';
import '../application/auth_providers.dart';

/// Launch splash: the Wafra mark draws pin → capsule → check badge (~900 ms),
/// then the screen fades to onboarding, login or the correct tab set.
///
/// Under reduced motion the draw is skipped and the mark simply fades in.
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _reveal;
  late final Animation<double> _fade;
  Timer? _navTimer;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _reveal = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.15, curve: Curves.easeOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    // MediaQuery is only available from here on, so the reduced-motion check
    // lives in didChangeDependencies rather than initState.
    final reduce = AppMotion.reduceMotion(context);
    _controller.duration = reduce
        ? AppMotion.base
        : const Duration(milliseconds: 900);
    _controller.forward();
    _navTimer = Timer(
      reduce ? const Duration(milliseconds: 500) : const Duration(milliseconds: 1150),
      () {
        if (!mounted) {
          return;
        }
        context.go(_target());
      },
    );
  }

  String _target() {
    if (!ref.read(onboardingSeenProvider)) {
      return '/onboarding';
    }
    final session = ref.read(authSessionProvider);
    if (session == null) {
      return '/login';
    }
    if (session.requiresVerification) {
      return '/pharmacy/pending';
    }
    return session.isPharmacist ? '/updates' : '/';
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final reduce = AppMotion.reduceMotion(context);

    return Scaffold(
      backgroundColor: colors.splashBackground,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              color: colors.cardSurface,
              borderRadius: AppRadius.xlAll,
            ),
            alignment: Alignment.center,
            child: reduce
                ? SizedBox(
                    width: 96,
                    height: 112,
                    child: SvgPicture.asset(_markAsset),
                  )
                : AnimatedBuilder(
                    animation: _reveal,
                    builder: (context, child) {
                      return ClipRect(
                        clipper: _RevealClipper(_reveal.value),
                        child: child,
                      );
                    },
                    child: SizedBox(
                      width: 96,
                      height: 112,
                      child: SvgPicture.asset(_markAsset),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  static const String _markAsset = 'assets/logo/wafra_mark.svg';
}

/// Reveals a widget from the top down, used to "draw" the mark.
class _RevealClipper extends CustomClipper<Rect> {
  const _RevealClipper(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width, size.height * fraction.clamp(0.0, 1.0));

  @override
  bool shouldReclip(_RevealClipper oldClipper) =>
      oldClipper.fraction != fraction;
}
