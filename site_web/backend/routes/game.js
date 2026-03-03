const express = require('express');
const router = express.Router();
const fs = require('fs').promises;
const path = require('path');

const TEAMS_FILE = path.join(__dirname, '../data/teams.json');
const CONFIG_FILE = path.join(__dirname, '../data/config.json');

// POST /game/start - Démarrer une nouvelle session de jeu
router.post('/start', async (req, res) => {
  try {
    const { totalZones, zoneTimeout } = req.body;

    // Validation
    if (!totalZones || totalZones < 3) {
      return res.status(400).json({
        error: 'totalZones doit être >= 3'
      });
    }

    // Timeout en minutes (défaut 30 min)
    const timeoutMs = zoneTimeout ? zoneTimeout * 60 * 1000 : 30 * 60 * 1000;

    // Réinitialise la configuration
    // ⬇️ FORMULE: maxTeams = ⌊2Z/3⌋
    const maxTeams = Math.floor((2 * totalZones) / 3);
    const config = {
      totalZones: totalZones,
      maxTeams: maxTeams,
      zoneTimeout: timeoutMs,
      zones: new Array(totalZones).fill(0)
    };

    // Vide toutes les équipes
    const teams = [];

    // Sauvegarde
    await fs.writeFile(CONFIG_FILE, JSON.stringify(config, null, 2), 'utf8');
    await fs.writeFile(TEAMS_FILE, JSON.stringify(teams, null, 2), 'utf8');

    console.log('🎮 NOUVELLE SESSION DÉMARRÉE');
    console.log(`   - ${totalZones} zones disponibles`);
    console.log(`   - Max ${maxTeams} équipes`);
    console.log(`   - Timeout zone: ${zoneTimeout || 30} minutes`);
    console.log(`   - Zones: ${JSON.stringify(config.zones)}`);
    console.log(`   - Équipes: []`);

    res.json({
      message: 'Nouvelle session démarrée',
      config,
      teams
    });

  } catch (error) {
    console.error('❌ Erreur POST /game/start:', error);
    res.status(500).json({ error: error.message });
  }
});

// POST /game/reset - Réinitialiser uniquement les zones (garde les équipes)
router.post('/reset', async (req, res) => {
  try {
    // Lit la config actuelle
    const configData = await fs.readFile(CONFIG_FILE, 'utf8');
    const config = JSON.parse(configData);
    
    // Réinitialise UNIQUEMENT les zones
    config.zones = new Array(config.totalZones).fill(0);  // ⬅️ Toutes VIDES
    
    // Lit les équipes et remet currentZone à null
    const teamsData = await fs.readFile(TEAMS_FILE, 'utf8');
    const teams = JSON.parse(teamsData);
    
    teams.forEach(team => {
      team.currentZone = null;
      team.visitedZones = [];
      team.questionsCompleted = [];
      team.status = 'waiting';
    });
    
    // Sauvegarde
    await fs.writeFile(CONFIG_FILE, JSON.stringify(config, null, 2), 'utf8');
    await fs.writeFile(TEAMS_FILE, JSON.stringify(teams, null, 2), 'utf8');
    
    console.log('🔄 ZONES RÉINITIALISÉES');
    console.log(`   - Zones: ${JSON.stringify(config.zones)}`);
    console.log(`   - ${teams.length} équipes en attente`);
    
    res.json({
      message: 'Zones réinitialisées',
      config,
      teams
    });
    
  } catch (error) {
    console.error('❌ Erreur POST /game/reset:', error);
    res.status(500).json({ error: error.message });
  }
});

// GET /game/status - Voir l'état actuel du jeu
router.get('/status', async (req, res) => {
  try {
    const configData = await fs.readFile(CONFIG_FILE, 'utf8');
    const config = JSON.parse(configData);
    
    const teamsData = await fs.readFile(TEAMS_FILE, 'utf8');
    const teams = JSON.parse(teamsData);
    
    // Statistiques
    const activeTeams = teams.filter(t => t.status === 'active' || t.status === 'playing').length;
    const completedTeams = teams.filter(t => t.status === 'completed').length;
    const occupiedZones = config.zones.filter(z => z !== 0).length;
    const freeZones = config.zones.filter(z => z === 0).length;
    
    res.json({
      config,
      teams,
      stats: {
        totalTeams: teams.length,
        activeTeams,
        completedTeams,
        occupiedZones,
        freeZones,
        totalZones: config.totalZones
      }
    });
    
  } catch (error) {
    console.error('❌ Erreur GET /game/status:', error);
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;