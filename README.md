# LIAC – Lost In A Club

![Status](https://img.shields.io/badge/status-en%20production-success)
![Version](https://img.shields.io/badge/version-1.0-blue)
![Licence](https://img.shields.io/badge/licence-MIT-green)

## C'est quoi LIAC ?

**LIAC** signifie **Lost In A Club** — un escape game interactif conçu pour les clubs sportifs. Les participants sont plongés dans l'univers du club et doivent résoudre des énigmes en scannant des QR codes disposés dans les lieux emblématiques (stade, palais des sports, aréna...). Chaque bonne réponse dévoile un indice et débloque la zone suivante. Les équipes s'affrontent en temps réel dans une course contre la montre.

Le projet se compose de deux interfaces :
- Une **application mobile/web pour les joueurs**
- Un **panneau d'administration web** pour l'organisateur

---

## Plateformes disponibles

| Interface | Description | Lien |
|-----------|-------------|------|
| **Application joueur** | Interface de jeu pour les participants | [https://liac-00fb92.gitlab.io/](https://liac-00fb92.gitlab.io/) |
| **Panneau administrateur** | Gestion et configuration du parcours | [https://liac-00fb92.gitlab.io/site_web/](https://liac-00fb92.gitlab.io/site_web/) |

---

## Fonctionnalités

### Panneau administrateur

- Création de questions par niveau (texte, image, texte + image) avec upload d'images via Cloudinary
- Choix du niveau actif du jour — les joueurs reçoivent automatiquement les bonnes questions
- Génération et export PDF des QR codes à imprimer et placer dans les zones physiques
- Démarrage d'une session depuis l'interface : choix du nombre de zones et du timeout par zone
- Tableau de bord en direct : équipes actives, zones occupées, équipes terminées

### Application joueur

- Création d'équipe avec code PIN auto-généré ou rejoindre via PIN existant
- Lobby d'attente : le chef d'équipe démarre la partie quand tout le monde est prêt
- Zone de départ affichée dès le lancement
- Scan de QR codes et réponse à l'énigme associée
- Mauvaise réponse : pénalité de **+30 secondes** et possibilité de réessayer
- Bonne réponse : indice visuel pour localiser le prochain QR code
- Attribution dynamique des zones — deux équipes ne peuvent jamais être dans la même zone
- File d'attente automatique avec chrono en pause si toutes les zones sont occupées
- Timeout par zone configurable avec expulsion automatique
- Abandon de partie à tout moment avec libération immédiate de la zone
- Classement en direct : zones terminées (vert), zone en cours (orange), zones des autres équipes (rouge)

---

## Architecture du projet

```
liac/
├── app/                        # Application joueur (Flutter web)
│   ├── lib/
│   │   ├── pages/
│   │   │   ├── splash_screen.dart
│   │   │   ├── teams_page.dart
│   │   │   ├── team_lobby_screen.dart
│   │   │   ├── home_screen.dart
│   │   │   ├── qr_scan_screen.dart
│   │   │   ├── question_screen.dart
│   │   │   ├── waiting_screen.dart
│   │   │   └── dashboard_screen.dart
│   │   ├── services/
│   │   │   ├── constants.dart
│   │   │   ├── json_service.dart
│   │   │   ├── team_service.dart
│   │   │   └── game_timer_service.dart
│   │   ├── models/question.dart
│   │   ├── theme/app_theme.dart
│   │   └── widgets/timer_overlay.dart
│   └── pubspec.yaml
│
└── site_web/
    ├── backend/                # API REST Node.js
    │   ├── server.js
    │   ├── routes/
    │   │   ├── teams.js        # Équipes, zones, abandon, complétion
    │   │   ├── game.js         # Sessions de jeu
    │   │   ├── questions.js    # CRUD questions
    │   │   └── config.js
    │   └── data/
    │       ├── state.json      # État du jeu — géré automatiquement par le backend
    │       └── questions.json
    │
    └── frontend/               # Panneau administrateur (Flutter web)
        ├── lib/
        │   ├── pages/
        │   │   ├── auth_page.dart
        │   │   ├── home_page.dart
        │   │   ├── questions_page.dart
        │   │   ├── niveau_questions_page.dart
        │   │   ├── add_question_page.dart
        │   │   ├── qr_generator_page.dart
        │   │   └── admin_game_page.dart
        │   ├── widgets/
        │   ├── theme/
        │   └── services/
        └── pubspec.yaml
```

---

## Lancer le projet en local

### Prérequis

- [Node.js](https://nodejs.org/) v18+
- [Flutter](https://flutter.dev/) 3.x avec la cible `web` activée

```bash
node --version   # v18+
flutter doctor   # confirme que Chrome / web est disponible
```

### 1. Cloner le dépôt

```bash
git clone https://gitlab.com/Houda_Rhrarouch/liac.git
cd liac
```

### 2. Backend

```bash
cd site_web/backend
npm install
npm start
# API disponible sur http://localhost:3000
```

### 3. Panneau administrateur

```bash
cd site_web/frontend
flutter pub get
flutter run -d chrome
```

Identifiants : `admin` / `admin123`

Aller dans **Gestion du jeu → Démarrer nouvelle session** pour initialiser les zones avant de jouer.

### 4. Application joueur

```bash
cd app
flutter pub get
flutter run -d chrome
```

> Les trois doivent tourner simultanément pour que le jeu fonctionne.

---

## Démonstration

**[Voir la vidéo de démonstration](https://wetransfer.com/downloads/efa2be5854909495bc70e7caacc572c720260210073928/a1ed9483d9974d0404db8427203e8bee20260210074350/6a9b6f)**

---

## Perspectives d'évolution

Par manque de temps, plusieurs fonctionnalités prévues dans le cahier des charges n'ont pas pu être développées et constituent la suite naturelle du projet :

- **Carte interactive du lieu** : visualisation de la progression des équipes sur un plan réel du stade ou de l'aréna, avec zones colorées en temps réel comme décrit dans le sujet
- **Questions CRM** : après chaque énigme résolue, afficher une question optionnelle pour collecter des données sur les participants (habitudes, préférences) avec bonus de temps en récompense
- **Vidéos IA** : intégration de vidéos générées par IA mettant en scène des joueurs ou membres du club pour poser les énigmes de façon immersive
- **Types d'énigmes avancés** : puzzles visuels, chasse aux erreurs dans une image, défis chronométrés

---

## Équipe

Projet réalisé par des étudiants 2A à l'ENSICAEN :

| Nom |
|-----|
| Houda Rhrarouch |
| Nisrine Khnifass |
| Adnane Bourzigui |
| Anas Kartaoui |

---

## Licence

```
MIT License – Copyright (c) 2026 ENSICAEN
```

Voir le fichier [LICENCE](./LICENCE) pour le texte complet.

---

<div align="center">
  <b>Lost In A Club — LIAC · ENSICAEN 2026</b>
</div>