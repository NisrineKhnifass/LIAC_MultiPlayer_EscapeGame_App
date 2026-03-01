import 'dart:convert';
import 'package:http/http.dart' as http;

class TeamService {
  static const String baseUrl = 'http://localhost/:3000';
  
  // Modèle équipe
  static Team? _currentTeam;
  
  static Team? get currentTeam => _currentTeam;
  
  // Récupérer une équipe par son PIN
  static Future<Team?> getTeamByPin(String pin) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/teams/$pin'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _currentTeam = Team.fromJson(data);
        return _currentTeam;
      }
    } catch (e) {
      print('Erreur récupération équipe: $e');
    }
    return null;
  }
  
  // Sauvegarder l'équipe courante (à appeler après connexion)
  static void setCurrentTeam(Team team) {
    _currentTeam = team;
  }
  
  // Récupérer l'équipe courante
  static Future<Team?> getCurrentTeam() async {
    return _currentTeam;
  }
  
  // Vérifier si une équipe est connectée
  static bool isLoggedIn() {
    return _currentTeam != null;
  }
  
  // Déconnexion
  static void logout() {
    _currentTeam = null;
  }
}

// Modèle Team
class Team {
  final String teamPin;
  final String teamName;
  final int members;
  final String createdAt;
  final String status;
  final int? currentZone;
  final List<int> visitedZones;
  final List<String> questionsCompleted;
  
  Team({
    required this.teamPin,
    required this.teamName,
    required this.members,
    required this.createdAt,
    required this.status,
    this.currentZone,
    required this.visitedZones,
    required this.questionsCompleted,
  });
  
  factory Team.fromJson(Map<String, dynamic> json) {
    return Team(
      teamPin: json['teamPin'],
      teamName: json['teamName'],
      members: json['members'],
      createdAt: json['createdAt'],
      status: json['status'],
      currentZone: json['currentZone'],
      visitedZones: List<int>.from(json['visitedZones'] ?? []),
      questionsCompleted: List<String>.from(json['questionsCompleted'] ?? []),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'teamPin': teamPin,
      'teamName': teamName,
      'members': members,
      'createdAt': createdAt,
      'status': status,
      'currentZone': currentZone,
      'visitedZones': visitedZones,
      'questionsCompleted': questionsCompleted,
    };
  }
}