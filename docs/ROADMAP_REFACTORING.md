# Roadmap de refactoring

**Statut : décisions prises le 14 décembre 2026 ([voir la liste](#décisions)). La colonne « État » de la [vue d'ensemble](#vue-densemble) suit l'avancement.**

Objectif : rendre Paint Runner plus facile à étendre (nouvelles couleurs, niveaux, ennemis, pièges) et à maintenir, **sans changer le jeu**. À terme, les niveaux doivent pouvoir être créés avec un éditeur de niveaux, externe ou intégré au jeu. Les identifiants F1 à F13 et D1 à D9 renvoient au diagnostic de [ANALYSE.md](ANALYSE.md#4-diagnostic-du-code).

## Règles

- **Le refactoring ne change pas le comportement.** La physique, les valeurs, le rendu et les niveaux restent identiques.
- **Les défauts D1 à D9 sont corrigés au fil des étapes,** chacun dans son propre commit, séparé des commits de refactoring (voir [Corrections de défauts](#corrections-de-défauts)).
- **Une étape, un commit (ou une PR).** Le jeu reste jouable après chaque étape.
- **Contrôle après chaque étape :**
  - import headless sans erreur ;
  - test automatique au vert ;
  - captures comparées à celles de `docs/images/`.
- **Déplacements et renommages faits dans l'éditeur Godot,** ou après l'étape 0.2, pour que les références suivent.

Les tailles sont relatives : **S** touche quelques fichiers, **M** une dizaine de fichiers ou une scène centrale, **L** est transversal.

## Vue d'ensemble

| Étape | Objectif | Traite | Taille | Risque | État |
| --- | --- | --- | --- | --- | --- |
| [0.1](#01-versionner-le-test-automatique-et-loutil-de-captures) | Versionner le test automatique et l'outil de captures | F12 | S | faible | fait |
| [0.2](#02-ajouter-des-uid-à-toutes-les-références) | Ajouter des `uid://` à toutes les références | F10 | S | faible | fait |
| [0.3](#03-lint-et-intégration-continue-github-actions) | Lint et intégration continue GitHub Actions | F12 | S | faible | fait |
| [1.1](#11-retirer-le-code-et-les-scènes-morts) | Retirer le code et les scènes morts | F11, F8 | S | faible | fait |
| [1.2](#12-retirer-les-assets-inutilisés-et-le-build-de-2021) | Retirer les assets inutilisés et le build de 2021 | F11 | S | faible | fait |
| [2.1](#21-nommer-les-calques-de-collision) | Nommer les calques de collision | F6 | S | faible | fait |
| [2.2](#22-constantes-et-noms-uniques-à-la-place-des-chaînes) | Constantes et noms uniques à la place des chaînes | F6 | S | faible | fait |
| [2.3](#23-rendre-explicite-la-durée-des-boutons) | Rendre explicite la durée des boutons | F6 | S | faible | fait |
| [3.1](#31-arborescence-par-fonctionnalité) | Arborescence par fonctionnalité, en snake_case | F10 | M | moyen | fait |
| [4.1](#41-remplacer-global-par-trois-autoloads) | Remplacer `Global` par trois autoloads | F1, F9 | M | moyen | fait |
| [4.2](#42-hud-piloté-par-signaux) | HUD piloté par signaux | F1, F9 | S | faible | fait |
| [4.3](#43-ordre-des-niveaux-centralisé) | Ordre des niveaux centralisé | F6, F8 | S | faible | fait |
| [5.1](#51-une-seule-numérotation-des-couleurs) | Une seule numérotation des couleurs | F2 | S | moyen | fait |
| [5.2](#52-ressource-painttype) | Une ressource `PaintType` par couleur | F2 | M | moyen | fait |
| [5.3](#53-cibles-du-laser-par-interface) | Cibles du laser par interface | F4 | S | faible | fait |
| [5.4](#54-effets-de-couleur-hors-du-joueur) | Effets de couleur sortis du joueur | F3 | L | élevé | fait |
| [6.1](#61-une-seule-barrière-laser) | Une seule barrière laser | F5 | S | faible | fait |
| [6.2](#62-classe-de-base-pour-les-boutons) | Classe de base pour les boutons | F5, F13 | S | faible | fait |
| [6.3](#63-composant-de-clignotement) | Composant de clignotement | F5 | S | faible | fait |
| [6.4](#64-composant-de-vie) | Composant de vie | F5, F9 | M | moyen | fait |
| [6.5](#65-composant-de-dégâts-au-contact) | Composant de dégâts au contact | F5 | S | faible | fait |
| [6.6](#66-effets-ponctuels) | Effets ponctuels | F5 | S | faible | fait |
| [7.1](#71-scène-de-base-pour-les-niveaux) | Scène de base pour les niveaux | F8 | M | moyen | fait |
| [7.2](#72-découper-playergd) | Découper `player.gd` | F3 | M | moyen | fait |
| [7.3](#73-physique-en-unités-par-seconde) | Physique en unités par seconde | F7 | M | moyen | fait |
| [7.4](#74-machine-à-états-du-slime) | Machine à états du slime | F3, F6 | S | faible | fait |
| [8.1](#81-format-de-niveau-v1) | Format de niveau v1 | F13 | S | faible | fait |
| [8.2](#82-catalogue-dentités) | Catalogue d'entités | F13 | M | faible | fait |
| [8.3](#83-constructeur-de-niveau) | Constructeur de niveau | F13, F8 | M | moyen | fait |
| [8.4](#84-conversion-des-quatre-niveaux) | Conversion des quatre niveaux | F13 | M | moyen | fait |
| [8.5](#85-validation-versions-et-aller-retour) | Validation, versions et aller-retour | F13 | S | faible | fait |

```mermaid
flowchart LR
    P0[0 · Filet de sécurité] --> P1[1 · Ménage] --> P2[2 · Nommer l'implicite] --> P3[3 · Arborescence]
    P3 --> P4[4 · Découpler Global]
    P4 --> P5[5 · Couleurs pilotées par les données]
    P4 --> P6[6 · Composants réutilisables]
    P6 --> P7[7 · Niveaux et entités]
    P5 --> P7
    P7 --> P8[8 · Niveaux décrits par des données]
    P8 -.-> E([Éditeur de niveaux, hors roadmap])
```

Les phases 0 à 3 coûtent peu et ne touchent presque pas au code. La phase 4 permet de tester chaque scène seule. La phase 5 rend les couleurs extensibles. Les phases 6 et 7 peuvent s'entrelacer. Elles donnent aux objets et aux niveaux la forme régulière dont la phase 8 a besoin pour décrire les niveaux par des données.

## Phase 0 : filet de sécurité

### 0.1 Versionner le test automatique et l'outil de captures

*F12 · S · risque faible · fait*

- **Quoi :**
  - Ajouter `tests/smoke_test.gd`, le test qui a validé le portage : il charge chaque niveau, fait marcher et sauter le joueur, peint, tue un slime, meurt sur un pic, met en pause et parcourt les menus.
  - Ajouter `tools/capture_docs.gd`, qui régénère les images de `docs/images/`.
  - Documenter la commande `godot --headless --path . --script tests/smoke_test.gd` dans le README.
- **Résultat :** chaque étape suivante se vérifie en une commande.

### 0.2 Ajouter des `uid://` à toutes les références

*F10 · S · risque faible · fait*

- **Quoi :** l'outil `tools/add_uids.gd` donne un `uid://` à chaque `.tscn` et `.tres`, et écrit l'uid de chaque dépendance à côté de son chemin. Godot n'écrit ces uid que lorsque l'éditeur enregistre un fichier : un ré-enregistrement en ligne de commande ne fait que normaliser le format. L'outil modifie donc les fichiers comme du texte et n'ajoute que les attributs `uid`.
- **Résultat :** une scène retrouve ses dépendances même si elles changent de chemin. C'est le prérequis de la phase 3.

### 0.3 Lint et intégration continue GitHub Actions

*F12 · S · risque faible · fait*

- **Quoi :**
  - Formater tout le GDScript avec gdtoolkit 4.5 (`gdformat`) et corriger ce que `gdlint` signale. La configuration par défaut suffit : pas de fichier `gdlintrc`.
  - Ajouter `.github/workflows/ci.yml`. À chaque push et pull request, un job lance `gdlint` et `gdformat --check`. Un autre télécharge Godot 4.8, vérifie son empreinte SHA-512, fait l'import headless et lance le test automatique. Ce job échoue si le test sort avec un code non nul ou si la sortie contient `SCRIPT ERROR`.
  - Le test automatique vérifie aussi les barrières laser, dont le code a été retouché pour respecter la longueur de ligne.
- **Résultat :** les régressions sont détectées sur GitHub, sans lancer le jeu.

## Phase 1 : ménage

### 1.1 Retirer le code et les scènes morts

*F11, F8 · S · risque faible · fait*

- **Quoi :** poser d'abord un tag git `archive-2021`, puis supprimer :
  - l'ancien pistolet à billes : `weapon.gd`, `bullet.gd`, `Weapon.tscn` et les 4 `*Bullet.tscn` ;
  - `TestScene.tscn`, `Level5.tscn` et `Level6.tscn` ;
  - `CloudsTileSet.tres`, `GrassTileSet.tres`, `FlashSlime.tres` et `YellowRamp.tres` ;
  - les couches `TileMapLayer` vides des niveaux 1 à 3 et le groupe `traps`.

  Le tag `archive-2021` pointe sur le dernier commit de la phase 0. Le test automatique ne lance plus les niveaux 5 et 6.
- **Résultat :** environ 15 fichiers en moins, et plus de fausses pistes à la lecture. Le tag permet de retrouver ces fichiers.

### 1.2 Retirer les assets inutilisés et le build de 2021

*F11 · S · risque faible · fait*

- **Quoi :**
  - Supprimer les 15 assets référencés nulle part (liste dans l'analyse).
  - Supprimer aussi les 8 assets que seuls les fichiers retirés à l'étape 1.1 utilisaient : les 4 sprites de billes, `sprites/player/arm.png`, `sprites/env/Spike.png`, `sprites/env/Tileset.png` et `sprites/env/Tilesetv2.png`.
  - Retirer `paintrunner.exe` (42 Mo) du dépôt, sans le publier ailleurs. Il reste accessible dans l'historique git et par le tag `archive-2021`.
- **Résultat :** le dépôt ne contient que ce que le jeu utilise.

## Phase 2 : nommer l'implicite

### 2.1 Nommer les calques de collision

*F6 · S · risque faible · fait*

- **Quoi :**
  - Établir le rôle des trois calques utilisés. Confirmé : 1 = monde (`World`), 2 = peignable (`Paintable`), 3 = cible du laser (`Laser target`).
    - Le masque 7 est celui du rayon du laser (nœud `Weapon` de `Player.tscn`). Le corps du joueur ne voit que le calque 1.
    - Le bouton mural n'est que sur le calque 3 : le joueur le traverse, le laser le touche.
    - Le calque 2 ne marque que les tuiles de peinture ; aucun masque ne le lit seul.
  - Les nommer dans `project.godot` (`layer_names/2d_physics`).
  - Ajouter une classe de constantes `CollisionLayers` pour le code. Le test automatique s'en sert pour vérifier les calques des scènes et du tileset, puis il active le bouton mural du niveau 2 au laser.
- **Résultat :** les valeurs 7, 5 et 4 lues dans l'inspecteur ont un sens.

### 2.2 Constantes et noms uniques à la place des chaînes

*F6 · S · risque faible · fait*

- **Quoi :**
  - Remplacer les noms de groupes, d'actions d'entrée et d'animations par des constantes `StringName` :
    - `PaintTiles.GROUP` pour le groupe des plateformes peignables ;
    - la classe `InputActions` pour les 7 actions ;
    - des constantes `_ANIM_*` dans les scripts du joueur, du slime, du stand, du téléporteur et de la boîte de texte.

    Le groupe `player` n'est lu par aucun script ; il reste tel quel. Le test automatique vérifie que chaque action et chaque animation nommée par une constante existe.
  - Remplacer les chemins de nœuds profonds (`$Control/HBoxContainer/Control/TextureProgress`) par des noms uniques de scène (`%LifeBar`). C'est fait dans le HUD (`TextureProgress` devient `LifeBar`, le `Label` de l'arme devient `WeaponLabel`) et dans l'écran des réglages.
- **Résultat :** une faute de frappe devient une erreur à l'analyse du script, et réorganiser une scène ne casse plus le code.

### 2.3 Rendre explicite la durée des boutons

*F6 · S · risque faible · fait*

- **Quoi :** donner à `time` une valeur par défaut de 1 s, ce que donne déjà le `Timer` quand `time` vaut 0. Les valeurs posées dans les niveaux (0,25 s, 2,5 s et 5 s) restent telles quelles.
  - L'inspecteur affiche la durée en secondes et n'accepte plus 0.
  - Le test automatique vérifie que la barrière du niveau 2 revient après 1 s.
- **Résultat :** l'inspecteur affiche la vraie durée. Le comportement ne change pas.

## Phase 3 : arborescence

### 3.1 Arborescence par fonctionnalité

*F10 · M · risque moyen · après 0.2 et la phase 1 · fait*

- **Quoi :**
  - Ranger chaque scène à côté de son script, regroupés par fonctionnalité.
  - Passer les noms de fichiers en snake_case (convention Godot 4).
  - Déplacer les fichiers dans l'éditeur.
- **Résultat :** on trouve le code d'un objet là où se trouve sa scène.
- **Réalisation :**
  - Les fichiers ont été déplacés par un script (`git mv`, puis réécriture des chemins `res://`) plutôt que dans l'éditeur. Les uid de l'étape 0.2 garantissent les références ; un contrôle a vérifié que chaque `ext_resource` pointe vers un fichier existant au bon uid.
  - `menu.gd` et `scene_loader.gd` construisent leurs chemins en passant le nom en snake_case : `"TitleScreen"` charge `title_screen.tscn`, `"End"` charge `level_end.tscn`.
  - Écarts avec l'arborescence prévue :
    - le script de `main.tscn` reste `main/global.gd`, car il porte encore la classe `Global` ; l'étape 4.1 le remplacera ;
    - les constantes partagées (`collision_layers.gd`, `input_actions.gd`) sont dans un dossier `common/` ;
    - `Button.tscn` devient `floor_button.tscn`, comme son script, et la classe `Laser` devient `LaserWeapon`, comme son fichier ;
    - les assets bruts gardent leur nom de fichier ; seul le dossier `UI` devient `ui`.

Arborescence retenue :

```text
main/            main.tscn (ex-Global.tscn), main.gd
autoload/        game_state.gd, settings.gd, scene_router.gd   (créés en phase 4)
player/          player.tscn, player.gd, laser_weapon.tscn, laser_weapon.gd
paint/           paint_tiles.gd, paint_type.gd, types/*.tres    (phase 5)
enemies/slime/   slime.tscn, slime.gd
level_objects/   stand/, teleporter/, spike/, out_of_zone/, buttons/, laser_barrier/
effects/         particules et sons ponctuels
levels/          level_1.tscn … level_4.tscn, level_end.tscn, level_sequence.tres
                 (en phase 8 : level_base.tscn, data/*.json, entity_catalog.tres)
ui/              hud/, menus/, themes/
assets/          sprites/, sounds/, music/, fonts/, tilesets/, shaders/
tests/  tools/  docs/
```

Les assets bruts restent regroupés par type dans `assets/` pour limiter les déplacements.

## Phase 4 : découpler `Global`

### 4.1 Remplacer `Global` par trois autoloads

*F1, F9 · M · risque moyen · fait*

- **Quoi :** créer trois autoloads, chacun avec une seule responsabilité :
  - `GameState` : lasers ramassés et laser sélectionné, avec les signaux `laser_unlocked` et `selected_laser_changed`.
  - `Settings` : volumes et plein écran.
  - `SceneRouter` : chargement des niveaux et des menus, pause, retour au titre.

  La scène principale `main.tscn` garde la musique, le conteneur de niveau, le HUD et la couche des menus. Les 10 appels `get_node("/root/Global")` disparaissent.
- **Résultat :** un niveau se lance seul avec F6, sans erreur, et chaque script déclare ce dont il dépend.
- **Réalisation :**
  - `SceneRouter` reprend le code de `SceneLoader` et de `Menu`. Dans `main.tscn`, `Level` et `Menus` sont de simples conteneurs que `main.gd` lui confie.
  - Sans scène principale (F6), un niveau remplace la scène courante, la touche pause est ignorée et le retour au titre charge `main.tscn`. Le test automatique lance ainsi le niveau 1 seul et le suit jusqu'au niveau 2.
  - La gravité (`gravity_scale`) devient la constante `GamePhysics.GRAVITY`, dans `common/`.
  - Le laser sélectionné reste dans `LaserWeapon` jusqu'à l'étape 4.2. Entre les deux étapes, le joueur, le laser et le stand joignent le HUD par un groupe, sans erreur s'il n'y en a pas.
  - Godot compile un script lancé par `--script` avant que les noms des autoloads existent. Le test automatique et l'outil de captures sont donc découpés en un script de lancement (`smoke_test.gd`, `capture_docs.gd`) et un script d'étapes chargé ensuite. Les commandes ne changent pas.

### 4.2 HUD piloté par signaux

*F1, F9 · S · risque faible · après 4.1 · fait*

- **Quoi :** le HUD écoute `GameState` (laser sélectionné) et la vie du joueur (relayée par `GameState` ou par le composant de l'étape 6.4). `Player`, `LaserWeapon` et `Stand` n'appellent plus le HUD.
- **Résultat :** le HUD peut changer, ou disparaître, sans toucher au gameplay.
- **Réalisation :**
  - `GameState` garde le laser sélectionné (`select_laser`, signal `selected_laser_changed`) et relaie la vie du joueur (`set_player_life`, signal `player_life_changed`). Le composant de l'étape 6.4 pourra prendre ce relais.
  - Le HUD (`ui/hud/ui.gd`) écoute ces deux signaux et `laser_unlocked`, qui affiche le message de ramassage. Ces messages passent du stand au HUD. Le groupe du HUD disparaît.
  - `LaserWeapon` garde d'abord une copie locale du laser courant, qui repart du bleu à chaque niveau. La correction de D1, dans le commit suivant, la supprime : le laser lit `GameState.selected_laser`.

### 4.3 Ordre des niveaux centralisé

*F6, F8 · S · risque faible · après 4.1 · fait*

- **Quoi :**
  - Créer une ressource `LevelSequence` (`levels/level_sequence.tres`) qui liste les niveaux dans l'ordre, chacun avec un identifiant (`level_1`…). Pour l'instant, un identifiant pointe vers une scène. En phase 8, il pointera vers un fichier de données.
  - Par défaut, le téléporteur appelle `SceneRouter.next_level()`. Un export facultatif `target_level` (un identifiant de la séquence, vérifié au chargement) remplace la chaîne `teleport_to` pour les sauts non linéaires.
  - Les menus sont référencés par des `PackedScene` exportées plutôt que par un nom construit.
- **Résultat :** insérer un niveau se fait à un seul endroit, un identifiant inconnu est signalé, et le téléporteur se décrit facilement dans un fichier de données.
- **Réalisation :**
  - `levels/level_sequence.tres` liste des `LevelEntry` (un identifiant et une scène) : `level_1` à `level_4`, puis `level_end`, l'écran de fin. Au démarrage, `SceneRouter` signale les entrées vides, les identifiants absents ou répétés et les scènes manquantes.
  - `SceneRouter.load_level()` prend un identifiant. Un identifiant inconnu produit une erreur, et le niveau courant reste affiché. `next_level()` retrouve le niveau courant par le fichier de sa scène : il marche aussi pour un niveau lancé seul avec F6.
  - Les téléporteurs des quatre niveaux n'ont plus de cible : ils mènent au niveau suivant. Un `target_level` inconnu est signalé quand le téléporteur entre dans l'arbre.
  - `main.tscn` exporte le menu titre et le menu pause, et les confie à `SceneRouter.attach()`. Le menu titre exporte les réglages et les crédits, le menu pause exporte les réglages. Le bouton « Back » rouvre le menu précédent (`SceneRouter.go_back()`), ce qui remplace `back_menu`.
  - La séquence référence les scènes des niveaux : elles sont chargées au démarrage, avec `SceneRouter`. En phase 8, les entrées pointeront vers des fichiers de données.
  - Le test automatique vérifie la séquence et la cible de chaque téléporteur. Il essaie aussi un identifiant inconnu et un téléporteur vers un niveau nommé, et ouvre les menus par leurs boutons.

## Phase 5 : couleurs pilotées par les données

Une fois cette phase terminée, **ajouter une couleur demande une ressource `.tres`, un script d'effet et un bloc dans l'atlas**, plus une entrée dans l'énumération `PaintColor` et une ligne dans `PaintPalette`, au lieu de modifier une dizaine de fichiers.

### 5.1 Une seule numérotation des couleurs

*F2 · S · risque moyen · fait*

- **Quoi :**
  - Utiliser `PaintColor` partout.
  - Supprimer `StandColor` et les index d'arme de 1 à 4.
  - Convertir les valeurs `color` déjà posées dans les niveaux (l'ancien 0 devient `BLUE`).
- **Résultat :** plus de `color + 1` ni de décalage d'index possible.
- **Réalisation :**
  - `GameState`, le laser, le HUD et le socle désignent un laser par la `PaintTiles.PaintColor` qu'il peint. Les tableaux par laser deviennent des dictionnaires indexés par couleur.
  - `LaserWeapon.change_weapon(color)` prend un laser déjà ramassé. Le clic droit appelle `next_weapon()`, qui passe au laser ramassé suivant dans l'ordre de l'énumération.
  - Le socle vaut `BLUE` par défaut, comme ses sprites dans `stand.tscn`. Avant, `stand.tscn` valait 1, soit le vert. Les niveaux 2, 3 et 4 donnent leur couleur : vert, rouge et violet. Le test automatique vérifie la couleur du socle de chaque niveau.

### 5.2 Ressource `PaintType`

*F2 · M · risque moyen (visuel) · après 5.1 · fait*

- **Quoi :** créer une ressource `PaintType` par couleur, dans `paint/types/`. Elle contient :
  - l'identifiant `PaintColor`, le nom affiché dans le HUD et l'icône ;
  - l'apparence du rayon et du bras, et le matériau de particules ;
  - les textures et teintes du socle, et le message de ramassage.

  `Stand`, le HUD et le laser lisent ces ressources. Le laser n'a plus qu'un `Line2D` et un bras, mis à jour selon la couleur choisie, au lieu de 4 de chaque.
- **Résultat :** l'apparence d'une couleur se règle dans un seul fichier, dans l'inspecteur.
- **Réalisation :**
  - `paint/paint_type.gd` décrit une couleur. `paint/types/` en contient quatre : `blue.tres`, `green.tres`, `purple.tres` et `red.tres`. `PaintPalette` les liste et retrouve celle d'une `PaintColor` (`get_type`).
  - Le rayon a une seule couleur, le produit de l'ancienne couleur du `Line2D` et de son `modulate`. Le rendu ne change pas à l'œil : au plus 0,006 d'intensité sur les bords lissés du rayon.
  - Le laser n'a plus qu'un nœud `Beam` et un nœud `Arm`. Les quatre scènes `*_laser.tscn` et les exports de matériaux disparaissent. Les icônes du HUD quittent `main.tscn`, et les 8 textures du socle quittent `stand.tscn`.
  - Ajouter une couleur demande aussi une entrée dans l'énumération `PaintColor` et une ligne dans `PaintPalette`.
  - Le test automatique vérifie que chaque couleur a son `PaintType` complet.

### 5.3 Cibles du laser par interface

*F4 · S · risque faible · fait*

- **Quoi :** tout objet qui réagit au laser implémente `on_laser_hit(paint_type, point, normal)`. Le bouton mural, le slime et la couche peignable deviennent des cibles comme les autres, et `laser_weapon.gd` ne connaît plus leurs types.
- **Résultat :** une nouvelle cible s'ajoute sans modifier le laser.
- **Réalisation :**
  - Le nœud `Platforms` de chaque niveau porte le script `paint/paint_layer.gd` (`PaintLayer`). Il repeint la tuile touchée et crée les particules et le son, qui quittent le laser.
  - Le slime perd `laser_damage` (10) par image touchée. Le bouton mural s'allume.
  - Le laser appelle `on_laser_hit` sur ce que touche son rayon. Les autres coups vont à la `PaintLayer` du niveau. Les tuiles peignables recouvrent en effet des tuiles de décor (`Landscape`) qui ont leur propre collision, et le rayon signale l'une ou l'autre : environ la moitié des tirs sur une case peignable touchent le décor. Avant, le laser peignait quel que soit l'objet touché.
  - Le test automatique tue un slime au laser, et peint une case avec les collisions de `Platforms` coupées, donc en touchant le décor.

### 5.4 Effets de couleur hors du joueur

*F3 · L · risque élevé (sensations de jeu) · après 5.2 et 0.1 · fait*

- **Quoi :**
  - Créer une classe `PaintEffect` avec quelques points d'entrée (`on_floor`, `on_ceiling`, `on_jump`, `reset`) et 4 implémentations : vitesse, rebond, gravité, collant.
  - Chaque `PaintType` référence son effet. `Player` expose une petite API (vitesse, force de saut, inversion de gravité, état collé) et ne contient plus de `match` sur les couleurs.
  - **Avant l'extraction, ajouter des tests ciblés :**
    - vitesse atteinte sur du bleu après N images ;
    - hauteur de rebond sur du vert après une chute donnée ;
    - inversion de la gravité sur du violet ;
    - joueur qui reste collé sous du rouge.
  - Garder exactement les valeurs actuelles (facteurs de `lerp`, formule de l'énergie).
- **Résultat :** les effets sont isolés et testables. Ajouter une mécanique ne touche plus le cœur du joueur.
- **Réalisation :**
  - Les tests ciblés ont leur propre commit, avant l'extraction. [tests/paint_effects_test.gd](../tests/paint_effects_test.gd) construit une petite salle de tuiles pour chaque test et pilote le joueur avec les actions du clavier. Il ne mesure que ce qui se voit : position, vitesse, sens de la gravité, contact avec le sol. Un cinquième test couvre une interaction des couleurs : en passant du violet au vert, le rebond inverse la gravité. C'est le défaut D10, corrigé après la phase 8 : le test vérifie depuis que la gravité ne change pas. Les valeurs attendues ont été mesurées sur l'ancien code. Cinq modifications volontaires de `player.gd` font chacune échouer au moins un contrôle.
  - `paint/effects/` contient `PaintEffect`, avec `on_floor`, `on_ceiling`, `on_jump` et `reset`, et les quatre effets : `SpeedEffect`, `BounceEffect`, `GravityEffect` et `StickyEffect`. Leurs valeurs sont des exports réglables dans l'inspecteur, avec les valeurs d'origine. Chaque `PaintType` contient son effet.
  - `reset` est appelé à chaque image pour chaque peinture que le joueur ne touche pas. C'est là que la vitesse retombe, que la force de saut revient à la normale et que le joueur se décolle du plafond.
  - `Player` expose `run_speed`, `jump_strength`, `friction`, `sticky`, `fall_energy`, `jump()`, `reverse_gravity()`, `is_running()` et `spawn_effect()`. Le drapeau `_on_gravity_cell` devient la peinture du dernier sol (`_floor_paint`), qui reçoit `on_jump` au saut suivant. Les sons de rebond et d'éclaboussure passent dans leurs effets.
  - Avant et après l'extraction, la trajectoire du joueur sur 900 images (toutes les couleurs, sauts, plafonds rouge et violet) est identique à la sixième décimale.
  - L'outil de captures inverse la gravité avec `reverse_gravity()`.

## Phase 6 : composants réutilisables

### 6.1 Une seule barrière laser

*F5 · S · risque faible · fait*

- **Quoi :** un script `LaserBarrier` remplace `horizontal_laser.gd` et `vertical_laser.gd`, avec deux exports : la direction et la longueur. La barrière inclinée du niveau 4 continue de fonctionner par rotation.
- **Résultat :** une seule logique à maintenir.
- **Réalisation :**
  - `level_objects/laser_barrier/laser_barrier.tscn` et son script `LaserBarrier` remplacent les deux barrières. La scène garde l'uid de l'ancienne barrière horizontale. L'export `direction` vaut `HORIZONTAL` (vers la droite) ou `VERTICAL` (vers le bas). Les embouts s'appellent `Start` et `End`.
  - Les barrières verticales des niveaux 1 et 4 indiquent `direction = 1`. Les nœuds des niveaux gardent leur nom (`HorizontalLaser`, `VerticalLaser`).
  - Le test automatique vérifie la géométrie des deux directions.

### 6.2 Classe de base pour les boutons

*F5, F13 · S · risque faible · fait*

- **Quoi :**
  - Une classe `Switch` regroupe l'état, le minuteur, la teinte, le son et le signal `status_changed`. `FloorSwitch` (le joueur marche dessus) et `WallSwitch` (le laser le touche) n'ajoutent que leur déclencheur.
  - Les barrières commandées par un bouton deviennent un export `targets` du bouton, au lieu de connexions de signal posées à la main dans chaque niveau.
- **Résultat :** un nouveau type de bouton tient en quelques lignes. Le lien entre un bouton et ses barrières devient une propriété du bouton, facile à écrire dans un fichier de données en phase 8.
- **Réalisation :**
  - Les boutons passent dans `level_objects/switches/` : `switch.gd` (`Switch`), `floor_switch.gd`/`.tscn` et `wall_switch.gd`/`.tscn`. Les scènes gardent leur uid. La teinte allumée est un export (`color_on`) : 1,4 pour le bouton au sol, 1,7 pour le bouton mural.
  - Le bouton mural reste un `StaticBody2D`, pour que le laser le touche. Son script hérite de `Switch`, qui hérite de `Node2D`.
  - Une cible de bouton a une méthode `on_switch_changed(status)`. La barrière remplace ainsi `toggle_laser`. Un bouton relie ses `targets` à son signal `status_changed` au démarrage, et signale une cible qui n'a pas cette méthode.
  - Les niveaux n'ont plus de connexions de signal. Chaque bouton liste ses barrières, dans l'ordre des anciennes connexions. Les nœuds des niveaux gardent leur nom (`Button`, `Button2`).
  - Le test automatique vérifie les barrières de chaque bouton, et le bouton au sol du niveau 1 avec le joueur dessus.

### 6.3 Composant de clignotement

*F5 · S · risque faible · fait*

- **Quoi :** un nœud `HitFlash` possède son `ShaderMaterial` local et sait jouer une séquence de clignotement. Le joueur, le bras du laser et le slime l'utilisent.
- **Résultat :** le code de clignotement, aujourd'hui en trois copies, n'existe plus qu'une fois.
- **Réalisation :**
  - `components/hit_flash.gd` est un nœud placé sous le sprite qui clignote. Il donne à son parent une copie du matériau de clignotement. Son export `pattern` liste les durées, en secondes : blanc, normal, blanc…
  - Le corps du joueur et son bras partageaient `flash.tres`. Quand le joueur était touché, les deux suivaient donc la séquence du bras : 0,1 s blanc, 0,1 s normal, 0,2 s blanc. Chacun a maintenant son matériau, avec cette séquence. Le slime garde 0,1 s.
  - Les minuteurs restent ceux de `SceneTree`, qui continuent pendant la pause. `die()` attend la fin du clignotement avant les 0,3 s de la réapparition. Un nouveau clignotement remplace celui en cours, qui dure quand même toute sa séquence.
  - Le test automatique vérifie que le joueur et son bras clignotent ensemble, chacun avec son matériau.

### 6.4 Composant de vie

*F5, F9 · M · risque moyen · fait*

- **Quoi :** un nœud `Health` gère les PV et l'invincibilité, et émet les signaux `changed` et `died`. Le joueur et le slime l'utilisent, et la barre de vie du slime s'y branche.
- **Résultat :** la vie est gérée au même endroit pour tous, et le HUD s'y abonne.
- **Réalisation :**
  - `components/health.gd` exporte les PV (`max_life`) et la durée d'invincibilité après un coup (`invincibility`, en secondes). Il émet `changed`, `damaged` puis `died`, et `reset()` rend tous les PV. Les coups sont ignorés pendant l'invincibilité et après la mort.
  - Le joueur a un nœud `Health` (100 PV, 1 s d'invincibilité) à la place d'`InvincibilityTimer`. `take_damage` reste la méthode qu'appellent les pièges et le slime. Le son et le clignotement répondent à `damaged`, et `die()` à `died`. Le joueur relaie `changed` à `GameState.set_player_life`, que le HUD écoute.
  - Le slime a un nœud `Health` (300 PV, sans invincibilité). Sa barre de vie est branchée sur `changed` dans la scène. `lose_life` et la variable `life` disparaissent.
  - Le composant crée son minuteur d'invincibilité avec les réglages de l'ancien `InvincibilityTimer` : il n'est pas en `one_shot` et s'arrête pendant la pause. D7 est corrigé dans le commit suivant.
  - Le test automatique vérifie la barre de vie du slime, et que le joueur est invincible juste après un coup mais plus 1,1 s après.

### 6.5 Composant de dégâts au contact

*F5 · S · risque faible · fait*

- **Quoi :** une `Area2D` réutilisable `ContactDamage`, avec des exports pour les dégâts et une option de renvoi au point de départ. Les pics, les barrières, la zone hors-jeu et le slime l'utilisent.
- **Résultat :** un nouveau piège se compose dans l'éditeur, sans script.
- **Réalisation :**
  - `components/contact_damage.gd` est une `Area2D` qui blesse le joueur quand il y entre. Elle exporte `damage`, `continuous` (blesser à chaque image tant que le joueur reste dans la zone, l'invincibilité espaçant les coups) et `respawn` (renvoyer le joueur à son point de réapparition avant de le blesser).
  - Les pics (100), les barrières laser (100), la zone hors-jeu (30, avec `respawn`) et la zone de mort du slime (20, avec `continuous`) l'utilisent. `death_object.gd` et `out_of_zone.gd` sont supprimés, ainsi que le code de dégâts de `laser_barrier.gd` et `slime.gd`. L'export `damage` du slime passe sur sa zone de mort ; aucun niveau ne le réglait.
  - La zone hors-jeu renvoie le joueur à son `respawn_point`. Le sien, identique dans les 4 niveaux, est supprimé : le point de réapparition n'est plus saisi qu'une fois (F8).
  - Le slime garde sa connexion à sa zone de mort pour faire demi-tour quand il rencontre un autre slime.
  - Le test automatique vérifie la zone hors-jeu, les coups répétés du slime et la mort par une barrière. Ces vérifications passent aussi sur le code d'avant l'étape.

### 6.6 Effets ponctuels

*F5 · S · risque faible · fait*

- **Quoi :** une scène `OneShotEffect` se libère d'elle-même à la fin de son animation. Une fonction `Effects.spawn(scene, position)` crée l'effet dans le niveau courant, et plus à la racine de l'arbre.
- **Résultat :** une seule façon de créer un effet. Le commit de correction de D6 (nœuds jamais libérés) suit directement cette étape.
- **Réalisation :**
  - `components/one_shot_effect.gd` est un nœud placé sous la racine d'une scène d'effet. Il lance les particules ou le son de son parent, puis le libère au bout de `lifetime` secondes (1 s par défaut). Il remplace l'`AnimationPlayer` que chacune des 5 scènes de `effects/` recopiait pour ça.
  - Sa fonction statique `OneShotEffect.spawn(scene, position)` crée l'effet dans le niveau courant, ou à la racine de l'arbre sans niveau. Elle tient la place d'`Effects.spawn` : une seule classe suffit. Le joueur, les effets de peinture et la couche peignable l'utilisent, et `Player.spawn_effect` disparaît.
  - Les sons de rebond et d'éclaboussure et les particules de peinture ne sont plus ajoutés à la racine. Ils disparaissent donc avec leur niveau, au lieu de rester jusqu'à 1 s par-dessus le niveau suivant.
  - D6 n'existe pas : les effets se libéraient déjà au bout d'1 s, et ce dès le projet de 2021. Il n'y a donc pas de commit de correction.
  - Le test automatique crée chacun des 5 effets, et vérifie qu'il démarre dans le niveau puis est libéré.

## Phase 7 : niveaux et entités

### 7.1 Scène de base pour les niveaux

*F8 · M · risque moyen · à faire dans l'éditeur · fait*

- **Quoi :**
  - Créer une scène `level_base.tscn`, dont les niveaux héritent. Elle contient :
    - l'`Environment` partagé, sous forme de ressource ;
    - le `ParallaxBackground`, la zone hors-jeu, et le joueur avec sa caméra ;
    - les couches de tuiles vides, avec leur rôle (peignable, terrain, décor) ;
    - un `Marker2D` `Spawn`, seule source du point de réapparition.
  - Un script `Level` exporte les réglages propres à chaque niveau : limites et décalage de la caméra.
  - Convertir les 4 niveaux et vérifier chacun par capture.
- **Résultat :** un nouveau niveau part d'une base complète, et un réglage commun se change une seule fois. En phase 8, cette base devient la coquille que le constructeur remplit avec les données d'un niveau.
- **Réalisation :**
  - `levels/level_base.tscn` contient l'environnement (`levels/level_environment.tres`), le joueur et sa caméra, les couches `Platforms` (peignable), `Landscape` (terrain) et `BackLandscape` (décor), le fond, la zone hors-jeu et le marqueur `Spawn`.
  - Le script `levels/level.gd` (`Level`) exporte le décalage de la caméra, ses limites haute et basse, et sa marge de suivi à gauche : le niveau 4 a une marge différente des autres. Il place le joueur sur `Spawn` et règle la caméra dans `_enter_tree`, avant que la caméra entre dans l'arbre : elle démarre donc du même endroit qu'avant. `Player.respawn_point` n'est plus un export.
  - Chaque niveau ne garde que ses tuiles, la position de `Spawn`, ses réglages de caméra s'ils diffèrent des valeurs par défaut, et ses objets, inchangés. La conversion est faite par un script sur le texte des scènes : `PackedScene.pack` appelé depuis un script n'écrit pas de scène héritée.
  - `position_smoothing_speed` (2 dans les niveaux 2 à 4) disparaît : le lissage de la caméra est désactivé, ce réglage n'avait aucun effet. Le fond et la zone hors-jeu passent avant les objets du niveau dans l'arbre.
  - Vérification : une empreinte de chaque nœud et de ses propriétés est identique avant et après, à ces points près. Le joueur et la caméra sont aux mêmes positions après 30 images de physique, et les captures ne changent pas. Le test automatique vérifie que chaque niveau hérite de la base et que le joueur démarre sur `Spawn`.
  - Dans l'éditeur, le joueur s'affiche à l'origine du niveau : il n'est placé sur `Spawn` qu'au lancement.

### 7.2 Découper `player.gd`

*F3 · M · risque moyen · après 5.4 et 6.4 · fait*

- **Quoi :** séparer en trois parties :
  - le déplacement (physique) ;
  - l'animation (`PlayerAnimator`, avec les noms d'animation en constantes) ;
  - la vie (le composant de l'étape 6.4).

  La lecture des entrées est regroupée au même endroit.
- **Résultat :** chaque partie fait moins de 100 lignes, et une modification de l'animation ne risque plus de casser la physique.
- **Réalisation :**
  - `player/player_controls.gd` (`PlayerControls`, nœud `Controls`) est le seul endroit qui lit les entrées. Le joueur l'appelle au début de chaque image de physique : l'ordre des opérations ne change pas. Il porte aussi le curseur de la souris (export `pointer`).
  - `player/player_animator.gd` (`PlayerAnimator`) est le script du sprite. Il porte les noms d'animation, choisit l'animation, retourne le laser et fait clignoter le joueur et son laser.
  - La vie reste dans le composant `Health` de l'étape 6.4.
  - `player.gd` garde le déplacement, l'application de la peinture et la séquence de mort. Il fait 163 lignes, dont 95 de code, 27 de documentation et le reste de lignes vides : un peu plus que l'objectif. L'application de la peinture y reste, car elle partage l'état du sol avec le saut (la peinture du dernier sol reçoit `on_jump`).
  - `facing_left` devient public pour l'animation, et `run(direction)` remplace l'écriture de la vitesse depuis les entrées.
  - Vérification : une trace de 900 images de physique (position, vitesse, gravité) sur toutes les couleurs est identique au bit près avant et après. Les captures ne changent pas.

### 7.3 Physique en unités par seconde

*F7 · M · risque moyen · après 5.4, dont il réutilise les tests · fait*

- **Quoi :**
  - Exprimer la gravité et les vitesses par seconde, multipliées par `delta` (les constantes actuelles × 60).
  - Convertir les `lerp` par image en `1 - pow(1 - k, 60 * delta)`.
  - Le résultat est identique à 60 images par seconde. Les tests de l'étape 5.4 le vérifient.
- **Résultat :** le jeu ne dépend plus de la fréquence de la physique, et les réglages se lisent dans des unités claires.
- **Réalisation :**
  - `GamePhysics.GRAVITY` vaut 600 px/s², multiplié par `delta` dans le joueur et le slime. Les vitesses étaient déjà en px/s.
  - `GamePhysics.lerp_weight(share, delta)` calcule `1 - pow(1 - share, 60 * delta)`. Les réglages restent des parts de l'écart comblées en 1/60 s, avec les mêmes valeurs : friction 0,3, freinage 0,1 (nouvelle constante `Player.DRAG`), accélération 0,02, décélération 0,2 et glisse 0,05 du bleu. Les effets lisent `delta` avec `get_physics_process_delta_time()` : l'interface de `PaintEffect` ne change pas.
  - Le gain du vert n'est appliqué qu'une fois par rebond, et la mesure de la chute utilisait déjà `delta`. Les dégâts du laser sur le slime restent de 10 par image touchée : ce n'est pas de la physique.
  - À 60 images par seconde, la trace de 900 images de l'étape 7.2 est identique au bit près, et les mesures du test des effets ne changent pas.
  - De 30 à 240 images par seconde, le saut fait de 21,4 à 23,7 px (avant : de 45,4 à 5,7 px), la vitesse sur le bleu reste à 443-444 px/s et le rebond sur le vert après une chute de 48 px va de 180 à 191 px. L'écart restant vient du pas d'intégration.
  - Le test des effets vérifie la course sur le bleu et le rebond sur le vert à 30 et 120 images par seconde, à 10 % près. Ce test échoue sur le code d'avant l'étape.

### 7.4 Machine à états du slime

*F3, F6 · S · risque faible · fait*

- **Quoi :**
  - Une petite machine à états (patrouille, poursuite, préparation du saut, mort) remplace les booléens.
  - Les vitesses de patrouille et de poursuite deviennent des exports, avec 40 et 60 par défaut. Aucun niveau ne règle la vitesse, donc rien ne change.
- **Résultat :** un nouvel ennemi peut partir du même modèle.
- **Réalisation :**
  - L'état du slime (`State`) vaut `WALK`, `PREJUMP` ou `DEAD`. Il remplace les booléens `_prejump` et la mort implicite (physique coupée).
  - La poursuite n'est pas un état à part : un slime prépare aussi ses sauts en poursuivant le joueur (animation `prejump_triggered`). C'est la cible `_target`, le joueur présent dans la zone de détection, qui distingue la poursuite de la patrouille. Elle remplace le booléen `_triggered`, et elle est vidée quand le joueur sort de la zone.
  - Les vitesses de patrouille et de poursuite (40 et 60 px/s) et la vitesse de saut (200 px/s) deviennent des constantes nommées. Pour garder la correction de D4 dans son propre commit, l'export `speed` reste écrasé à chaque image dans cette étape. Le commit suivant remplace `speed` par deux exports, comme prévu ci-dessus.
  - Vérification : une trace des 14 slimes des 4 niveaux sur 600 images (position, vitesse, animation et image, vie), avec le joueur figé près d'un slime pour déclencher la poursuite, est identique avant et après. Elle est lancée avec `--fixed-fps 60`, pour que les animations, qui déclenchent les sauts, avancent pareil d'un lancement à l'autre.

## Phase 8 : niveaux décrits par des données

Aujourd'hui, un niveau est une scène Godot de 125 à 184 Ko qu'on ne peut modifier que dans l'éditeur Godot. Dans cette phase, un niveau devient **un fichier de données que le jeu lit pour construire le niveau**. C'est ce qui rend possible un éditeur de niveaux, intégré au jeu ou externe : il n'aura qu'à lire et écrire ce format.

Le jeu ne change pas : les quatre niveaux convertis doivent être reconstruits à l'identique.

**Format retenu : JSON versionné, avec un schéma propre au jeu.**
- Il est lisible, et ses changements se relisent dans git.
- N'importe quel outil peut l'écrire, y compris un éditeur dans le jeu.
- Il est sûr à charger : un fichier JSON ne peut pas exécuter de code. Un `.tres` ou un `.tscn`, lui, peut contenir un script. Cela compte si des joueurs s'échangent un jour des niveaux.

Alternatives écartées :
- **Une ressource Godot `.tres` :** pratique dans l'inspecteur, mais propre à Godot et dangereuse à charger depuis un fichier externe.
- **Le format de LDtk ou de Tiled comme format principal :** il rendrait le jeu dépendant d'un outil tiers. Ces éditeurs restent utilisables à travers un convertisseur (voir [plus bas](#ensuite-léditeur-de-niveaux-hors-roadmap)).

### 8.1 Format de niveau v1

*F13 · S · risque faible · après 7.1 · fait*

- **Quoi :** définir et documenter le format dans `docs/LEVEL_FORMAT.md`. Un fichier de niveau contient :
  - un en-tête : `format_version`, l'identifiant et le nom du niveau ;
  - les réglages : limites et décalage de la caméra, point de départ, fond et environnement désignés par un identifiant ;
  - les couches de tuiles : rôle (peignable, terrain, décor), tileset et cellules (position, tuile de l'atlas, variante) ;
  - les entités : identifiant unique, type, position, rotation, échelle et propriétés (`color`, `time`, `length`, `direction`, `target_level`…) ;
  - les liens : les barrières commandées par chaque bouton, désignées par leurs identifiants.
- **Résultat :** tout ce que contiennent les quatre niveaux actuels s'exprime dans ce format, sans dépendre de Godot.
- **Réalisation :**
  - [LEVEL_FORMAT.md](LEVEL_FORMAT.md) décrit la version 1, avec un exemple complet et la correspondance avec les anciennes scènes.
  - Les trois couches ont un rôle : `paint` (`Platforms`), `terrain` (`Landscape`) et `decor` (`BackLandscape`). Une cellule est un tableau `[x, y, source, atlas_x, atlas_y, alternative]`, où l'alternative garde le codage des retournements de Godot : les niveaux en utilisent, surtout dans le terrain.
  - Les réglages reprennent les exports de caméra de l'étape 7.1, dont la marge gauche que règle le niveau 4. Le tileset, le fond et l'environnement sont désignés par un identifiant ; la version 1 n'en a qu'un de chaque, `cave`.
  - Une entité a un identifiant, qui devient le nom de son nœud : les tests et les captures retrouvent ainsi `Button` ou `Slime2` comme aujourd'hui. Les rotations sont en degrés. Les propriétés à choix (couleur du socle, sens d'une barrière ou d'un slime) s'écrivent par leur nom.
  - Un lien relie un bouton à une barrière. Il remplace un élément du tableau `targets` du bouton.
  - Le format n'a pas de dossiers. Les pics que le niveau 4 range dans un nœud `Spikes`, dont sept portent le même nom qu'un pic de la racine, deviendront des entités `Spikes_Spike`, `Spikes_Spike2`…
  - Les nombres sont écrits avec le moins de chiffres qui redonnent la même valeur au jeu. Les niveaux convertis seront donc reconstruits à l'identique, au prix de valeurs comme `-179.99985` degrés pour les pics retournés du niveau 4.

### 8.2 Catalogue d'entités

*F13 · M · risque faible · après la phase 6 et 8.1 · fait*

- **Quoi :**
  - Une ressource `EntityCatalog` associe chaque type du format (`slime`, `spike`, `stand`, `floor_switch`, `wall_switch`, `laser_barrier`, `teleporter`) à sa scène.
  - Pour chaque type, elle décrit les propriétés modifiables : nom, type de valeur, valeur par défaut et bornes.
  - Les entités ne se règlent que par ces propriétés exportées, ce que les phases 5 et 6 préparent.
- **Résultat :** le constructeur, le convertisseur et un futur éditeur partagent la même description des objets. Ajouter un type d'objet demande une scène et une entrée de catalogue.
- **Réalisation :**
  - `levels/entity_catalog.tres` est une ressource `EntityCatalog`. Elle liste les sept types (`EntityType`) : identifiant, scène, description et propriétés (`EntityProperty`).
  - Une propriété a un nom, celui de l'export de la scène, une sorte de valeur (nombre, entier, choix ou niveau), des bornes et une description. Un choix associe chaque nom du fichier à sa valeur dans le jeu : `green` au vert de `PaintColor`, `left` à `Vector2.LEFT` pour un slime. `to_data()` et `from_data()` convertissent les valeurs dans les deux sens.
  - La valeur par défaut d'une propriété n'est pas recopiée dans le catalogue : elle est lue sur une instance de la scène (`EntityType.get_default()`). Elle ne peut donc pas diverger de la scène.
  - Les boutons déclarent leurs liens : la propriété qui les reçoit (`targets`) et le type qu'ils commandent (`laser_barrier`).
  - Le catalogue désigne aussi le tileset, le fond et l'environnement `cave`. Il regroupe ainsi tout ce qu'un fichier de niveau nomme par un identifiant.
  - Les propriétés retenues sont les exports qui ont un sens d'un objet à l'autre. Les teintes des boutons (`color_off`, `color_on`) restent propres à leur scène.
  - `tests/level_format_test.gd`, lancé par le test automatique, vérifie le catalogue (`get_problems()` : scènes, propriétés existantes, défauts dans les bornes, liens), la conversion des valeurs, et que chaque objet des quatre scènes de niveau a un type dont il ne règle que les propriétés. Retirer `time` des boutons ou une valeur de `direction` des barrières le fait échouer.

### 8.3 Constructeur de niveau

*F13, F8 · M · risque moyen · après 7.1 et 8.2 · fait*

- **Quoi :**
  - `LevelBuilder` construit un niveau à partir d'un fichier. Il part de `level_base.tscn` (étape 7.1), remplit les couches de tuiles, instancie les entités, applique leurs propriétés, branche les liens et règle la caméra et le point de départ.
  - Dans `LevelSequence` (étape 4.3), les identifiants de niveau pointent désormais vers des fichiers de données.
- **Résultat :** le jeu charge ses niveaux depuis des données.
- **Réalisation :**
  - `LevelFile.read()` lit un fichier de niveau. `LevelBuilder.build()` en fait un niveau, qui n'est pas encore dans l'arbre : les objets se préparent (`_ready`) quand le niveau y entre, une fois tout branché.
  - Le constructeur instancie `level_base.tscn` et lui donne le nom tiré de l'identifiant (`level_1` donne `Level1`, comme la scène). Il règle `Spawn` et les exports de caméra de `Level`, qui font le reste comme à l'étape 7.1, puis l'environnement. Il ne remplace le fond que s'il diffère de celui de la base.
  - Les entités sont ajoutées après les nœuds de la base, dans l'ordre du fichier : c'est l'ordre des scènes héritées, donc le même ordre de dessin. Chacune porte le nom de son identifiant et a le niveau pour propriétaire. Les liens remplissent la propriété déclarée par le catalogue (`targets`).
  - Une entrée de `LevelSequence` a soit un fichier de niveau (`data_file`), soit une scène, gardée pour l'écran de fin. `LevelEntry.instantiate()` construit l'un ou instancie l'autre, et `get_problems()` signale une entrée sans l'un ni l'autre, avec les deux, ou dont le fichier manque.
  - `SceneRouter.load_level()` passe par la séquence. Un niveau construit n'a pas de fichier de scène qui permette de retrouver son identifiant : le routeur le note donc dans une métadonnée du niveau qu'il charge (`level_id`). Sans conteneur de niveaux, il remplace la scène courante par ce nœud (`change_scene_to_node`).
  - Godot reconnaît les fichiers `.json` comme des ressources (`JSON`) : un export du jeu les embarque avec les autres ressources.
  - Les quatre niveaux restent des scènes jusqu'à l'étape 8.4. `tests/fixtures/test_level.json` utilise tout le format : les trois couches, une cellule retournée, les sept types, une valeur de chaque sorte, une rotation, une échelle et trois liens. Le test vérifie le niveau construit, puis le fait jouer : le joueur est au sol à son point de départ, la caméra est réglée et les boutons commandent leurs barrières.

### 8.4 Conversion des quatre niveaux

*F13 · M · risque moyen · après 8.3 · fait*

- **Quoi :**
  - Un outil lancé en headless exporte chaque `level_N.tscn` vers `levels/data/level_N.json`.
  - Pour chaque niveau, on vérifie que le niveau reconstruit est identique à la scène d'origine :
    - mêmes cellules, entités, propriétés et liens ;
    - mêmes captures ;
    - test automatique au vert.
  - On supprime ensuite les scènes de niveau : les fichiers de données deviennent la seule source.
- **Résultat :** chaque niveau n'existe plus qu'en un seul exemplaire, lisible et comparable dans git.
- **Réalisation :**
  - `LevelExporter.describe()` fait l'inverse de `LevelBuilder` : il décrit un niveau en données. `LevelFile.write()` les écrit toujours de la même façon (voir [LEVEL_FORMAT.md](LEVEL_FORMAT.md#écriture-par-le-jeu)), avec le moins de chiffres qui redonnent la même valeur au jeu.
  - `tools/export_level.gd` a écrit `levels/data/level_1.json` à `level_4.json` (95 à 142 Ko, une ligne par cellule). L'exporteur n'a rien trouvé que le format ne sache pas décrire : il compare chaque objet à une instance neuve de sa scène, et signale toute propriété modifiée hors catalogue.
  - Vérifications, avant de supprimer les scènes :
    - un relevé de chaque niveau une fois dans l'arbre (chaque nœud, chaque propriété, les cellules de chaque couche, les positions globales, puis le joueur, la caméra et les slimes après 30 images) est identique, sur 30 000 lignes, entre la scène et le niveau construit depuis son fichier. Seule diffère la liste des enfants du niveau 4, où le nœud `Spikes` laisse place à ses pics ;
    - la trace des 14 slimes sur 600 images, joueur figé près de l'un d'eux, est identique au bit près ;
    - les captures restent dans le bruit habituel, cartes des niveaux comprises.
  - `level_sequence.tres` pointe vers les fichiers de niveau ; seul l'écran de fin reste une scène. Les quatre scènes de niveau sont supprimées.
  - Pour garder la possibilité de modifier un niveau dans l'éditeur Godot, `tools/import_level.gd` fait du fichier une scène de travail, que `tools/export_level.gd` reconvertit. L'aller-retour redonne des fichiers identiques. La scène contient une copie des nœuds de la base plutôt que d'en hériter, car `PackedScene.pack()` n'écrit pas de scène héritée hors de l'éditeur. Le dossier `levels/editing/` est ignoré par git.
  - Le constructeur note l'identifiant du niveau dans une métadonnée (`LevelSequence.LEVEL_ID_META`). Une scène de travail la garde : lancée seule avec F6, elle sait quel niveau suit.
  - Tests : chaque fichier de niveau est exactement ce que réécrit l'exporteur pour le niveau construit depuis lui, et une scène de travail redonne le niveau de la fixture. Le test du niveau joué sans scène principale charge désormais le niveau 1 par `SceneRouter`.

### 8.5 Validation, versions et aller-retour

*F13 · S · risque faible · après 8.3 · fait*

- **Quoi :**
  - Un validateur donne des messages clairs : type inconnu, propriété manquante ou hors bornes, lien vers une entité absente, identifiant de niveau inconnu.
  - Des migrations font passer un fichier d'une version du format à la suivante.
  - Un test d'aller-retour vérifie que charger, réécrire puis recharger un niveau donne le même niveau.
- **Résultat :** un éditeur ne peut pas produire un fichier que le jeu chargerait mal, et les anciens niveaux restent lisibles quand le format évolue.
- **Réalisation :**
  - `LevelValidator.validate()` renvoie la liste des problèmes d'un fichier, chacun précédé de son endroit, par exemple `entities[1] (Button).properties.time: 0 is out of bounds: at least 0.05`. Il vérifie les champs obligatoires et inconnus, les types de valeurs, les identifiants (forme, unicité, noms réservés de la base), les identifiants du catalogue, les cellules jusqu'à la tuile et la variante du tileset, les propriétés de chaque entité (bornes, choix, niveau existant dans la séquence) et les liens (entités existantes, types compatibles, doublons). La liste est dans [LEVEL_FORMAT.md](LEVEL_FORMAT.md#validation).
  - `LevelBuilder.load_file()` lit un fichier, le migre et le valide. Le jeu ne construit donc plus un niveau invalide : il signale chaque problème et ne charge pas le niveau. L'outil d'export valide aussi ce qu'il écrit.
  - `LevelMigrations` fait passer les données d'une version à la suivante jusqu'à la version courante, sans modifier les données reçues. La version 1 étant la première, la liste des migrations est vide. [LEVEL_FORMAT.md](LEVEL_FORMAT.md#versions) explique comment ajouter une version.
  - Tests :
    - les quatre niveaux et la fixture sont valides ;
    - aller-retour : lu, réécrit puis relu, chaque fichier redonne le même texte et les mêmes données ; construit puis reconverti, il redonne le même fichier ;
    - 18 fichiers fautifs, tirés de la fixture, donnent chacun le message attendu, et lui seul ;
    - deux fausses migrations (un format en version 3) amènent un fichier de version 1 ou 2 en version 3, sans toucher à l'original ;
    - le constructeur refuse un fichier invalide.
  - Lire, valider et construire un niveau prend environ 30 ms, dont la moitié pour la validation.

### Ensuite, l'éditeur de niveaux (hors roadmap)

L'éditeur est une nouvelle fonctionnalité, pas un refactoring : il n'est pas planifié ici. La phase 8 le rend possible, quelle que soit la voie choisie :

- **Éditeur intégré au jeu :**
  - il affiche le niveau avec `LevelBuilder` ;
  - il tire sa palette d'objets et son panneau de propriétés du catalogue ;
  - il enregistre les niveaux dans `user://levels/` avec le même format, et le validateur contrôle ce qu'il écrit.
- **Éditeur externe (LDtk ou Tiled, par exemple) :**
  - un convertisseur traduit leur export vers le format du jeu ;
  - le catalogue sert à générer la définition des entités côté éditeur.

Dans les deux cas, il faudra configurer les *terrains* de Godot 4 dans le tileset, pour pouvoir dessiner le décor sans choisir chaque tuile à la main. Le tileset actuel n'en a pas : le portage a converti les *autotiles* de Godot 3 en tuiles fixes.

## Corrections de défauts

Décision : les défauts sont corrigés au fil de la roadmap. Chaque correction est un commit séparé, posé juste après l'étape qui la rend simple, et décrit comme un changement de comportement.

| # | Défaut | Corrigé après l'étape |
| --- | --- | --- |
| D1 | Le HUD et le laser sont désynchronisés après un changement de niveau | 4.2 · corrigé |
| D2 | Un deuxième message de tutoriel est masqué trop tôt | 4.2 (`Timer` dédié dans `TextBox`) · corrigé |
| D3 | Le HUD est visible sur l'écran de fin | 4.1 · corrigé |
| D4 | La vitesse exportée du slime est ignorée | 7.4 · corrigé |
| D5 | La pause est possible sur l'écran de fin | 4.1 · corrigé |
| D6 | Les effets ponctuels ne sont jamais libérés | 6.6 · sans objet, erreur d'analyse |
| D7 | Le minuteur d'invincibilité n'est pas en `one_shot` | 6.4 · corrigé |
| D8 | Les réglages ne sont pas sauvegardés, et le plein écran est forcé à chaque lancement | 4.1 (`Settings` enregistré avec `ConfigFile`) · corrigé |
| D9 | Le code de `Player.die()` peut reprendre sur un nœud libéré | 7.2 · corrigé |
| D10 | Passer du violet au vert inverse la gravité | 5.4 · corrigé après la phase 8 |

## Décisions

Prises le 14 décembre 2026.

| # | Question | Décision |
| --- | --- | --- |
| 1 | Supprimer l'ancien pistolet, `TestScene`, les niveaux 5 et 6 et les assets inutilisés, après un tag d'archive ? | Oui (étapes 1.1 et 1.2) |
| 2 | Que faire de `paintrunner.exe` ? | Le retirer du dépôt, sans le publier en *release* (étape 1.2) |
| 3 | Arborescence par fonctionnalité, avec les assets bruts groupés par type ? | Oui (étape 3.1) |
| 4 | Remplacer `Global` par trois autoloads ? | Oui (étape 4.1) |
| 5 | Sortir les effets de couleur du joueur, malgré le risque sur les sensations de jeu ? | Oui (étape 5.4) |
| 6 | Ajouter une intégration continue ? | Oui, avec GitHub Actions (étape 0.3) |
| 7 | Corriger les défauts D1 à D9 ? | Oui, au fil des étapes, en commits séparés ([Corrections de défauts](#corrections-de-défauts)) |
| 8 | Décrire les niveaux par des données ? | Oui, ajouté le 14 décembre 2026 (phase 8), pour permettre à terme un éditeur de niveaux, externe ou intégré au jeu |
| 9 | Corriger D10, le rebond sur le vert qui inverse la gravité quand le joueur arrive du violet ? | Oui, le 14 décembre 2026, après la phase 8 |
