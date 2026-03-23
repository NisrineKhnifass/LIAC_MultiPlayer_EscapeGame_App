import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import '../widgets/app_scaffold.dart';
import '../widgets/app_button.dart';
import '../theme/constants.dart';
import '../theme/text_styles.dart';
import '../theme/colors.dart';

class AdminGamePage extends StatefulWidget {
  const AdminGamePage({super.key});

  @override
  State<AdminGamePage> createState() => _AdminGamePageState();
}

class _AdminGamePageState extends State<AdminGamePage> {
  final _zonesController   = TextEditingController(text: '10');
  final _timeoutController = TextEditingController(text: '30');

  bool _isLoading   = false;
  bool _autoRefresh = true;
  Map<String, dynamic>? _gameStatus;
  Timer? _refreshTimer;

  static const _baseUrl = 'https://backend-green-grass-3790.fly.dev';

  @override
  void initState() {
    super.initState();
    _loadGameStatus();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _zonesController.dispose();
    _timeoutController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (_autoRefresh && mounted) _loadGameStatus();
    });
  }

  void _toggleAutoRefresh() {
    setState(() => _autoRefresh = !_autoRefresh);
    if (_autoRefresh) _loadGameStatus();
  }

  Future<void> _loadGameStatus() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/game/status'));
      if (response.statusCode == 200 && mounted) {
        setState(() => _gameStatus = jsonDecode(response.body));
      }
    } catch (_) {}
  }

  Future<void> _startNewSession() async {
    final zones   = int.tryParse(_zonesController.text);
    final timeout = int.tryParse(_timeoutController.text);

    if (zones == null || zones < 3) { _showError('Le nombre de zones doit être >= 3'); return; }
    if (timeout == null || timeout < 1) { _showError('Le timeout doit être >= 1 minute'); return; }

    final confirmed = await _showConfirmDialog(
      'Démarrer une nouvelle session ?',
      'Cela va supprimer toutes les équipes actuelles et réinitialiser les zones.\n\n'
      'Zones : $zones — Timeout : $timeout min',
    );
    if (!confirmed) return;

    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/game/start'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'totalZones': zones, 'zoneTimeout': timeout}),
      );
      setState(() => _isLoading = false);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _showSuccess('Session démarrée — ${data['config']['totalZones']} zones');
        await _loadGameStatus();
      } else {
        _showError('Erreur : ${response.body}');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Erreur réseau : $e');
    }
  }

  Future<void> _resetZones() async {
    final confirmed = await _showConfirmDialog(
      'Réinitialiser les zones ?',
      'Les zones seront remises à zéro. Les équipes sont conservées.',
    );
    if (!confirmed) return;

    setState(() => _isLoading = true);
    try {
      final response = await http.post(Uri.parse('$_baseUrl/game/reset'));
      setState(() => _isLoading = false);
      if (response.statusCode == 200) {
        _showSuccess('Zones réinitialisées');
        await _loadGameStatus();
      } else {
        _showError('Erreur : ${response.body}');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Erreur réseau : $e');
    }
  }

  Future<bool> _showConfirmDialog(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title, style: AppTextStyles.h3),
        content: Text(message, style: AppTextStyles.bodySecondary),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          AppButton(
            text: 'Confirmer',
            onPressed: () => Navigator.pop(context, true),
            variant: AppButtonVariant.danger,
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Gestion du jeu',
      actions: [
        IconButton(
          icon: Icon(_autoRefresh ? Icons.sync : Icons.sync_disabled),
          color: _autoRefresh ? AppColors.success : AppColors.onNavyMuted,
          tooltip: _autoRefresh ? 'Auto-refresh activé' : 'Auto-refresh désactivé',
          onPressed: _toggleAutoRefresh,
        ),
        IconButton(icon: const Icon(Icons.refresh), onPressed: _loadGameStatus),
      ],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionCard(
              icon: Icons.play_circle_outline,
              iconColor: AppColors.success,
              iconBg: AppColors.successBg,
              title: 'Nouvelle session',
              subtitle: 'Supprime les équipes existantes et réinitialise toutes les zones.',
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: _NumberField(
                        controller: _zonesController,
                        label: 'Nombre de zones',
                        icon: Icons.map_outlined,
                      )),
                      const SizedBox(width: AppConstants.spacingM),
                      Expanded(child: _NumberField(
                        controller: _timeoutController,
                        label: 'Timeout (min)',
                        icon: Icons.timer_outlined,
                      )),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spacingM),
                  AppButton(
                    text: 'Démarrer session',
                    icon: Icons.play_arrow_rounded,
                    onPressed: _isLoading ? null : _startNewSession,
                    isLoading: _isLoading,
                    fullWidth: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spacingM),
            _SectionCard(
              icon: Icons.refresh_rounded,
              iconColor: AppColors.warning,
              iconBg: AppColors.warningBg,
              title: 'Réinitialiser les zones',
              subtitle: 'Remet les zones à zéro. Les équipes sont conservées.',
              child: AppButton(
                text: 'Réinitialiser',
                icon: Icons.refresh,
                onPressed: _isLoading ? null : _resetZones,
                variant: AppButtonVariant.secondary,
                fullWidth: true,
              ),
            ),
            if (_gameStatus != null) ...[
              const SizedBox(height: AppConstants.spacingM),
              _buildStatusCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    final config = _gameStatus!['config'] as Map<String, dynamic>;
    final stats  = _gameStatus!['stats']  as Map<String, dynamic>;
    final zones  = config['zones'] as List;

    return _SectionCard(
      icon: Icons.info_outline,
      iconColor: AppColors.info,
      iconBg: AppColors.infoBg,
      title: 'État actuel',
      subtitle: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatRow(label: 'Total zones',      value: '${config['totalZones']}'),
          _StatRow(label: 'Max équipes',      value: '${config['maxTeams']}'),
          const Divider(),
          _StatRow(label: 'Équipes actives',   value: '${stats['activeTeams']}',    color: AppColors.info),
          _StatRow(label: 'Équipes terminées', value: '${stats['completedTeams']}', color: AppColors.success),
          _StatRow(label: 'Zones occupées',    value: '${stats['occupiedZones']}',  color: AppColors.warning),
          _StatRow(label: 'Zones libres',      value: '${stats['freeZones']}',      color: AppColors.success),
          const SizedBox(height: AppConstants.spacingM),
          Text('Zones', style: AppTextStyles.labelSmall),
          const SizedBox(height: AppConstants.spacingS),
          Wrap(
            spacing: AppConstants.spacingS,
            runSpacing: AppConstants.spacingS,
            children: zones.asMap().entries.map((entry) {
              final isFree = entry.value == 0;
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingM,
                  vertical: AppConstants.spacingS,
                ),
                decoration: BoxDecoration(
                  color: isFree ? AppColors.successBg : AppColors.warningBg,
                  borderRadius: BorderRadius.circular(AppConstants.radiusS),
                  border: Border.all(
                    color: isFree ? AppColors.successBorder : AppColors.warningBorder,
                  ),
                ),
                child: Text(
                  'Z${entry.key}: ${isFree ? "Libre" : entry.value}',
                  style: AppTextStyles.caption.copyWith(
                    color: isFree ? AppColors.success : AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String? subtitle;
  final Widget child;

  const _SectionCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingL),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusL),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(AppConstants.radiusS)),
                child: Icon(icon, color: iconColor, size: AppConstants.iconM),
              ),
              const SizedBox(width: AppConstants.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.h3),
                    if (subtitle != null)
                      Text(subtitle!, style: AppTextStyles.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingM),
          const Divider(),
          const SizedBox(height: AppConstants.spacingM),
          child,
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;

  const _NumberField({required this.controller, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _StatRow({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.body),
          Text(value, style: AppTextStyles.label.copyWith(color: color ?? AppColors.navy)),
        ],
      ),
    );
  }
}