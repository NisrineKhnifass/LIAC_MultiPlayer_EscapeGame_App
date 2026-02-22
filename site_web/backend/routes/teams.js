const express = require('express');
const router = express.Router();
const fs = require('fs').promises;
const path = require('path');

// Chemin du fichier teams.json
const DATA_FILE = path.join(__dirname, '../data/teams.json');

// Lit toutes les équipes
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

// Écrit les équipes
async function writeTeams(teams) {
  await fs.writeFile(DATA_FILE, JSON.stringify(teams, null, 2), 'utf8');
  console.log('✅ Équipes sauvegardées');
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
    
    // Validation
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
    
    // Vérifier collision de PIN
    const existingTeam = teams.find(t => t.teamPin === teamPin);
    if (existingTeam) {
      return res.status(409).json({ 
        error: 'Ce PIN existe déjà',
        suggestion: 'Générez un nouveau PIN'
      });
    }
    
    // Créer la nouvelle équipe
    const newTeam = {
      teamPin,
      teamName,
      members: 1,  // Commence avec 1 membre (le créateur)
      createdAt: new Date().toISOString(),
      status: 'active'
    };
    
    teams.push(newTeam);
    await writeTeams(teams);
    
    console.log(`✅ Équipe créée: ${teamName} (PIN: ${teamPin})`);
    res.status(201).json(newTeam);
    
  } catch (error) {
    console.error('❌ Erreur POST /teams:', error);
    res.status(500).json({ error: error.message });
  }
});

// PATCH /teams/:pin/join - Rejoindre une équipe (incrémente members)
router.patch('/:pin/join', async (req, res) => {
  try {
    const { pin } = req.params;
    const teams = await readTeams();
    
    const teamIndex = teams.findIndex(t => t.teamPin === pin);
    
    if (teamIndex === -1) {
      return res.status(404).json({ error: 'Équipe non trouvée' });
    }
    
    // Incrémente le nombre de membres
    teams[teamIndex].members += 1;
    
    await writeTeams(teams);
    
    console.log(`✅ Membre ajouté à l'équipe ${teams[teamIndex].teamName} (${teams[teamIndex].members} membres)`);
    res.json(teams[teamIndex]);
    
  } catch (error) {
    console.error('❌ Erreur PATCH /teams/:pin/join:', error);
    res.status(500).json({ error: error.message });
  }
});

// GET /teams - Liste toutes les équipes (pour debug/admin)
router.get('/', async (req, res) => {
  try {
    const teams = await readTeams();
    res.json(teams);
  } catch (error) {
    console.error('❌ Erreur GET /teams:', error);
    res.status(500).json({ error: error.message });
  }
});

// DELETE /teams/:pin - Supprimer une équipe (pour cleanup)
router.delete('/:pin', async (req, res) => {
  try {
    const { pin } = req.params;
    const teams = await readTeams();
    
    const teamIndex = teams.findIndex(t => t.teamPin === pin);
    
    if (teamIndex === -1) {
      return res.status(404).json({ error: 'Équipe non trouvée' });
    }
    
    const deletedTeam = teams.splice(teamIndex, 1)[0];
    await writeTeams(teams);
    
    console.log(`🗑️ Équipe supprimée: ${deletedTeam.teamName}`);
    res.json({ message: 'Équipe supprimée', team: deletedTeam });
    
  } catch (error) {
    console.error('❌ Erreur DELETE /teams/:pin:', error);
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;