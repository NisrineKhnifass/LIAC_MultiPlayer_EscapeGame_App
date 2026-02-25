import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../main.dart';


class TeamsPage extends StatefulWidget {
  const TeamsPage({super.key});

  @override
  State<TeamsPage> createState() => _TeamsPageState();
}

class _TeamsPageState extends State<TeamsPage> {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _teamNameController = TextEditingController();
  bool _isCreatingTeam = false;
  bool _isJoiningTeam = false;
  String? _createdPin;
  String? _teamName;

  // URL du backend
  static const String backendUrl = 'http://localhost:3000/teams'; //https://backend-green-grass-3790.fly.dev/teams

  // Affiche le dialog pour demander le nom d'équipe
  void _showCreateTeamDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Créer une équipe'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Choisissez un nom pour votre équipe :',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _teamNameController,
              autofocus: true,
              maxLength: 20,
              decoration: InputDecoration(
                hintText: 'ex: Les Debuggers',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                counterText: '',
              ),
              onSubmitted: (_) => _confirmCreateTeam(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _teamNameController.clear();
              Navigator.pop(context);
            },
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: _confirmCreateTeam,
            child: const Text('Créer'),
          ),
        ],
      ),
    );
  }

  // Génère un PIN aléatoire et vérifie qu'il n'existe pas
  Future<String> _generateUniquePIN() async {
    int maxAttempts = 10;
    
    for (int i = 0; i < maxAttempts; i++) {
      // Génère un PIN
      final random = DateTime.now().millisecondsSinceEpoch % 10000;
      final pin = random.toString().padLeft(4, '0');
      
      // Vérifie s'il existe déjà
      try {
        final response = await http.get(Uri.parse('$backendUrl/$pin'));
        if (response.statusCode == 404) {
          // PIN libre !
          return pin;
        }
        // PIN existe déjà, on réessaie
        await Future.delayed(const Duration(milliseconds: 10));
      } catch (e) {
        print('Erreur vérification PIN: $e');
        // En cas d'erreur réseau, on renvoie le PIN quand même
        return pin;
      }
    }
    
    // Après 10 tentatives, on renvoie quand même un PIN
    final fallback = DateTime.now().millisecondsSinceEpoch % 10000;
    return fallback.toString().padLeft(4, '0');
  }

  // Crée l'équipe après avoir saisi le nom
  void _confirmCreateTeam() async {
    final name = _teamNameController.text.trim();

    if (name.isEmpty) {
      _showError('Veuillez entrer un nom d\'équipe');
      return;
    }

    if (name.length < 3) {
      _showError('Le nom doit contenir au moins 3 caractères');
      return;
    }

    // Ferme le dialog
    Navigator.pop(context);

    setState(() => _isCreatingTeam = true);

    try {
      // Génère un PIN unique
      final pin = await _generateUniquePIN();
      
      // Appel au backend pour créer l'équipe
      final response = await http.post(
        Uri.parse(backendUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'teamPin': pin,
          'teamName': name,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        // Succès !
        setState(() {
          _isCreatingTeam = false;
          _createdPin = pin;
          _teamName = name;
        });
        
        _teamNameController.clear();
        print('✅ Équipe "$name" créée avec PIN: $pin');
        
      } else if (response.statusCode == 409) {
        // Collision de PIN (très rare)
        setState(() => _isCreatingTeam = false);
        _showError('Erreur: PIN déjà utilisé. Réessayez.');
        print('⚠️ Collision de PIN: $pin');
        
      } else {
        // Autre erreur
        setState(() => _isCreatingTeam = false);
        _showError('Erreur de création: ${response.body}');
        print('❌ Erreur backend: ${response.statusCode} - ${response.body}');
      }
      
    } catch (e) {
      setState(() => _isCreatingTeam = false);
      _showError('Erreur réseau: Impossible de contacter le serveur');
      print('❌ Erreur création équipe: $e');
    }
  }

  // Vérifie le PIN et rejoint l'équipe
  void _joinTeam() async {
    final pin = _pinController.text.trim();

    if (pin.length != 4) {
      _showError('Le code doit contenir 4 chiffres');
      return;
    }

    setState(() => _isJoiningTeam = true);

    try {
      // Vérifie si le PIN existe
      final checkResponse = await http.get(Uri.parse('$backendUrl/$pin'));

      if (checkResponse.statusCode == 404) {
        // PIN n'existe pas
        setState(() => _isJoiningTeam = false);
        _showError('Code invalide: Équipe introuvable');
        print('❌ PIN inexistant: $pin');
        return;
      }

      if (checkResponse.statusCode != 200) {
        // Erreur serveur
        setState(() => _isJoiningTeam = false);
        _showError('Erreur serveur');
        print('❌ Erreur backend: ${checkResponse.statusCode}');
        return;
      }

      // Récupère les infos de l'équipe
      final teamData = jsonDecode(checkResponse.body);
      final teamName = teamData['teamName'] ?? 'Équipe $pin';

      // Incrémente le nombre de membres
      await http.patch(Uri.parse('$backendUrl/$pin/join'));

      setState(() => _isJoiningTeam = false);

      print('✅ Équipe rejointe: $teamName (PIN: $pin)');
      _showSuccess('Équipe "$teamName" rejointe !');

      // Attend un peu pour voir le message de succès
      await Future.delayed(const Duration(seconds: 1));
      
      // Navigation vers HomeScreen avec les infos
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const HomeScreen(
            // teamPin: pin,
            // teamName: teamName,
          ),
        ),
      );
      
    } catch (e) {
      setState(() => _isJoiningTeam = false);
      _showError('Erreur réseau: Impossible de contacter le serveur');
      print('❌ Erreur rejoindre équipe: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _startGame() {
    print('🎮 Démarrage du jeu avec équipe: $_teamName (PIN: $_createdPin)');
    
    // Navigation vers HomeScreen avec les infos de l'équipe
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const HomeScreen(
          // teamPin: _createdPin!,
          // teamName: _teamName!,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pinController.dispose();
    _teamNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Équipes'),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _createdPin == null
              ? _buildInitialView()
              : _buildTeamCreatedView(),
        ),
      ),
    );
  }

  // Vue initiale : Créer ou Rejoindre
  Widget _buildInitialView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.groups,
          size: 80,
          color: Colors.blue,
        ),
        const SizedBox(height: 24),
        const Text(
          'ÉQUIPES',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 48),

        // Bouton Créer une équipe
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isCreatingTeam ? null : _showCreateTeamDialog,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isCreatingTeam
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Créer une équipe',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
          ),
        ),

        const SizedBox(height: 32),

        // Séparateur
        Row(
          children: [
            Expanded(child: Divider(color: Colors.grey[400])),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'ou',
                style: TextStyle(color: Colors.grey[600], fontSize: 16),
              ),
            ),
            Expanded(child: Divider(color: Colors.grey[400])),
          ],
        ),

        const SizedBox(height: 32),

        // Rejoindre une équipe
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Rejoindre une équipe :',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Input PIN
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _pinController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 8,
                ),
                decoration: InputDecoration(
                  hintText: '0000',
                  counterText: '',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(width: 2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[400]!, width: 2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.blue, width: 2),
                  ),
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: _isJoiningTeam ? null : _joinTeam,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isJoiningTeam
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.arrow_forward, size: 28),
            ),
          ],
        ),
      ],
    );
  }

  // Vue après création d'équipe : Affiche le nom et le PIN
  Widget _buildTeamCreatedView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.check_circle,
          size: 80,
          color: Colors.green,
        ),
        const SizedBox(height: 24),
        const Text(
          '✅ Équipe créée !',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 16),

        // Affiche le nom de l'équipe
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events, color: Colors.amber, size: 32),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _teamName!,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),

        const SizedBox(height: 48),

        const Text(
          'Votre code équipe :',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 16),

        // Affichage du PIN en gros
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blue, width: 3),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: _createdPin!.split('').map((digit) {
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue, width: 2),
                ),
                child: Text(
                  digit,
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 32),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.amber[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber, width: 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.info_outline, color: Colors.amber[800]),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  'Partagez ce code avec les\nautres membres de votre équipe',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.amber[900],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 48),

        // Bouton Commencer
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _startGame,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Text(
                  'Commencer le jeu',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward),
              ],
            ),
          ),
        ),
      ],
    );
  }
}