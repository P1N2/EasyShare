import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';

class StatusIndicator extends StatelessWidget {
  final bool isActive;

  const StatusIndicator({super.key, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.accentGreen.withValues(alpha: 0.07)
            : AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isActive
              ? AppColors.accentGreen.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          // Pulsing dot
          SizedBox(
            width: 28,
            height: 28,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (isActive)
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.accentGreen.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                  )
                      .animate(onPlay: (c) => c.repeat())
                      .scale(
                        begin: const Offset(0.5, 0.5),
                        end: const Offset(1.3, 1.3),
                        duration: 1200.ms,
                        curve: Curves.easeOut,
                      )
                      .fadeOut(duration: 1200.ms),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.accentGreen : AppColors.textMuted,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 14),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isActive ? 'Server Active' : 'Server Inactive',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: isActive ? AppColors.accentGreen : AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                isActive
                    ? 'Ready to receive files'
                    : 'Start sharing to activate',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const Spacer(),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.accentGreen.withValues(alpha: 0.15)
                  : AppColors.border,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isActive ? 'LIVE' : 'OFF',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: isActive ? AppColors.accentGreen : AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
