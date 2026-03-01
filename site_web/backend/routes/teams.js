const express = require('express');
const router = express.Router();
const fs = require('fs').promises;
const path = require('path');
const { readConfig, writeConfig } = require('./config');

const DATA_FILE = path.join(__dirname, '../data/teams.json');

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

// Trouve la prochaine zone libre non visitée
function findNextZone(team, zones) {
  for (let i = 0; i < zones.length; i++) {
    if (zones[i] === 0 && !team.visitedZones.includes(i)) {
      return i;
    }
  }
  return null; // Toutes les zones visitées
}

// GET /teams/:pin - Vérifier si un PIN existe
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
    
    if (startZone === null) {
      return res.status(400).json({ 
        error: 'Aucune zone disponible' 
      });
    }
    
    // Créer la nouvelle équipe
    const newTeam = {
      teamPin,
      teamName,
      members: 1,
      createdAt: new Date().toISOString(),
      status: 'active',
      currentZone: startZone,
      visitedZones: [startZone],
      questionsCompleted: []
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

// PATCH /teams/:pin/complete-question - Terminer une question et passer à la zone suivante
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
    
    // Libère la zone actuelle
    if (team.currentZone !== null) {
      config.zones[team.currentZone] = 0;
    }
    
    // Trouve la prochaine zone libre non visitée
    const nextZone = findNextZone(team, config.zones);
    
    if (nextZone === null) {
      // Toutes les zones visitées - partie terminée !
      team.status = 'completed';
      team.currentZone = null;
      
      await writeTeams(teams);
      await writeConfig(config);
      
      console.log(`🎉 Équipe ${team.teamName} a terminé le jeu !`);
      return res.json({ 
        completed: true,
        message: 'Félicitations ! Vous avez terminé toutes les zones !',
        team 
      });
    }
    
    // Assigne la nouvelle zone
    config.zones[nextZone] = team.teamPin;
    team.currentZone = nextZone;
    team.visitedZones.push(nextZone);
    
    await writeTeams(teams);
    await writeConfig(config);
    
    console.log(`➡️ Équipe ${team.teamName}: Zone ${team.visitedZones[team.visitedZones.length - 2]} → Zone ${nextZone}`);
    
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
    
    // Libère la zone occupée par cette équipe
    if (deletedTeam.currentZone !== null) {
      config.zones[deletedTeam.currentZone] = 0;
    }
    
    teams.splice(teamIndex, 1);
    
    await writeTeams(teams);
    await writeConfig(config);
    
    console.log(`🗑️ Équipe supprimée: ${deletedTeam.teamName}`);
    res.json({ message: 'Équipe supprimée', team: deletedTeam });
    
  } catch (error) {
    console.error('❌ Erreur DELETE /teams/:pin:', error);
    res.status(500).json({ error: error.message });
  }
});
// PATCH /teams/:pin/progress - Mettre à jour la progression
router.patch('/:pin/progress', async (req, res) => {
  try {
    const { pin } = req.params;
    const { zone, statut, indicesRecuperes } = req.body;
    const teams = await readTeams();
    const index = teams.findIndex(t => t.teamPin === pin);
    if (index === -1) return res.status(404).json({ error: 'Équipe non trouvée' });

    teams[index].zone = zone ?? teams[index].zone ?? 0;
    teams[index].statut = statut ?? teams[index].statut ?? 'en_cours';
    teams[index].indicesRecuperes = indicesRecuperes ?? teams[index].indicesRecuperes ?? [];
    teams[index].derniereActivite = new Date().toISOString();
    teams[index].timerSeconds = req.body.timerSeconds ?? teams[index].timerSeconds ?? 0;
    
    await writeTeams(teams);
    res.json(teams[index]);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});
module.exports = router;