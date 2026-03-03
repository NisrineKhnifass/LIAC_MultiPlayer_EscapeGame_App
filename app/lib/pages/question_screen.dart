import 'package:flutter/material.dart';
import '../models/question.dart';
import 'qr_scan_screen.dart';
import 'waiting_screen.dart';  // ⬅️ NOUVEAU
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../theme/app_theme.dart';
import '../services/game_timer_service.dart';
import '../widgets/timer_overlay.dart';
import '../services/JsonService.dart';
import 'dashboard_screen.dart';

class QuestionScreen extends StatefulWidget {
  final Question question;
  final List<Question> allQuestions;
  final String teamPin;

  const QuestionScreen({
    super.key,
    required this.question,
    required this.allQuestions,
    required this.teamPin,
  });

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  int? selectedIndex;
  bool validated = false;
  bool isCorrect = false;

  // gestion des zones
  int? nextZone;
  bool isGameCompleted = false;
  String? completionMessage;

  void _validateAnswer() async {
    if (selectedIndex == null) return;

    setState(() {
      validated = true;
      isCorrect = selectedIndex == widget.question.correctIndex;
    });

    if (!isCorrect) {
      //  pénalité timer 10s
      GameTimerService().addPenalty(10);

      showDialog(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.cancel, color: AppColors.error, size: 24),
                    const SizedBox(width: 10),
                    Text(
                      'MAUVAISE RÉPONSE',
                      style: TextStyle(
                        fontFamily: 'BebasNeue',
                        fontSize: 20,
                        color: AppColors.error,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'La bonne réponse était :',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.success.withOpacity(0.3)),
                  ),
                  child: Text(
                    widget.question.choices[widget.question.correctIndex],
                    style: TextStyle(
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      setState(() {
                        validated = false;
                        selectedIndex = null;
                      });
                    },
                    child: const Text('RÉESSAYER'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      //  appel API pour zone suivante
      try {
        final response = await http.patch(
          Uri.parse('http://localhost:3000/teams/${widget.teamPin}/complete-question'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'questionId': widget.question.id}),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          setState(() {
            nextZone = data['nextZone'];
            isGameCompleted = data['completed'] ?? false;
            completionMessage = data['message'];
            // ⬇️ NOUVEAU: Gérer le cas "waiting"
            _isWaitingForZone = data['waiting'] ?? false;
            _waitingMessage = data['message'];
          });
        }
      } catch (e) {
        print('❌ Erreur API: $e');
      }

      _showHintAndContinue();
    }
  }

  // ⬇️ NOUVEAU: Variable pour le cas "waiting"
  bool _isWaitingForZone = false;
  String? _waitingMessage;

  void _showHintAndContinue() {
    final zoneIndex = widget.allQuestions.indexOf(widget.question) + 1;
    final indices = widget.allQuestions
        .sublist(0, zoneIndex)
        .map((q) => q.id)
        .toList();
    JsonService.updateProgress(
      pin: widget.teamPin,
      zone: zoneIndex,
      statut: isGameCompleted ? 'termine' : 'en_cours',
      indicesRecuperes: indices,
    );
    if (isGameCompleted) {
      GameTimerService().stop();
    }

    // ⬇️ NOUVEAU: Rediriger vers WaitingScreen si en attente
    if (_isWaitingForZone) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => WaitingScreen(
            teamPin: widget.teamPin,
            waitingReason: 'no_available_zone',
          ),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.check_circle, color: AppColors.success, size: 24),
                  const SizedBox(width: 10),
                  Text(
                    isGameCompleted ? 'FÉLICITATIONS !' : 'BONNE RÉPONSE !',
                    style: TextStyle(
                      fontFamily: 'BebasNeue',
                      fontSize: 20,
                      color: AppColors.success,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Affichage zone suivante
              if (!isGameCompleted && nextZone != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.navigation, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "➡️ Direction la zone $nextZone",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              if (isGameCompleted)
                Text(
                  'Vous avez terminé l\'Escape Game avec succès ! 🎉',
                  style: Theme.of(context).textTheme.bodyLarge,

                )
              else ...[
                Text(
                  'INDICE',
                  style: TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: 14,
                    color: AppColors.primary,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withOpacity(0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.question.typeIndice != IndiceType.image &&
                          widget.question.hint != null)
                        Text(
                          widget.question.hint!,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      if (widget.question.typeIndice != IndiceType.texte) ...[
                        if (widget.question.typeIndice == IndiceType.texteEtImage)
                          const SizedBox(height: 12),
                        if (widget.question.hintImageUrl != null)
                          _buildNetworkImage(widget.question.hintImageUrl!, 150)
                        else
                          const SizedBox(
                            height: 150,
                            child: Center(child: Text('Image non disponible')),
                          ),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    if (isGameCompleted) {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    } else {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QrScanScreen(
                            questions: widget.allQuestions,
                            teamPin: widget.teamPin,
                          ),
                        ),
                      );
                    }
                  },
                  child: Text(isGameCompleted
                      ? 'RETOUR À L\'ACCUEIL'
                      : 'SCANNER LE PROCHAIN QR CODE'),
                ),
              ),
              if (!isGameCompleted) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DashboardScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.dashboard_outlined),
                    label: const Text('VOIR LE DASHBOARD'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // helper pour images réseau
  Widget _buildNetworkImage(String url, double height) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        height: height,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return SizedBox(
            height: height,
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: height,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.broken_image, color: AppColors.error, size: 40),
                const SizedBox(height: 8),
                Text(
                  'Erreur de chargement',
                  style: TextStyle(color: AppColors.error, fontSize: 13),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuestionContent() {
    switch (widget.question.typeQuestion) {
      case QuestionType.texte:
        return Text(
          widget.question.text ?? '',
          style: const TextStyle(
            fontFamily: 'BebasNeue',
            fontSize: 24,
            letterSpacing: 1,
            height: 1.3,
          ),
          textAlign: TextAlign.center,
        );

      case QuestionType.image:
        if (widget.question.textImageUrl != null) {
          return _buildNetworkImage(widget.question.textImageUrl!, 200);
        }
        return const Text('Image non disponible');

      case QuestionType.texteEtImage:
        return Column(
          children: [
            if (widget.question.text != null)
              Text(
                widget.question.text!,
                style: const TextStyle(
                  fontFamily: 'BebasNeue',
                  fontSize: 24,
                  letterSpacing: 1,
                  height: 1.3,
                ),
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 16),
            if (widget.question.textImageUrl != null)
              _buildNetworkImage(widget.question.textImageUrl!, 200)
            else
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(child: Text('Image non disponible')),
              ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ÉNIGME',
          style: TextStyle(fontFamily: 'BebasNeue', letterSpacing: 4),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => QrScanScreen(
                  questions: widget.allQuestions,
                  teamPin: widget.teamPin,  // ⬅️ Conservé
                ),
              ),
            );
          },
        ),
      ),
      //  Stack avec TimerOverlay
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Card question
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                  ),
                  child: _buildQuestionContent(),
                ),

                const SizedBox(height: 24),

                // Choix
                Expanded(
                  child: ListView.separated(
                    itemCount: widget.question.choices.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final isSelected = selectedIndex == index;
                      final isValidatedCorrect = validated && isSelected && isCorrect;
                      final isValidatedWrong = validated && isSelected && !isCorrect;

                      Color borderColor;
                      Color bgColor;

                      if (isValidatedCorrect) {
                        borderColor = AppColors.success;
                        bgColor = AppColors.success.withOpacity(0.08);
                      } else if (isValidatedWrong) {
                        borderColor = AppColors.error;
                        bgColor = AppColors.error.withOpacity(0.08);
                      } else if (isSelected) {
                        borderColor = AppColors.primary;
                        bgColor = AppColors.primary.withOpacity(0.06);
                      } else {
                        borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
                        bgColor = Theme.of(context).colorScheme.surface;
                      }

                      return GestureDetector(
                        onTap: validated ? null : () => setState(() => selectedIndex = index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderColor, width: 1.5),
                          ),
                          child: Row(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? (isValidatedCorrect
                                          ? AppColors.success
                                          : isValidatedWrong
                                              ? AppColors.error
                                              : AppColors.primary)
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: isSelected ? Colors.transparent : borderColor,
                                    width: 1.5,
                                  ),
                                ),
                                child: isSelected
                                    ? const Icon(Icons.check, size: 12, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  widget.question.choices[index],
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // Bouton valider / voir indice
                if (!validated || !isCorrect)
                  ElevatedButton(
                    onPressed: selectedIndex == null ? null : _validateAnswer,
                    child: const Text('VALIDER'),
                  )
                else
                  ElevatedButton(
                    onPressed: _showHintAndContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('VOIR L\'INDICE'),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const TimerOverlay(),
        ],
      ),
    );
  }
}