import 'package:flutter/material.dart';
import '../services/game_timer_service.dart';

class TimerOverlay extends StatelessWidget {
  const TimerOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final timer = GameTimerService();

    return AnimatedBuilder(
      animation: timer,
      builder: (_, __) {
        if (!timer.isRunning) return const SizedBox();

        return Positioned(
          top: 50,
          right: 20,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.75),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              timer.formatted,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        );
      },
    );
  }
}
