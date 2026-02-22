import 'package:escape_game_qr/pages/teams_page.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../main.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late VideoPlayerController _controller;
  bool _isVideoInitialized = false;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset('assets/template.mp4');

    _controller.initialize().then((_) {
      setState(() {
        _isVideoInitialized = true;
      });
    });
  }

  void _startVideo() {
    if (!_hasStarted && _isVideoInitialized) {
      setState(() => _hasStarted = true);

      _controller.play();

      _controller.addListener(() {
        if (_controller.value.isInitialized &&
            !_controller.value.isPlaying &&
            _controller.value.position >= _controller.value.duration) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const TeamsPage()),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
        Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage("assets/start.png"),
              fit: BoxFit.cover,
            ),
          ),
        ),
          if (_hasStarted && _isVideoInitialized)
            VideoPlayer(_controller),
          if (!_hasStarted)
            Center(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                      vertical: 20, horizontal: 50),
                  backgroundColor: Colors.grey[300],
                ),
                onPressed: _startVideo,
                child: const Text(
                  "Commencer le jeu",
                  style: TextStyle(
                    fontSize: 28,
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
