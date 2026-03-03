import 'dart:async';
import 'package:flutter/material.dart';

class GameTimerService extends ChangeNotifier {
  static final GameTimerService _instance = GameTimerService._internal();
  factory GameTimerService() => _instance;
  GameTimerService._internal();

  Timer? _timer;
  int _seconds = 0;
  bool _running = false;
  bool _paused = false;  // ⬅️ NOUVEAU

  int get seconds => _seconds;
  bool get isRunning => _running;
  bool get isPaused => _paused;  // ⬅️ NOUVEAU

  void start() {
    if (_running) return;
    _running = true;
    _paused = false;

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_paused) {  // ⬅️ NOUVEAU: ne compte pas si en pause
        _seconds++;
        notifyListeners();
      }
    });

    notifyListeners();
  }

  void stop() {
    _timer?.cancel();
    _running = false;
    _paused = false;
    notifyListeners();
  }

  void reset() {
    _timer?.cancel();
    _seconds = 0;
    _running = false;
    _paused = false;
    notifyListeners();
  }

  // ⬇️ NOUVEAU: Mettre en pause le timer
  void pause() {
    _paused = true;
    notifyListeners();
  }

  // ⬇️ NOUVEAU: Reprendre le timer
  void resume() {
    _paused = false;
    notifyListeners();
  }

  void addPenalty(int sec) {
    _seconds += sec;
    notifyListeners();
  }

  String get formatted {
    final m = _seconds ~/ 60;
    final s = _seconds % 60;
    return "${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
  }
}