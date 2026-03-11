const express = require('express');
const router = express.Router();
const fs = require('fs').promises;
const path = require('path');
const { readConfig, writeConfig } = require('./config');

const DATA_FILE = path.join(__dirname, '../data/teams.json');
const DEFAULT_ZONE_TIMEOUT = 30 * 60 * 1000;

async function readTeams() {
  try {
    const data = await fs.readFile(DATA_FILE, 'utf8');
    return JSON.parse(data);
  } catch (error) {
    console.log('⚠️ Fichier teams.json non trouvé, création...');
    await fs.mkdir(path.dirname(DATA_FILE), { recursive: true });
    await fs.writeFile(DATA_FILE, '[]', 'utf8');
    return [];
  }
}

async function writeTeams(teams) {
  await fs.writeFile(DATA_FILE, JSON.stringify(teams, null, 2), 'utf8');
  console.log('✅ Équipes sauvegardées');
}

async function cleanupZoneTimeouts() {
  try {
    const teams = await readTeams();
    const config = await readConfig();
    const now = Date.now();
    const zoneTimeout = config.zoneTimeout || DEFAULT_ZONE_TIMEOUT;
    let hasChanges = false;

    teams.forEach(team => {
      if (team.currentZone !== null && team.zoneEnteredAt) {
        const timeInZone = now - new Date(team.zoneEnteredAt).getTime();
        if (timeInZone > zoneTimeout) {
          console.log(`⏰ TIMEOUT: ${team.teamName} expulsée de zone ${team.currentZone}`);
          config.zones[team.currentZone] = 0;
          team.status = 'waiting';
          team.waitingReason = 'timeout';
          team.currentZone = null;
          team.zoneEnteredAt = null;
          hasChanges = true;
        }
      }
    });

    if (hasChanges) {
      await writeTeams(teams);
      await writeConfig(config);
    }
  } catch (error) {
    console.error('❌ Erreur cleanup timeouts:', error);
  }
}

function findNextZone(team, zones) {
  for (let i = 0; i < zones.length; i++) {
    if (zones[i] === 0 && !team.visitedZones.includes(i)) {
      return i;
    }
  }
  if (team.visitedZones.length === zones.length) return null;
  return 'waiting';
}

async function processWaitingQueue() {
  try {
    const teams = await readTeams();
    const config = await readConfig();
    let hasChanges = false;

    const waitingTeams = teams.filter(t => t.status === 'waiting');
    for (const team of waitingTeams) {
      const nextZone = findNextZone(team, config.zones);
      if (typeof nextZone === 'number') {
        config.zones[nextZone] = team.teamPin;
        team.currentZone = nextZone;
        team.visitedZones.push(nextZone);
        team.status = 'active';
        team.waitingReason = null;
        team.zoneEnteredAt = new Date().toISOString();
        console.log(`✅ ${team.teamName} sort de la file d'attente → Zone ${nextZone}`);
        hasChanges = true;
      }
    }

    if (hasChanges) {
      await writeTeams(teams);
      await writeConfig(config);
    }
  } catch (error) {
    console.error('❌ Erreur traitement file d\'attente:', error);
  }
}

setInterval(cleanupZoneTimeouts, 30 * 1000);
setInterval(processWaitingQueue, 10 * 1000);

// ─────────────────────────────────────────────────────────────────────────────
// GET /teams
// ─────────────────────────────────────────────────────────────────────────────
router.get('/', async (req, res) => {
  try {
    const teams = await readTeams();
    res.json(teams);
  } catch (error) {
    console.error('❌ Erreur GET /teams:', error);
    res.status(500).json({ error: error.message });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /teams/:pin
// ─────────────────────────────────────────────────────────────────────────────
router.get('/:pin', async (req, res) => {
  try {
    const { pin } = req.params;
    const teams = await readTeams();
    const team = teams.find(t => t.teamPin === pin);
    if (!team) return res.status(404).json({ error: 'Équipe non trouvée' });
    res.json(team);
  } catch (error) {
    console.error('❌ Erreur GET /teams/:pin:', error);
    res.status(500).json({ error: error.message });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// POST /teams - Créer une nouvelle équipe
// ─────────────────────────────────────────────────────────────────────────────
router.post('/', async (req, res) => {
  try {
    const { teamPin, teamName } = req.body;

    if (!teamPin || !teamName) {
      return res.status(400).json({ error: 'teamPin et teamName requis' });
    }
    if (teamPin.length !== 4 || !/^\d{4}$/.test(teamPin)) {
      return res.status(400).json({ error: 'Le PIN doit contenir exactement 4 chiffres' });
    }

    const teams = await readTeams();
    const config = await readConfig();

    if (teams.find(t => t.teamPin === teamPin)) {
      return res.status(409).json({ error: 'Ce PIN existe déjà' });
    }
    if (teams.length >= config.maxTeams) {
      return res.status(400).json({ error: `Nombre maximum d'équipes atteint (${config.maxTeams})` });
    }

    const startZone = findNextZone({ visitedZones: [] }, config.zones);

    if (startZone === 'waiting') {
      const newTeam = {
        teamPin, teamName, members: 1,
        createdAt: new Date().toISOString(),
        status: 'waiting', waitingReason: 'no_available_zone',
        currentZone: null, visitedZones: [], questionsCompleted: [],
        zoneEnteredAt: null,
        timerSeconds: null,   // ← pas encore commencé
        finishedAt: null,
      };
      teams.push(newTeam);
      await writeTeams(teams);
      return res.status(201).json({ ...newTeam, message: 'Équipe en file d\'attente.' });
    }

    const newTeam = {
      teamPin, teamName, members: 1,
      createdAt: new Date().toISOString(),
      status: 'active',
      currentZone: startZone,
      visitedZones: [startZone],
      questionsCompleted: [],
      zoneEnteredAt: new Date().toISOString(),
      timerSeconds: null,   // ← sera mis à jour par /progress
      finishedAt: null,
    };

    config.zones[startZone] = teamPin;
    teams.push(newTeam);
    await writeTeams(teams);
    await writeConfig(config);

    console.log(`✅ Équipe créée: ${teamName} (PIN: ${teamPin}, Zone: ${startZone})`);
    res.status(201).json(newTeam);

  } catch (error) {
    console.error('❌ Erreur POST /teams:', error);
    res.status(500).json({ error: error.message });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// PATCH /teams/:pin/progress  ← NOUVELLE ROUTE (manquait dans ton backend !)
// Reçoit { zone, statut, indicesRecuperes, timerSeconds } depuis Flutter
// ─────────────────────────────────────────────────────────────────────────────
router.patch('/:pin/progress', async (req, res) => {
  try {
    const { pin } = req.params;
    const { zone, statut, indicesRecuperes, timerSeconds } = req.body;

    const teams = await readTeams();
    const teamIndex = teams.findIndex(t => t.teamPin === pin);

    if (teamIndex === -1) {
      return res.status(404).json({ error: 'Équipe non trouvée' });
    }

    const team = teams[teamIndex];

    // Met à jour les champs envoyés par Flutter
    if (zone !== undefined)             team.currentZone        = zone;
    if (statut !== undefined)           team.status             = statut;
    if (indicesRecuperes !== undefined) team.indicesRecuperes   = indicesRecuperes;

    // ✅ Sauvegarde du timer — toujours garder le plus grand (progression)
    if (timerSeconds !== undefined && timerSeconds !== null) {
      // On ne remplace que si le nouveau timer est plus grand
      // (évite qu'un refresh tardif écrase la vraie valeur finale)
      if (!team.timerSeconds || timerSeconds > team.timerSeconds) {
        team.timerSeconds = timerSeconds;
      }
    }

    // Si la partie vient de se terminer, on enregistre l'heure de fin
    if (statut === 'completed' && !team.finishedAt) {
      team.finishedAt = new Date().toISOString();
      console.log(`🏁 ${team.teamName} a terminé en ${timerSeconds}s`);
    }

    await writeTeams(teams);

    console.log(`📊 Progress ${team.teamName}: zone=${zone}, timer=${timerSeconds}s, statut=${statut}`);
    res.json(team);

  } catch (error) {
    console.error('❌ Erreur PATCH /teams/:pin/progress:', error);
    res.status(500).json({ error: error.message });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// PATCH /teams/:pin/complete-question
// ─────────────────────────────────────────────────────────────────────────────
router.patch('/:pin/complete-question', async (req, res) => {
  try {
    const { pin } = req.params;
    const { questionId, timerSeconds } = req.body;  // ← timerSeconds ajouté

    const teams = await readTeams();
    const config = await readConfig();
    const teamIndex = teams.findIndex(t => t.teamPin === pin);

    if (teamIndex === -1) {
      return res.status(404).json({ error: 'Équipe non trouvée' });
    }

    const team = teams[teamIndex];

    if (questionId && !team.questionsCompleted.includes(questionId)) {
      team.questionsCompleted.push(questionId);
    }

    // ✅ Sauvegarde du timer à chaque question complétée
    if (timerSeconds !== undefined && timerSeconds !== null) {
      if (!team.timerSeconds || timerSeconds > team.timerSeconds) {
        team.timerSeconds = timerSeconds;
      }
    }

    if (team.currentZone !== null) {
      config.zones[team.currentZone] = 0;
    }

    const nextZone = findNextZone(team, config.zones);

    if (nextZone === null) {
      // ✅ Partie terminée : on fixe le timer final
      team.status = 'completed';
      team.currentZone = null;
      team.zoneEnteredAt = null;
      if (!team.finishedAt) {
        team.finishedAt = new Date().toISOString();
        console.log(`🏁 ${team.teamName} a terminé le jeu ! Timer final: ${team.timerSeconds}s`);
      }

      await writeTeams(teams);
      await writeConfig(config);

      return res.json({ completed: true, message: 'Félicitations !', team });
    }

    if (nextZone === 'waiting') {
      team.status = 'waiting';
      team.waitingReason = 'all_zones_occupied';
      team.currentZone = null;
      team.zoneEnteredAt = null;

      await writeTeams(teams);
      await writeConfig(config);

      return res.json({ waiting: true, message: 'File d\'attente...', team });
    }

    config.zones[nextZone] = team.teamPin;
    team.currentZone = nextZone;
    team.visitedZones.push(nextZone);
    team.zoneEnteredAt = new Date().toISOString();

    await writeTeams(teams);
    await writeConfig(config);

    res.json({ nextZone, message: `Direction zone ${nextZone} !`, team });

  } catch (error) {
    console.error('❌ Erreur PATCH /teams/:pin/complete-question:', error);
    res.status(500).json({ error: error.message });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// PATCH /teams/:pin/join
// ─────────────────────────────────────────────────────────────────────────────
router.patch('/:pin/join', async (req, res) => {
  try {
    const { pin } = req.params;
    const teams = await readTeams();
    const teamIndex = teams.findIndex(t => t.teamPin === pin);
    if (teamIndex === -1) return res.status(404).json({ error: 'Équipe non trouvée' });
    teams[teamIndex].members += 1;
    await writeTeams(teams);
    res.json(teams[teamIndex]);
  } catch (error) {
    console.error('❌ Erreur PATCH /teams/:pin/join:', error);
    res.status(500).json({ error: error.message });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// DELETE /teams/:pin
// ─────────────────────────────────────────────────────────────────────────────
router.delete('/:pin', async (req, res) => {
  try {
    const { pin } = req.params;
    const teams = await readTeams();
    const config = await readConfig();
    const teamIndex = teams.findIndex(t => t.teamPin === pin);
    if (teamIndex === -1) return res.status(404).json({ error: 'Équipe non trouvée' });

    const deletedTeam = teams[teamIndex];
    if (deletedTeam.currentZone !== null) config.zones[deletedTeam.currentZone] = 0;
    teams.splice(teamIndex, 1);

    await writeTeams(teams);
    await writeConfig(config);
    await processWaitingQueue();

    console.log(`🗑️ Équipe supprimée: ${deletedTeam.teamName}`);
    res.json({ message: 'Équipe supprimée', team: deletedTeam });
  } catch (error) {
    console.error('❌ Erreur DELETE /teams/:pin:', error);
    res.status(500).json({ error: error.message });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// POST /teams/:pin/start
// ─────────────────────────────────────────────────────────────────────────────
router.post('/:pin/start', async (req, res) => {
  try {
    const { pin } = req.params;
    const teams = await readTeams();
    const teamIndex = teams.findIndex(t => t.teamPin === pin);
    if (teamIndex === -1) return res.status(404).json({ error: 'Équipe non trouvée' });

    teams[teamIndex] = {
      ...teams[teamIndex],
      started: true,
      startedAt: new Date().toISOString(),
    };

    await writeTeams(teams);
    res.json({ success: true, message: 'Partie démarrée', team: teams[teamIndex] });
  } catch (error) {
    console.error('❌ Erreur POST /teams/:pin/start:', error);
    res.status(500).json({ error: error.message });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /teams/:pin/started
// ─────────────────────────────────────────────────────────────────────────────
router.get('/:pin/started', async (req, res) => {
  try {
    const { pin } = req.params;
    const teams = await readTeams();
    const team = teams.find(t => t.teamPin === pin);
    if (!team) return res.status(404).json({ error: 'Équipe non trouvée' });
    res.json({ started: team.started || false, pin });
  } catch (error) {
    console.error('❌ Erreur GET /teams/:pin/started:', error);
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;