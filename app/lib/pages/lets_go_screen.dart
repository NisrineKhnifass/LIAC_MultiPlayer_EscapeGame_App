import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/question.dart';
import '../services/game_timer_service.dart';
import '../theme/app_theme.dart';
import 'qr_scan_screen.dart';

class LetsGoScreen extends StatefulWidget {
  final List<Question> questions;
  final String teamPin;
  final bool isCreator;

  const LetsGoScreen({
    super.key,
    required this.questions,
    required this.teamPin,
    required this.isCreator,
  });

  @override
  State<LetsGoScreen> createState() => _LetsGoScreenState();
}

class _LetsGoScreenState extends State<LetsGoScreen> {
  bool _isLoading = false;

  static const String _baseUrl = 'http://localhost:3000';

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _navigateToScan() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => QrScanScreen(
          questions: widget.questions,
          teamPin: widget.teamPin,
        ),
      ),
    );
  }

  /// POST /teams/:pin/start → success == true → QrScanScreen.
  /// En cas d'échec backend, affiche un SnackBar sans naviguer.
  Future<void> _startSynced() async {
    setState(() => _isLoading = true);

    // ── 1. Notifie le backend ─────────────────────────────────────────────
    Map<String, dynamic> body = {};
    try {
      final startRes = await http.post(
        Uri.parse('$_baseUrl/teams/${widget.teamPin}/start'),
        headers: {'Content-Type': 'application/json'},
      );
      body = jsonDecode(startRes.body) as Map<String, dynamic>;

      if (startRes.statusCode != 200 || body['success'] != true) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        _showError('Impossible de démarrer la partie (${startRes.statusCode})');
        return;
      }
    } catch (e) {
      debugPrint('Erreur POST /teams/${widget.teamPin}/start: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError('Erreur réseau : impossible de contacter le serveur');
      return;
    }

    // ── 2. Démarre le countdown synchronisé ───────────────────────────────
    final startedAt = (body['team'] as Map?)?['startedAt'] as String?;

    int durationSecs = 1800; // défaut 30 min
    try {
      final configRes = await http.get(Uri.parse('$_baseUrl/config'));
      if (configRes.statusCode == 200) {
        final ms = (jsonDecode(configRes.body) as Map)['zoneTimeout'] as int?;
        if (ms != null) durationSecs = ms ~/ 1000;
      }
    } catch (_) {}

    GameTimerService().reset();
    if (startedAt != null) {
      GameTimerService().startSynced(startedAt, durationSecs);
    } else {
      GameTimerService().start(durationSecs);
    }

    // ── 3. Navigation ─────────────────────────────────────────────────────
    if (!mounted) return;
    _navigateToScan();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textSub = isDark ? AppColors.darkTextSub : AppColors.lightTextSub;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),

              // ── Icône ───────────────────────────────────────────────────
              Center(
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.4),
                        blurRadius: 32,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.search_rounded,
                    color: Colors.white,
                    size: 52,
                  ),
                ),
              ),

              const SizedBox(height: 48),

              // ── Titre ───────────────────────────────────────────────────
              Text(
                "L'ENQUÊTE\nCOMMENCE !",
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: AppColors.primary,
                    ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 20),

              Text(
                'Scannez les QR codes, résolvez les énigmes\net trouvez le coupable.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: textSub),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 64),

              // ── Bouton ──────────────────────────────────────────────────
              ElevatedButton(
                onPressed: _isLoading ? null : _startSynced,
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("C'EST PARTI !"),
                          SizedBox(width: 10),
                          Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
