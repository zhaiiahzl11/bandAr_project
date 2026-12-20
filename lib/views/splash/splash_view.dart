import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/onboarding_controller.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/bandar_logo.dart';
import '../../core/widgets/loading_skeleton.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.slow);
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthController>().initialize();
      context.read<OnboardingController>().load();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: FadeTransition(
          opacity: _fadeIn,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Center(
                child: BandArLogo(
                  size: AppSpacing.logoSplash,
                  showWordmark: true,
                ),
              ),
              const Align(
                alignment: Alignment(0, 0.34),
                child: SizedBox(
                  width: AppSpacing.logoSplash,
                  child: LoadingSkeleton(lines: 1, card: false),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
