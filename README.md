# LIAC – Escape Game Interactif par QR Code

![Status](https://img.shields.io/badge/status-MVP1-success)
![Version](https://img.shields.io/badge/version-1.0-blue)

## What is LIAC?

LIAC is an interactive QR-code escape game built for a club. Players scan QR codes placed around a physical space to progress through a series of riddles and questions. Each zone unlocks the next after a correct answer, creating a competitive multi-team race through the course. The experience is managed in real time by an administrator through a dedicated web panel.

---

## Plateformes Disponibles

Les deux interfaces sont accessibles en ligne via GitLab Pages :

| Interface | Description | Lien |
|-----------|-------------|------|
| **Application Joueur** | Interface de jeu interactive pour les participants | [https://liac-00fb92.gitlab.io/](https://liac-00fb92.gitlab.io/) |
| **Panneau Administrateur** | Gestion et configuration du parcours | [https://liac-00fb92.gitlab.io/site_web/](https://liac-00fb92.gitlab.io/site_web/) |

---

## Fonctionnalités

### Application Joueur
- Interface web progressive responsive
- Système de lecture QR codes
- Parcours interactif avec énigmes
- Expérience utilisateur fluide 

### Interface Administrateur
- Gestion des questions et énigmes
- Génération et gestion des QR codes
- Configuration des contenus du parcours
- Tableau de bord de suivi

### Version Actuelle (MVP1)
Une première version fonctionnelle illustrant le **déroulement complet du jeu** est déjà disponible et testable.

---

## Démonstration

Une vidéo de démonstration complète du système est disponible :

**[Voir la vidéo de démonstration](https://wetransfer.com/downloads/efa2be5854909495bc70e7caacc572c720260210073928/a1ed9483d9974d0404db8427203e8bee20260210074350/6a9b6f)**

---

## Déploiement

Le projet est déployé automatiquement via **GitLab Pages** avec la structure suivante :
```
liac
├── app/ 
    ├── lib
    └── ...           # Application joueur (racine)
├── ...
└── site_web/              # Site administrateur
    ├── backend
    └── frontend
    └── ...  
```

### Architecture
- **Application du jeu** : accessible depuis le dossier `app/`
- **Site administrateur** : servi depuis le dossier `site_web/`

---

## Getting Started

### Prerequisites

- [Node.js](https://nodejs.org/) v18+
- [Flutter](https://flutter.dev/) 3.x with the `web` target enabled

### Backend

```bash
cd site_web
npm install
npm run dev       # development (nodemon, auto-reload)
# or
npm start         # production
```

The API listens on `http://localhost:3000`.

### Admin panel (Flutter web)

```bash
cd site_web/frontend
flutter pub get
flutter run -d chrome
```

Or build a static bundle:

```bash
flutter build web
# output in site_web/frontend/build/web/
```

### Player app (Flutter web)

```bash
cd app
flutter pub get
flutter run -d chrome
```

Or build a static bundle:

```bash
flutter build web
# output in app/build/web/
```

---

## Roadmap – MVP2

Pour la prochaine version du projet, les objectifs sont :

### Renforcement de l'Administration
- [ ] Gestion avancée et granulaire des contenus
- [ ] Amélioration de l'interface 
- [ ] Outils de configuration dynamique du parcours
- [ ] Système d'analytics et de statistiques

### Intégration des Maps
- [ ] Système de gestion des cartes et plans du terrain
- [ ] Adaptation du parcours aux zones physiques
- [ ] Visualisation interactive des zones de jeu
- [ ] Amélioration de l'immersion via la géolocalisation



---

## Équipe LIAC

Projet réalisé par l'équipe LIAC – Étudiants 2A :

- **Houda Rhrarouch**
- **Nisrine Khnifass**
- **Adnane Bourzigui**
- **Anas Kartaoui**

---

## Licence

Projet académique – Tous droits réservés

---

<div align="center">
  <b>Fait par l'équipe LIAC</b>
</div>