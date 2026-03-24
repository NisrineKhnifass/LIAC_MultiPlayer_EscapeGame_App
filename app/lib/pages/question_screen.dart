import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/question.dart';
import '../services/constants.dart';
import '../services/json_service.dart';
import '../services/game_timer_service.dart';
import '../theme/app_theme.dart';
import '../widgets/timer_overlay.dart';
import 'qr_scan_screen.dart';
import 'waiting_screen.dart';
import 'dashboard_screen.dart';
import 'teams_page.dart';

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
  int? _selectedIndex;
  bool _validated = false;
  bool _isCorrect = false;
  int? _nextZone;
  bool _isGameCompleted = false;
  bool _isWaitingForZone = false;

  void _showQuitDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Quitter la partie ?'),
        content: const Text('Votre progression sera perdue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              GameTimerService().stop();
              GameTimerService().reset();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => const TeamsPage(),
                ),
                (route) => route.isFirst,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Quitter'),
          ),
        ],
      ),
    );
  }

  void _validateAnswer() async {
    if (_selectedIndex == null) return;

    setState(() {
      _validated = true;
      _isCorrect = _selectedIndex == widget.question.correctIndex;
    });

    if (!_isCorrect) {
      GameTimerService().addPenalty(10);
      _showWrongAnswerDialog();
    } else {
      await _submitAnswer();
      _showResultDialog();
    }
  }

  void _showWrongAnswerDialog() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
              Text('La bonne réponse était :',
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.success.withOpacity(0.3)),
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
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.timer_outlined,
                        size: 14, color: AppColors.error),
                    const SizedBox(width: 6),
                    Text(
                      '+10 secondes de pénalité',
                      style: TextStyle(
                          color: AppColors.error,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    setState(() {
                      _validated = false;
                      _selectedIndex = null;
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
  }

  Future<void> _submitAnswer() async {
    try {
      final response = await http.patch(
        Uri.parse(
            '${AppConstants.baseUrl}/teams/${widget.teamPin}/complete-question'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'questionId': widget.question.id,
          'timerSeconds': GameTimerService().seconds,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _nextZone = data['nextZone'];
          _isGameCompleted = data['completed'] ?? false;
          _isWaitingForZone = data['waiting'] ?? false;
        });
      }
    } catch (e) {
      debugPrint('Erreur API : $e');
    }
  }

  void _showResultDialog() {
    final zoneIndex =
        widget.allQuestions.indexOf(widget.question) + 1;
    final collectedIds = widget.allQuestions
        .sublist(0, zoneIndex)
        .map((q) => q.id)
        .toList();
    final finalTimer = GameTimerService().seconds;

    JsonService.updateProgress(
      pin: widget.teamPin,
      zone: zoneIndex,
      status: _isGameCompleted ? 'completed' : 'in_progress',
      collectedClues: collectedIds,
      timerSeconds: finalTimer,
    );

    if (_isGameCompleted) GameTimerService().stop();

    if (_isWaitingForZone) {
      // Timer en pause pendant l'attente
      GameTimerService().pause();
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
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.check_circle,
                      color: AppColors.success, size: 24),
                  const SizedBox(width: 10),
                  Text(
                    _isGameCompleted
                        ? 'FÉLICITATIONS !'
                        : 'BONNE RÉPONSE !',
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
              if (_isGameCompleted) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppColors.primary.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.timer,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        "Temps final : ${_formatTimer(finalTimer)}",
                        style: TextStyle(
                          fontFamily: 'BebasNeue',
                          fontSize: 22,
                          color: AppColors.primary,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "Vous avez terminé l'Escape Game. Le voleur de ballon d'or est Kylian Mbappé !",
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
              if (!_isGameCompleted && _nextZone != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.gold),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.navigation, color: AppColors.goldDark),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "➡️ Rendez-vous en zone $_nextZone",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.goldDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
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
                    border: Border.all(
                        color: AppColors.primary.withOpacity(0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.question.typeIndice != IndiceType.image &&
                          widget.question.hint != null)
                        Text(widget.question.hint!,
                            style: Theme.of(context).textTheme.bodyLarge),
                      if (widget.question.typeIndice != IndiceType.text) ...[
                        if (widget.question.typeIndice ==
                            IndiceType.textAndImage)
                          const SizedBox(height: 12),
                        if (widget.question.hintImageUrl != null)
                          _buildNetworkImage(
                              widget.question.hintImageUrl!, 150)
                        else
                          const SizedBox(
                            height: 150,
                            child: Center(
                                child: Text('Image non disponible')),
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
                    if (_isGameCompleted) {
                      Navigator.of(context)
                          .popUntil((route) => route.isFirst);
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
                  child: Text(_isGameCompleted
                      ? "RETOUR À L'ACCUEIL"
                      : 'SCANNER LE PROCHAIN QR CODE'),
                ),
              ),
              if (!_isGameCompleted) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const DashboardScreen()),
                      );
                    },
                    icon: const Icon(Icons.dashboard_outlined),
                    label: const Text('VOIR LE CLASSEMENT'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimer(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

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
                child: CircularProgressIndicator(color: AppColors.primary)),
          );
        },
        errorBuilder: (context, error, stackTrace) => Container(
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
              Text('Erreur de chargement',
                  style: TextStyle(color: AppColors.error, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionContent() {
    switch (widget.question.typeQuestion) {
      case QuestionType.text:
        return Text(
          widget.question.text ?? '',
          style: const TextStyle(
              fontFamily: 'BebasNeue',
              fontSize: 24,
              letterSpacing: 1,
              height: 1.3),
          textAlign: TextAlign.center,
        );
      case QuestionType.image:
        return widget.question.textImageUrl != null
            ? _buildNetworkImage(widget.question.textImageUrl!, 200)
            : const Text('Image non disponible');
      case QuestionType.textAndImage:
        return Column(
          children: [
            if (widget.question.text != null)
              Text(
                widget.question.text!,
                style: const TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: 24,
                    letterSpacing: 1,
                    height: 1.3),
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 16),
            widget.question.textImageUrl != null
                ? _buildNetworkImage(widget.question.textImageUrl!, 200)
                : Container(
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
        title: const Text('ÉNIGME',
            style: TextStyle(fontFamily: 'BebasNeue', letterSpacing: 4)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20),
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => QrScanScreen(
                questions: widget.allQuestions,
                teamPin: widget.teamPin,
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.exit_to_app, size: 22),
            onPressed: _showQuitDialog,
          ),
        ],
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                  ),
                  child: _buildQuestionContent(),
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: ListView.separated(
                    itemCount: widget.question.choices.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final isSelected = _selectedIndex == index;
                      final isCorrectChoice =
                          _validated && isSelected && _isCorrect;
                      final isWrongChoice =
                          _validated && isSelected && !_isCorrect;

                      final borderColor = isCorrectChoice
                          ? AppColors.success
                          : isWrongChoice
                              ? AppColors.error
                              : isSelected
                                  ? AppColors.primary
                                  : (isDark
                                      ? AppColors.darkBorder
                                      : AppColors.lightBorder);

                      final bgColor = isCorrectChoice
                          ? AppColors.success.withOpacity(0.08)
                          : isWrongChoice
                              ? AppColors.error.withOpacity(0.08)
                              : isSelected
                                  ? AppColors.primary.withOpacity(0.06)
                                  : Theme.of(context).colorScheme.surface;

                      final dotColor = isSelected
                          ? (isCorrectChoice
                              ? AppColors.success
                              : isWrongChoice
                                  ? AppColors.error
                                  : AppColors.primary)
                          : Colors.transparent;

                      return GestureDetector(
                        onTap: _validated
                            ? null
                            : () =>
                                setState(() => _selectedIndex = index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(12),
                            border:
                                Border.all(color: borderColor, width: 1.5),
                          ),
                          child: Row(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: dotColor,
                                  border: Border.all(
                                    color: isSelected
                                        ? Colors.transparent
                                        : borderColor,
                                    width: 1.5,
                                  ),
                                ),
                                child: isSelected
                                    ? const Icon(Icons.check,
                                        size: 12, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  widget.question.choices[index],
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w400,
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
                if (!_validated || !_isCorrect)
                  ElevatedButton(
                    onPressed:
                        _selectedIndex == null ? null : _validateAnswer,
                    child: const Text('VALIDER'),
                  )
                else
                  ElevatedButton(
                    onPressed: _showResultDialog,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("VOIR L'INDICE"),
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