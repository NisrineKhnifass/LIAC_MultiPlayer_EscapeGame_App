const express = require('express');
const router = express.Router();
const fs = require('fs').promises;
const path = require('path');
const { readConfig, writeConfig } = require('./config');

const DATA_FILE = path.join(__dirname, '../data/teams.json');

const DEFAULT_ZONE_TIMEOUT = 30 * 60 * 1000;  // 30 minutes en ms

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
          console.log(`⏰ TIMEOUT: ${team.teamName} expulsée de zone ${team.currentZone} (${Math.floor(timeInZone / 60000)}min)`);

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
      console.log('✅ Timeouts nettoyés');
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
  
  if (team.visitedZones.length === zones.length) {
    return null;
  }
  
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

setInterval(cleanupZoneTimeouts, 30 * 1000);  // Toutes les 30 secondes
setInterval(processWaitingQueue, 10 * 1000);  // Toutes les 10 secondes

// GET /teams/:pin
router.get('/:pin', async (req, res) => {
  try {
    const { pin } = req.params;
    const teams = await readTeams();
    
    const team = teams.find(t => t.teamPin === pin);
    
    if (!team) {
      return res.status(404).json({ error: 'Équipe non trouvée' });
    }
    
    res.json(team);
  } catch (error) {
    console.error('❌ Erreur GET /teams/:pin:', error);
    res.status(500).json({ error: error.message });
  }
});

// POST /teams - Créer une nouvelle équipe
router.post('/', async (req, res) => {
  try {
    const { teamPin, teamName } = req.body;
    
    if (!teamPin || !teamName) {
      return res.status(400).json({ 
        error: 'teamPin et teamName requis' 
      });
    }
    
    if (teamPin.length !== 4 || !/^\d{4}$/.test(teamPin)) {
      return res.status(400).json({ 
        error: 'Le PIN doit contenir exactement 4 chiffres' 
      });
    }
    
    const teams = await readTeams();
    const config = await readConfig();
    
    // Vérifier collision de PIN
    const existingTeam = teams.find(t => t.teamPin === teamPin);
    if (existingTeam) {
      return res.status(409).json({ 
        error: 'Ce PIN existe déjà',
        suggestion: 'Générez un nouveau PIN'
      });
    }
    
    // Vérifier limite d'équipes
    if (teams.length >= config.maxTeams) {
      return res.status(400).json({ 
        error: `Nombre maximum d'équipes atteint (${config.maxTeams})` 
      });
    }
    
    // Assigner la première zone libre
    const startZone = findNextZone({ visitedZones: [] }, config.zones);
    
    if (startZone === 'waiting') {
      // Toutes les zones occupées → File d'attente
      const newTeam = {
        teamPin,
        teamName,
        members: 1,
        createdAt: new Date().toISOString(),
        status: 'waiting',
        waitingReason: 'no_available_zone',
        currentZone: null,
        visitedZones: [],
        questionsCompleted: [],
        zoneEnteredAt: null,
      };
      
      teams.push(newTeam);
      await writeTeams(teams);
      
      console.log(`⏳ Équipe ${teamName} en file d'attente (PIN: ${teamPin})`);
      return res.status(201).json({
        ...newTeam,
        message: 'Équipe créée en file d\'attente. Vous serez assigné à une zone dès qu\'une se libère.'
      });
    }
    
    // Créer la nouvelle équipe avec zone
    const newTeam = {
      teamPin,
      teamName,
      members: 1,
      createdAt: new Date().toISOString(),
      status: 'active',
      currentZone: startZone,
      visitedZones: [startZone],
      questionsCompleted: [],
      zoneEnteredAt: new Date().toISOString(),  // ⬅️ NOUVEAU
    };
    
    // Marquer la zone comme occupée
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

// PATCH /teams/:pin/join - Rejoindre une équipe
router.patch('/:pin/join', async (req, res) => {
  try {
    const { pin } = req.params;
    const teams = await readTeams();
    
    const teamIndex = teams.findIndex(t => t.teamPin === pin);
    
    if (teamIndex === -1) {
      return res.status(404).json({ error: 'Équipe non trouvée' });
    }
    
    teams[teamIndex].members += 1;
    
    await writeTeams(teams);
    
    console.log(`✅ Membre ajouté à ${teams[teamIndex].teamName} (${teams[teamIndex].members} membres)`);
    res.json(teams[teamIndex]);
    
  } catch (error) {
    console.error('❌ Erreur PATCH /teams/:pin/join:', error);
    res.status(500).json({ error: error.message });
  }
});

// PATCH /teams/:pin/complete-question - Terminer une question
router.patch('/:pin/complete-question', async (req, res) => {
  try {
    const { pin } = req.params;
    const { questionId } = req.body;
    
    const teams = await readTeams();
    const config = await readConfig();
    
    const teamIndex = teams.findIndex(t => t.teamPin === pin);
    
    if (teamIndex === -1) {
      return res.status(404).json({ error: 'Équipe non trouvée' });
    }
    
    const team = teams[teamIndex];
    
    // Ajoute la question complétée
    if (questionId && !team.questionsCompleted.includes(questionId)) {
      team.questionsCompleted.push(questionId);
    }
    
    // ⬇️ SOLUTION 1 : Libère IMMÉDIATEMENT la zone actuelle
    if (team.currentZone !== null) {
      config.zones[team.currentZone] = 0;
      console.log(`🔓 Zone ${team.currentZone} libérée par ${team.teamName}`);
    }
    
    // Trouve la prochaine zone
    const nextZone = findNextZone(team, config.zones);
    
    // Cas 1: Toutes les zones visitées → Victoire !
    if (nextZone === null) {
      team.status = 'completed';
      team.currentZone = null;
      team.zoneEnteredAt = null;
      
      await writeTeams(teams);
      await writeConfig(config);
      
      console.log(`🎉 Équipe ${team.teamName} a terminé le jeu !`);
      return res.json({ 
        completed: true,
        message: 'Félicitations ! Vous avez terminé toutes les zones !',
        team 
      });
    }
    
    // Cas 2: Zones disponibles mais toutes occupées → File d'attente
    if (nextZone === 'waiting') {
      team.status = 'waiting';
      team.waitingReason = 'all_zones_occupied';
      team.currentZone = null;
      team.zoneEnteredAt = null;
      
      await writeTeams(teams);
      await writeConfig(config);
      
      console.log(`⏳ Équipe ${team.teamName} en file d'attente`);
      return res.json({
        waiting: true,
        message: 'Toutes les zones sont occupées. Vous serez assigné automatiquement dès qu\'une se libère.',
        team
      });
    }
    
    // Cas 3: Zone disponible → Assigne
    config.zones[nextZone] = team.teamPin;
    team.currentZone = nextZone;
    team.visitedZones.push(nextZone);
    team.zoneEnteredAt = new Date().toISOString();  // ⬅️ NOUVEAU
    
    await writeTeams(teams);
    await writeConfig(config);
    
    console.log(`➡️ Équipe ${team.teamName}: Zone ${team.visitedZones[team.visitedZones.length - 2] || 'début'} → Zone ${nextZone}`);
    
    res.json({ 
      nextZone,
      message: `Direction zone ${nextZone} !`,
      team 
    });
    
  } catch (error) {
    console.error('❌ Erreur PATCH /teams/:pin/complete-question:', error);
    res.status(500).json({ error: error.message });
  }
});

// GET /teams - Liste toutes les équipes
router.get('/', async (req, res) => {
  try {
    const teams = await readTeams();
    res.json(teams);
  } catch (error) {
    console.error('❌ Erreur GET /teams:', error);
    res.status(500).json({ error: error.message });
  }
});

// DELETE /teams/:pin - Supprimer une équipe
router.delete('/:pin', async (req, res) => {
  try {
    const { pin } = req.params;
    const teams = await readTeams();
    const config = await readConfig();
    
    const teamIndex = teams.findIndex(t => t.teamPin === pin);
    
    if (teamIndex === -1) {
      return res.status(404).json({ error: 'Équipe non trouvée' });
    }
    
    const deletedTeam = teams[teamIndex];
    
    // Libère la zone occupée
    if (deletedTeam.currentZone !== null) {
      config.zones[deletedTeam.currentZone] = 0;
    }
    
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

router.post('/:pin/start', async (req, res) => {
    const { pin } = req.params;
    
    try {
        const teams = await readTeams();  // Utilise votre fonction async existante
        const teamIndex = teams.findIndex(t => t.teamPin === pin);
        
        if (teamIndex === -1) {
            return res.status(404).json({ error: 'Équipe non trouvée' });
        }

        // Ajouter le champ started à l'équipe
        teams[teamIndex] = {
            ...teams[teamIndex],  // Garde toutes les données existantes
            started: true,
            startedAt: new Date().toISOString()
        };

        await writeTeams(teams);  // Utilise votre fonction async existante
        
        console.log(`✅ Partie démarrée pour ${teams[teamIndex].teamName} (PIN: ${pin})`);
        
        res.json({ 
            success: true, 
            message: 'Partie démarrée',
            team: {
                teamPin: teams[teamIndex].teamPin,
                teamName: teams[teamIndex].teamName,
                started: true
            }
        });
        
    } catch (error) {
        console.error('❌ Erreur POST /teams/:pin/start:', error);
        res.status(500).json({ error: error.message });
    }
});
router.get('/:pin/started', async (req, res) => {
    const { pin } = req.params;
    
    try {
        const teams = await readTeams();  // Utilise votre fonction async
        const team = teams.find(t => t.teamPin === pin);
        
        if (!team) {
            return res.status(404).json({ error: 'Équipe non trouvée' });
        }

        res.json({ 
            started: team.started || false,  // false par défaut si le champ n'existe pas
            pin: pin 
        });
        
    } catch (error) {
        console.error('❌ Erreur GET /teams/:pin/started:', error);
        res.status(500).json({ error: error.message });
    }
});

module.exports = router;