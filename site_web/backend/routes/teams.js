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
  } catch {
    await fs.mkdir(path.dirname(DATA_FILE), { recursive: true });
    await fs.writeFile(DATA_FILE, '[]', 'utf8');
    return [];
  }
}

async function writeTeams(teams) {
  await fs.writeFile(DATA_FILE, JSON.stringify(teams, null, 2), 'utf8');
}

// Trouve la prochaine zone libre non encore COMPLETEE par cette equipe
// zonesCompleted = zones dont la question a ete repondue
function findNextZone(team, zones) {
  const done = new Set(team.zonesCompleted || []);
  for (let i = 0; i < zones.length; i++) {
    if (zones[i] === 0 && !done.has(i)) return i;
  }
  if (done.size >= zones.length) return null;
  return 'waiting';
}

async function cleanupZoneTimeouts() {
  try {
    const teams = await readTeams();
    const config = await readConfig();
    const now = Date.now();
    const zoneTimeout = config.zoneTimeout || DEFAULT_ZONE_TIMEOUT;
    let hasChanges = false;

    teams.forEach(team => {
      if (team.currentZone !== null && team.currentZone !== undefined && team.zoneEnteredAt) {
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
        team.status = 'active';
        team.waitingReason = null;
        team.zoneEnteredAt = new Date().toISOString();
        console.log(`✅ ${team.teamName} → Zone ${nextZone}`);
        hasChanges = true;
      }
    }

    if (hasChanges) {
      await writeTeams(teams);
      await writeConfig(config);
    }
  } catch (error) {
    console.error('❌ Erreur file d\'attente:', error);
  }
}

setInterval(cleanupZoneTimeouts, 30 * 1000);
setInterval(processWaitingQueue, 10 * 1000);

// GET /teams
router.get('/', async (req, res) => {
  try {
    const teams = await readTeams();
    res.json(teams.filter(t => t.status !== 'abandoned'));
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// GET /teams/:pin
router.get('/:pin', async (req, res) => {
  try {
    const teams = await readTeams();
    const team = teams.find(t => t.teamPin === req.params.pin);
    if (!team) return res.status(404).json({ error: 'Équipe non trouvée' });
    res.json(team);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// POST /teams
router.post('/', async (req, res) => {
  try {
    const { teamPin, teamName } = req.body;

    if (!teamPin || !teamName)
      return res.status(400).json({ error: 'teamPin et teamName requis' });
    if (teamPin.length !== 4 || !/^\d{4}$/.test(teamPin))
      return res.status(400).json({ error: 'Le PIN doit contenir 4 chiffres' });

    const teams = await readTeams();
    const config = await readConfig();

    if (teams.find(t => t.teamPin === teamPin))
      return res.status(409).json({ error: 'Ce PIN existe déjà' });
    if (teams.filter(t => t.status !== 'abandoned').length >= config.maxTeams)
      return res.status(400).json({ error: `Max équipes atteint (${config.maxTeams})` });

    const startZone = findNextZone({ zonesCompleted: [] }, config.zones);
    const isWaiting = startZone === 'waiting';

    const newTeam = {
      teamPin, teamName, members: 1,
      createdAt: new Date().toISOString(),
      status: isWaiting ? 'waiting' : 'active',
      waitingReason: isWaiting ? 'no_available_zone' : null,
      currentZone: isWaiting ? null : startZone,
      zonesCompleted: [],        // zones dont la question a ete repondue
      questionsCompleted: [],
      zoneEnteredAt: isWaiting ? null : new Date().toISOString(),
      timerSeconds: null,
      finishedAt: null,
      started: false,
      startedAt: null,
      abandoned: false,
    };

    if (!isWaiting) {
      config.zones[startZone] = teamPin;
      await writeConfig(config);
    }

    teams.push(newTeam);
    await writeTeams(teams);
    console.log(`✅ Équipe créée: ${teamName} (Zone: ${isWaiting ? 'attente' : startZone})`);
    res.status(201).json(newTeam);

  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// POST /teams/:pin/start
router.post('/:pin/start', async (req, res) => {
  try {
    const teams = await readTeams();
    const idx = teams.findIndex(t => t.teamPin === req.params.pin);
    if (idx === -1) return res.status(404).json({ error: 'Équipe non trouvée' });
    teams[idx].started = true;
    teams[idx].startedAt = new Date().toISOString();
    await writeTeams(teams);
    res.json({ success: true, team: teams[idx] });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// GET /teams/:pin/started
router.get('/:pin/started', async (req, res) => {
  try {
    const teams = await readTeams();
    const team = teams.find(t => t.teamPin === req.params.pin);
    if (!team) return res.status(404).json({ error: 'Équipe non trouvée' });
    res.json({ started: team.started || false, pin: req.params.pin });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// PATCH /teams/:pin/join
router.patch('/:pin/join', async (req, res) => {
  try {
    const teams = await readTeams();
    const idx = teams.findIndex(t => t.teamPin === req.params.pin);
    if (idx === -1) return res.status(404).json({ error: 'Équipe non trouvée' });
    teams[idx].members += 1;
    await writeTeams(teams);
    res.json(teams[idx]);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// PATCH /teams/:pin/progress
router.patch('/:pin/progress', async (req, res) => {
  try {
    const teams = await readTeams();
    const idx = teams.findIndex(t => t.teamPin === req.params.pin);
    if (idx === -1) return res.status(404).json({ error: 'Équipe non trouvée' });

    const team = teams[idx];
    const { statut, timerSeconds } = req.body;

    if (statut !== undefined) team.status = statut;
    if (timerSeconds != null && (!team.timerSeconds || timerSeconds > team.timerSeconds))
      team.timerSeconds = timerSeconds;
    if (statut === 'completed' && !team.finishedAt)
      team.finishedAt = new Date().toISOString();

    await writeTeams(teams);
    res.json(team);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// PATCH /teams/:pin/complete-question
router.patch('/:pin/complete-question', async (req, res) => {
  try {
    const { questionId, timerSeconds } = req.body;
    const teams = await readTeams();
    const config = await readConfig();
    const idx = teams.findIndex(t => t.teamPin === req.params.pin);
    if (idx === -1) return res.status(404).json({ error: 'Équipe non trouvée' });

    const team = teams[idx];

    // Enregistre la question
    if (questionId && !team.questionsCompleted.includes(questionId))
      team.questionsCompleted.push(questionId);

    // Timer
    if (timerSeconds != null && (!team.timerSeconds || timerSeconds > team.timerSeconds))
      team.timerSeconds = timerSeconds;

    // Marque la zone courante comme COMPLETEE
    const prevZone = team.currentZone;
    if (prevZone !== null && prevZone !== undefined) {
      if (!team.zonesCompleted) team.zonesCompleted = [];
      if (!team.zonesCompleted.includes(prevZone))
        team.zonesCompleted.push(prevZone);
      config.zones[prevZone] = 0;
    }
    team.currentZone = null;

    // Cherche la prochaine zone
    const nextZone = findNextZone(team, config.zones);

    if (nextZone === null) {
      team.status = 'completed';
      team.zoneEnteredAt = null;
      if (!team.finishedAt) {
        team.finishedAt = new Date().toISOString();
        console.log(`🏁 ${team.teamName} terminé ! Timer: ${team.timerSeconds}s`);
      }
      await writeTeams(teams);
      await writeConfig(config);
      return res.json({ completed: true, team });
    }

    if (nextZone === 'waiting') {
      team.status = 'waiting';
      team.waitingReason = 'all_zones_occupied';
      team.zoneEnteredAt = null;
      await writeTeams(teams);
      await writeConfig(config);
      return res.json({ waiting: true, message: 'Toutes les zones sont occupées.', team });
    }

    config.zones[nextZone] = team.teamPin;
    team.currentZone = nextZone;
    team.zoneEnteredAt = new Date().toISOString();

    await writeTeams(teams);
    await writeConfig(config);
    console.log(`➡️  ${team.teamName}: zone ${prevZone} → zone ${nextZone}`);
    res.json({ nextZone, team });

  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// POST /teams/:pin/abandon
router.post('/:pin/abandon', async (req, res) => {
  try {
    const teams = await readTeams();
    const config = await readConfig();
    const idx = teams.findIndex(t => t.teamPin === req.params.pin);
    if (idx === -1) return res.status(404).json({ error: 'Équipe non trouvée' });

    const team = teams[idx];
    if (team.currentZone !== null && team.currentZone !== undefined)
      config.zones[team.currentZone] = 0;

    team.status = 'abandoned';
    team.currentZone = null;
    team.zoneEnteredAt = null;
    team.abandoned = true;
    team.abandonedAt = new Date().toISOString();

    await writeTeams(teams);
    await writeConfig(config);
    console.log(`🚪 ${team.teamName} abandonné`);

    processWaitingQueue().catch(console.error);
    res.json({ success: true, team });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// DELETE /teams/:pin
router.delete('/:pin', async (req, res) => {
  try {
    const teams = await readTeams();
    const config = await readConfig();
    const idx = teams.findIndex(t => t.teamPin === req.params.pin);
    if (idx === -1) return res.status(404).json({ error: 'Équipe non trouvée' });

    const deleted = teams[idx];
    if (deleted.currentZone !== null && deleted.currentZone !== undefined)
      config.zones[deleted.currentZone] = 0;
    teams.splice(idx, 1);

    await writeTeams(teams);
    await writeConfig(config);
    processWaitingQueue().catch(console.error);
    res.json({ message: 'Équipe supprimée', team: deleted });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;