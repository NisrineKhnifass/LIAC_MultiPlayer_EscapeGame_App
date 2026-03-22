import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'constants.dart';

class TeamService {
  static Team? _currentTeam;
  static const _pinKey = 'current_team_pin';

  static Team? get currentTeam => _currentTeam;

  // Sauvegarde l'équipe en mémoire ET persiste le PIN localement
  static Future<void> setCurrentTeam(Team team) async {
    _currentTeam = team;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pinKey, team.teamPin);
    } catch (_) {}
  }

  // Récupère l'équipe depuis la mémoire, ou recharge depuis le backend si besoin
  static Future<Team?> getCurrentTeam() async {
    if (_currentTeam != null) return _currentTeam;
    // Essaie de récupérer le PIN persisté
    try {
      final prefs = await SharedPreferences.getInstance();
      final pin   = prefs.getString(_pinKey);
      if (pin != null) {
        final team = await getTeamByPin(pin);
        return team;
      }
    } catch (_) {}
    return null;
  }

  static Future<Team?> getTeamByPin(String pin) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}/teams/$pin'),
      );
      if (response.statusCode == 200) {
        _currentTeam = Team.fromJson(jsonDecode(response.body));
        return _currentTeam;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> logout() async {
    _currentTeam = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_pinKey);
    } catch (_) {}
  }

  static bool isLoggedIn() => _currentTeam != null;
}

class Team {
  final String teamPin;
  final String teamName;
  final int members;
  final String createdAt;
  final String status;
  final int? currentZone;
  final List<int> visitedZones;
  final List<String> questionsCompleted;
  final bool abandoned;

  Team({
    required this.teamPin,
    required this.teamName,
    required this.members,
    required this.createdAt,
    required this.status,
    this.currentZone,
    required this.visitedZones,
    required this.questionsCompleted,
    this.abandoned = false,
  });

  factory Team.fromJson(Map<String, dynamic> json) {
    return Team(
      teamPin:            json['teamPin'],
      teamName:           json['teamName'],
      members:            json['members'],
      createdAt:          json['createdAt'],
      status:             json['status'],
      currentZone:        json['currentZone'],
      visitedZones:       List<int>.from(json['visitedZones'] ?? []),
      questionsCompleted: List<String>.from(json['questionsCompleted'] ?? []),
      abandoned:          json['abandoned'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'teamPin':            teamPin,
    'teamName':           teamName,
    'members':            members,
    'createdAt':          createdAt,
    'status':             status,
    'currentZone':        currentZone,
    'visitedZones':       visitedZones,
    'questionsCompleted': questionsCompleted,
    'abandoned':          abandoned,
  };
}