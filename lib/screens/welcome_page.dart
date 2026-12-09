import 'package:flutter/material.dart';

import '../theme.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({
    super.key,
    required this.onGetStarted,
    required this.onGuest,
  });

  final VoidCallback onGetStarted;
  final VoidCallback onGuest;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final landscape = constraints.maxWidth > constraints.maxHeight;
            return Padding(
              padding: EdgeInsets.all(landscape ? 24 : 28),
              child: landscape ? _landscapeLayout() : _portraitLayout(),
            );
          },
        ),
      ),
    );
  }

  Widget _portraitLayout() => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const Center(child: _WelcomeImage(height: 250)),
              const SizedBox(height: 30),
              const Text(
                'EcoShield Sibu',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Small actions, cleaner Sibu.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: muted),
              ),
              const SizedBox(height: 16),
              const Text(
                'Learn where everyday items belong, discover recycling points, and get help with items you are unsure about.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: muted, height: 1.45),
              ),
              const Spacer(),
              FilledButton(
                onPressed: onGetStarted,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                ),
                child: const Text('Get Started'),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: onGuest,
                child: const Text('Continue as Guest'),
              ),
              const SizedBox(height: 8),
            ],
          );

  Widget _landscapeLayout() => Row(
    children: [
      const Expanded(
        child: Center(
          child: _WelcomeImage(height: 210),
        ),
      ),
      const SizedBox(width: 32),
      Expanded(
        flex: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('EcoShield Sibu', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: ink)),
            const SizedBox(height: 8),
            const Text('Small actions, cleaner Sibu.', style: TextStyle(fontSize: 17, color: muted)),
            const SizedBox(height: 12),
            const Text('Learn where everyday items belong, discover recycling points, and get help with items you are unsure about.', style: TextStyle(fontSize: 14, color: muted, height: 1.35)),
            const SizedBox(height: 22),
            FilledButton(onPressed: onGetStarted, style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), child: const Text('Get Started')),
            TextButton(onPressed: onGuest, child: const Text('Continue as Guest')),
          ],
        ),
      ),
    ],
  );
}

class _WelcomeImage extends StatelessWidget {
  const _WelcomeImage({required this.height});
  final double height;
  @override Widget build(BuildContext context) => Image.asset(
    'assets/images/welcome_recycling.png',
    height: height,
    fit: BoxFit.contain,
    semanticLabel: 'Family sorting recyclable materials in Sibu',
  );
}
