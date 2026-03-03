import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';  // ⬅️ NOUVEAU

class AdminGamePage extends StatefulWidget {
  const AdminGamePage({super.key});

  @override
  State<AdminGamePage> createState() => _AdminGamePageState();
}

class _AdminGamePageState extends State<AdminGamePage> {
  final TextEditingController _zonesController = TextEditingController(text: '10');
  final TextEditingController _timeoutController = TextEditingController(text: '30');  // ⬅️ NOUVEAU: timeout en minutes
  bool _isLoading = false;
  Map<String, dynamic>? _gameStatus;
  Timer? _refreshTimer;
  bool _autoRefresh = true;

  static const String baseUrl = 'http://localhost:3000';

  @override
  void initState() {
    super.initState();
    _loadGameStatus();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _zonesController.dispose();
    _timeoutController.dispose();  // ⬅️ NOUVEAU
    _refreshTimer?.cancel();
    super.dispose();
  }

  // ⬇️ NOUVEAU : Démarre le rafraîchissement automatique
  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_autoRefresh && mounted) {
        _loadGameStatus();
      }
    });
  }

  // ⬇️ NOUVEAU : Toggle auto-refresh
  void _toggleAutoRefresh() {
    setState(() {
      _autoRefresh = !_autoRefresh;
    });
    
    if (_autoRefresh) {
      _loadGameStatus();
    }
  }

  // Charge l'état actuel du jeu
  Future<void> _loadGameStatus() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/game/status'));
      
      if (response.statusCode == 200 && mounted) {
        setState(() {
          _gameStatus = jsonDecode(response.body);
        });
      }
    } catch (e) {
      print('Erreur chargement status: $e');
    }
  }

  // Démarre une nouvelle session
  Future<void> _startNewSession() async {
    final zones = int.tryParse(_zonesController.text);
    final timeout = int.tryParse(_timeoutController.text);  // ⬅️ NOUVEAU

    if (zones == null || zones < 3) {
      _showError('Le nombre de zones doit être >= 3');
      return;
    }

    if (timeout == null || timeout < 1) {
      _showError('Le timeout doit être >= 1 minute');
      return;
    }

    // ⬇️ FORMULE : maxTeams = ⌊2Z/3⌋
    final maxTeams = (2 * zones / 3).floor();

    final confirmed = await _showConfirmDialog(
      'Démarrer nouvelle session ?',
      'Cela va supprimer toutes les équipes actuelles et réinitialiser les zones.\n\n'
      'Nombre de zones : $zones\n'
      'Max équipes : $maxTeams\n'
      'Timeout zone : $timeout min'
    );

    if (!confirmed) return;

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/game/start'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'totalZones': zones,
          'zoneTimeout': timeout,  // ⬅️ NOUVEAU: en minutes
        }),
      );

      setState(() => _isLoading = false);

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        final config = responseData['config'];
        final maxTeamsFromServer = config['maxTeams'];
        final timeoutFromServer = (config['zoneTimeout'] as int) ~/ 60000;  // Convertir ms en min
        _showSuccess('Nouvelle session démarrée !\n$zones zones, max $maxTeamsFromServer équipes, timeout ${timeoutFromServer}min');
        await _loadGameStatus();
      } else {
        _showError('Erreur: ${response.body}');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Erreur réseau: $e');
    }
  }

  // Réinitialise uniquement les zones (garde les équipes)
  Future<void> _resetZones() async {
    final confirmed = await _showConfirmDialog(
      'Réinitialiser les zones ?',
      'Les zones seront remises à zéro.\nLes équipes seront conservées mais réinitialisées.'
    );

    if (!confirmed) return;

    setState(() => _isLoading = true);

    try {
      final response = await http.post(Uri.parse('$baseUrl/game/reset'));

      setState(() => _isLoading = false);

      if (response.statusCode == 200) {
        _showSuccess('Zones réinitialisées !');
        await _loadGameStatus();
      } else {
        _showError('Erreur: ${response.body}');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Erreur réseau: $e');
    }
  }

  Future<bool> _showConfirmDialog(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin - Gestion du jeu'),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        actions: [
          // ⬇️ NOUVEAU : Indicateur auto-refresh
          IconButton(
            icon: Icon(_autoRefresh ? Icons.sync : Icons.sync_disabled),
            tooltip: _autoRefresh ? 'Auto-refresh activé' : 'Auto-refresh désactivé',
            onPressed: _toggleAutoRefresh,
            color: _autoRefresh ? Colors.greenAccent : Colors.white70,
          ),
          // ⬇️ NOUVEAU : Bouton refresh manuel
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Rafraîchir maintenant',
            onPressed: _loadGameStatus,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ⬇️ NOUVEAU : Indicateur de rafraîchissement
            if (_autoRefresh)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green, width: 2),
                ),
                child: Row(
                  children: [
                    Icon(Icons.sync, color: Colors.green[700], size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Rafraîchissement automatique activé (toutes les 3 secondes)',
                      style: TextStyle(color: Colors.green[700], fontSize: 12),
                    ),
                  ],
                ),
              ),

            // Carte "Nouvelle session"
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.play_circle, size: 32, color: Colors.green),
                        SizedBox(width: 12),
                        Text(
                          'Nouvelle session',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Démarre une nouvelle partie. Supprime toutes les équipes et réinitialise les zones.',
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 20),
                    // ⬇️ NOUVEAU: Ligne avec 2 champs
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _zonesController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Nombre de zones',
                              hintText: 'Ex: 10',
                              prefixIcon: const Icon(Icons.map),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: _timeoutController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Timeout zone (min)',
                              hintText: 'Ex: 30',
                              prefixIcon: const Icon(Icons.timer),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _startNewSession,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.play_arrow),
                      label: const Text(
                        'Démarrer nouvelle session',
                        style: TextStyle(fontSize: 16),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Carte "Réinitialiser zones"
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.refresh, size: 32, color: Colors.orange),
                        SizedBox(width: 12),
                        Text(
                          'Réinitialiser zones',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Remet toutes les zones à zéro. Les équipes sont conservées mais réinitialisées.',
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _resetZones,
                      icon: const Icon(Icons.refresh),
                      label: const Text(
                        'Réinitialiser',
                        style: TextStyle(fontSize: 16),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Carte "État actuel"
            if (_gameStatus != null) _buildStatusCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    final config = _gameStatus!['config'] as Map<String, dynamic>;
    final stats = _gameStatus!['stats'] as Map<String, dynamic>;
    final zones = config['zones'] as List;

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Icon(Icons.info, size: 32, color: Colors.blue),
                    SizedBox(width: 12),
                    Text(
                      'État actuel',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                // ⬇️ MODIFIÉ : Indicateur visuel du refresh
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.update, size: 16, color: Colors.blue[700]),
                      const SizedBox(width: 4),
                      Text(
                        'En direct',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildStatRow('Total zones', '${config['totalZones']}'),
            _buildStatRow('Max équipes', '${config['maxTeams']}'),
            const Divider(height: 24),
            _buildStatRow('Équipes actives', '${stats['activeTeams']}'),
            _buildStatRow('Équipes terminées', '${stats['completedTeams']}'),
            _buildStatRow('Zones occupées', '${stats['occupiedZones']}'),
            _buildStatRow('Zones libres', '${stats['freeZones']}'),
            const SizedBox(height: 16),
            const Text(
              'Zones :',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: zones.asMap().entries.map((entry) {
                final index = entry.key;
                final value = entry.value;
                final isFree = value == 0;
                
                return Chip(
                  label: Text(
                    'Z$index: ${isFree ? "Libre" : value}',
                    style: TextStyle(
                      color: isFree ? Colors.green : Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  backgroundColor: isFree ? Colors.green[100] : Colors.blue,
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
        ],
      ),
    );
  }
}