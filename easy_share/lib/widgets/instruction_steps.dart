import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class InstructionSteps extends StatelessWidget {
  const InstructionSteps({super.key});

  @override
  Widget build(BuildContext context) {
    final steps = [
      _Step(
        number: '1',
        title: 'Same network',
        description: 'Connect your computer to the same Wi-Fi or hotspot',
        icon: Icons.wifi_rounded,
        color: AppColors.primary,
      ),
      _Step(
        number: '2',
        title: 'Open the URL',
        description: 'Type the address above in any browser',
        icon: Icons.language_rounded,
        color: AppColors.accent,
      ),
      _Step(
        number: '3',
        title: 'Send or download',
        description:
            'Upload to the phone, or refresh “Files on this phone” to pull files to your PC',
        icon: Icons.swap_vert_rounded,
        color: AppColors.accentGreen,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How to transfer',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        ...steps.asMap().entries.map((entry) {
          final isLast = entry.key == steps.length - 1;
          return _StepRow(step: entry.value, isLast: isLast);
        }),
      ],
    );
  }
}

class _Step {
  final String number;
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const _Step({
    required this.number,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}

class _StepRow extends StatelessWidget {
  final _Step step;
  final bool isLast;

  const _StepRow({required this.step, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step number + connector
          Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: step.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: step.color.withValues(alpha: 0.4)),
                ),
                child: Icon(step.icon, color: step.color, size: 18),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.5,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: AppColors.border,
                  ),
                ),
            ],
          ),

          const SizedBox(width: 16),

          // Content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    step.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    step.description,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
