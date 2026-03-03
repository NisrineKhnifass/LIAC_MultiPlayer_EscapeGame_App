const express = require('express');
const router = express.Router();
const fs = require('fs').promises;
const path = require('path');

const CONFIG_FILE = path.join(__dirname, '../data/config.json');

// Timeout par défaut (30 minutes en ms)
const DEFAULT_ZONE_TIMEOUT = 30 * 60 * 1000;

// Lit la config
async function readConfig() {
  try {
    const data = await fs.readFile(CONFIG_FILE, 'utf8');
    const config = JSON.parse(data);
    // Assure que zoneTimeout existe
    if (!config.zoneTimeout) {
      config.zoneTimeout = DEFAULT_ZONE_TIMEOUT;
    }
    return config;
  } catch (error) {
    console.log('⚠️ Fichier config.json non trouvé, création...');
    const defaultConfig = {
      totalZones: 10,
      maxTeams: 8,
      zoneTimeout: DEFAULT_ZONE_TIMEOUT,
      zones: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    };
    await fs.mkdir(path.dirname(CONFIG_FILE), { recursive: true });
    await fs.writeFile(CONFIG_FILE, JSON.stringify(defaultConfig, null, 2), 'utf8');
    return defaultConfig;
  }
}

// Écrit la config
async function writeConfig(config) {
  await fs.writeFile(CONFIG_FILE, JSON.stringify(config, null, 2), 'utf8');
  console.log('✅ Configuration sauvegardée');
}

// GET /config - Récupérer la configuration
router.get('/', async (req, res) => {
  try {
    const config = await readConfig();
    res.json(config);
  } catch (error) {
    console.error('❌ Erreur GET /config:', error);
    res.status(500).json({ error: error.message });
  }
});

// POST /config/zones - Configurer le nombre de zones (ADMIN)
router.post('/zones', async (req, res) => {
  try {
    const { totalZones } = req.body;
    
    if (!totalZones || totalZones < 3) {
      return res.status(400).json({ 
        error: 'totalZones doit être >= 3' 
      });
    }
    
    const config = await readConfig();
    
    config.totalZones = totalZones;
    config.maxTeams = Math.floor((2 * totalZones) / 3);  
      
    // Réinitialise le tableau des zones (toutes libres)
    config.zones = new Array(totalZones).fill(0);
    
    await writeConfig(config);
    
    console.log(`⚙️ Configuration: ${totalZones} zones, max ${config.maxTeams} équipes`);
    res.json(config);
    
  } catch (error) {
    console.error('❌ Erreur POST /config/zones:', error);
    res.status(500).json({ error: error.message });
  }
});

// POST /config/reset - Réinitialiser toutes les zones (ADMIN)
router.post('/reset', async (req, res) => {
  try {
    const config = await readConfig();
    
    // Remet toutes les zones à 0
    config.zones = new Array(config.totalZones).fill(0);
    
    await writeConfig(config);
    
    console.log('🔄 Zones réinitialisées');
    res.json(config);
    
  } catch (error) {
    console.error('❌ Erreur POST /config/reset:', error);
    res.status(500).json({ error: error.message });
  }
});

module.exports = router;
module.exports.readConfig = readConfig;
module.exports.writeConfig = writeConfig;