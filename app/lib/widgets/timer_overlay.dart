import 'package:flutter/material.dart';
import '../services/game_timer_service.dart';
import '../theme/app_theme.dart';

class TimerOverlay extends StatelessWidget {
  const TimerOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameTimerService(),
      builder: (_, __) {
        if (!GameTimerService().isRunning) return const SizedBox();

        return Positioned(
          top: 50,
          right: 20,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.navy.withOpacity(0.85),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: AppColors.gold.withOpacity(0.5)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timer_outlined,
                    size: 14, color: AppColors.gold),
                const SizedBox(width: 6),
                Text(
                  GameTimerService().formatted,
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    fontFamily: 'BebasNeue',
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}