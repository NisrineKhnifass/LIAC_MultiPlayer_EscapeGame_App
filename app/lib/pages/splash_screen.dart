import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'teams_page.dart';
import '../theme/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late AnimationController _slideController;

  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOut),
    );


    Future.delayed(const Duration(milliseconds: 300), () {
      _fadeController.forward();
      _scaleController.forward();
      _slideController.forward();
    });
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _fadeController.dispose();
    _scaleController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  void _navigateToTeams() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const TeamsPage(),

        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),

      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Image de stade
          Image.asset('assets/start.png', fit: BoxFit.cover),

          // 2. Overlay dégradé rouge/sombre — sans glow
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [

                  AppColors.darkBg.withOpacity(0.55),
                  AppColors.primaryDark.withOpacity(0.50),
                  AppColors.darkBg.withOpacity(0.92),
                ],
              ),
            ),
          ),


          // 3. Lignes décoratives subtiles
          const CustomPaint(painter: _SportLinesPainter()),

          // 4. Contenu
          FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [

                  // Icône — cercle simple sans glow
                  ScaleTransition(
                    scale: _scaleAnimation,
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.08),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.5),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.search,
                        size: 46,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(height: 36),

                  // ESCAPE
                  const Text(
                    'ESCAPE GAME',
                    style: TextStyle(
                      fontFamily: 'BebasNeue',
                      fontSize: 72,
                      color: Colors.white,
                      letterSpacing: 10,
                      height: 1,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Sous-titre
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 3,
                        height: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'ENQUÊTE DE TERRAIN',
                        style: TextStyle(
                          fontFamily: 'BebasNeue',
                          fontSize: 16,
                          color: AppColors.lightBg,
                          letterSpacing: 4,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 72),

                  // Bouton — sans glow
                  GestureDetector(
                    onTap: _navigateToTeams,
                    child: Container(
                      padding: const EdgeInsets.symmetric(

                          horizontal: 52, vertical: 18),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'COMMENCER',
                            style: TextStyle(

                              fontFamily: 'BebasNeue',
                              fontSize: 22,
                              color: Colors.white,
                              letterSpacing: 4,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(Icons.arrow_forward_ios,
                              color: Colors.white, size: 16),
                        ],
                      ),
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


class _SportLinesPainter extends CustomPainter {
  const _SportLinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.03)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    for (int i = -5; i < 20; i++) {
      final x = i * (size.width / 10);
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height * 0.4, size.height),
        paint,
      );
    }

  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}