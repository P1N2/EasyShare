import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../core/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_logo.dart';
import 'server_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _buttonPressed = false;

  Future<void> _startSharing() async {
    setState(() => _buttonPressed = true);
    final appState = context.read<AppState>();
    await appState.startServer();

    if (!mounted) return;

    if (appState.errorMessage != null) {
      setState(() => _buttonPressed = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${appState.errorMessage}'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, animation, _) => const ServerScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.05),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    ).then((_) {
      setState(() => _buttonPressed = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.backgroundGradient,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                const Spacer(flex: 2),
                // Logo & Brand
                const AnimatedLogo()
                    .animate()
                    .fadeIn(duration: 800.ms, curve: Curves.easeOut)
                    .slideY(begin: -0.1, end: 0, duration: 800.ms),

                const SizedBox(height: 40),

                // Title
                Text(
                  'EasyShare',
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    foreground: Paint()
                      ..shader = const LinearGradient(
                        colors: [AppColors.textPrimary, AppColors.accent],
                      ).createShader(
                        const Rect.fromLTWH(0, 0, 250, 50),
                      ),
                  ),
                )
                    .animate(delay: 200.ms)
                    .fadeIn(duration: 600.ms)
                    .slideY(begin: 0.1, end: 0),

                const SizedBox(height: 12),

                Text(
                  'Send files between your phone and computer',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 17,
                  ),
                  textAlign: TextAlign.center,
                )
                    .animate(delay: 350.ms)
                    .fadeIn(duration: 600.ms),

                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentGlow,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    'No internet required',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.accent,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
                    .animate(delay: 450.ms)
                    .fadeIn(duration: 600.ms),

                const Spacer(flex: 2),

                // How it works steps
                _HowItWorksRow()
                    .animate(delay: 600.ms)
                    .fadeIn(duration: 600.ms),

                const Spacer(flex: 1),

                // CTA Button
                _StartButton(
                  onPressed: _buttonPressed ? null : _startSharing,
                  isLoading: _buttonPressed,
                )
                    .animate(delay: 700.ms)
                    .fadeIn(duration: 600.ms)
                    .slideY(begin: 0.2, end: 0),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HowItWorksRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final steps = [
      ('01', 'Tap Start', Icons.touch_app_outlined),
      ('02', 'Open URL', Icons.language_outlined),
      ('03', 'Drop Files', Icons.file_upload_outlined),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: steps.asMap().entries.map((entry) {
        final i = entry.key;
        final step = entry.value;
        return _StepItem(
          number: step.$1,
          label: step.$2,
          icon: step.$3,
          delay: Duration(milliseconds: 650 + i * 80),
        );
      }).toList(),
    );
  }
}

class _StepItem extends StatelessWidget {
  final String number;
  final String label;
  final IconData icon;
  final Duration delay;

  const _StepItem({
    required this.number,
    required this.label,
    required this.icon,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, color: AppColors.accent, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          number,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.accent,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    ).animate(delay: delay).fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0);
  }
}

class _StartButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;

  const _StartButton({this.onPressed, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 64,
        decoration: BoxDecoration(
          gradient: onPressed != null
              ? AppColors.primaryGradient
              : const LinearGradient(
                  colors: [Color(0xFF2A3650), Color(0xFF1E2A40)],
                ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: onPressed != null
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.4),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ]
              : [],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.wifi_tethering_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Start Sharing',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontSize: 17,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
