import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/onboarding_controller.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/bandar_logo.dart';

class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  final PageController _pages = PageController();
  int _index = 0;

  static const List<_OnboardingPage> _items = <_OnboardingPage>[
    _OnboardingPage(
      icon: Icons.search_rounded,
      title: 'Find a room that fits',
      body: 'Browse studios, compare gear, and check live availability.',
    ),
    _OnboardingPage(
      icon: Icons.event_available_rounded,
      title: 'Book in a few steps',
      body:
          'Pick a room, lock a time, and pay. Holds stay yours for 15 minutes.',
    ),
    _OnboardingPage(
      icon: Icons.apartment_rounded,
      title: 'Studios stay in control',
      body: 'Owners manage rooms, requests, and payments from one place.',
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await context.read<OnboardingController>().complete();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool last = _index == _items.length - 1;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.authMaxWidthWide,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: <Widget>[
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _finish,
                        child: const Text('Skip'),
                      ),
                    ),
                    const BandArLogo(
                      size: AppSpacing.logoAuth,
                      showWordmark: true,
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pages,
                        itemCount: _items.length,
                        onPageChanged: (int index) =>
                            setState(() => _index = index),
                        itemBuilder: (BuildContext context, int index) {
                          final _OnboardingPage page = _items[index];
                          return Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Icon(page.icon, size: AppSpacing.iconLg),
                              const SizedBox(height: AppSpacing.lg),
                              Text(
                                page.title,
                                textAlign: TextAlign.center,
                                style: textTheme.headlineSmall,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                page.body,
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        for (int i = 0; i < _items.length; i++)
                          Container(
                            width: i == _index ? AppSpacing.md : AppSpacing.xs,
                            height: AppSpacing.xs,
                            margin: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: i == _index
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.outline,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusPill,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: last ? 'Get started' : 'Next',
                      onPressed: () {
                        if (last) {
                          _finish();
                          return;
                        }
                        _pages.nextPage(
                          duration: AppMotion.normal,
                          curve: AppMotion.curve,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage {
  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;
}
