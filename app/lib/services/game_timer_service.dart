import 'dart:async';
import 'package:flutter/material.dart';

class GameTimerService extends ChangeNotifier {
  static final GameTimerService _instance = GameTimerService._internal();
  factory GameTimerService() => _instance;
  GameTimerService._internal();

  Timer? _timer;
  int _seconds = 0;
  bool _running = false;

  int get seconds => _seconds;
  bool get isRunning => _running;

  void start() {
    if (_running) return;
    _running = true;

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _seconds++;
      notifyListeners();
    });

    notifyListeners();
  }

  void stop() {
    _timer?.cancel();
    _running = false;
    notifyListeners();
  }

  void reset() {
    _timer?.cancel();
    _seconds = 0;
    _running = false;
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