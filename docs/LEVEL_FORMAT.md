# Format des niveaux, version 4

Ce document décrit le fichier de données d'un niveau de Paint Runner. Le jeu construit un niveau à partir de ce fichier. Un éditeur de niveaux, intégré au jeu ou externe, n'a besoin que de lire et d'écrire ce format.

Le format ne dépend pas de Godot : il ne contient ni chemin de ressource, ni nom de nœud imposé, ni valeur au format de Godot. Ce qu'un niveau désigne (types d'objets, tileset, fond, environnement) est désigné par un identifiant, et c'est le catalogue du jeu qui traduit ces identifiants.

## Principes

- **Fichier :** du JSON en UTF-8, avec l'extension `.json`. Les niveaux du jeu sont rangés dans `levels/data/`.
- **Version :** chaque fichier indique la version du format dans `format_version`. Le jeu fait passer un fichier ancien à la version courante par des migrations, et il refuse un fichier plus récent que lui (voir [Versions](#versions)).
- **Unités :**
  - Les positions sont en pixels, dans le repère du niveau : l'axe x va vers la droite, l'axe y vers le bas.
  - Les angles sont en degrés, positifs dans le sens des aiguilles d'une montre (l'axe y étant vers le bas).
  - Les durées sont en secondes.
- **Nombres :** un nombre décimal est écrit avec le moins de chiffres possible, à condition de redonner la même valeur une fois lu par le jeu, qui stocke les positions en simple précision. C'est pourquoi des valeurs reprises des anciens niveaux, comme `-179.99985`, ne sont pas arrondies.
- **Valeurs par défaut :** un champ facultatif absent prend sa valeur par défaut. Un fichier écrit par le jeu omet les valeurs égales à leur défaut.
- **Champs inconnus :** ils sont refusés, pour qu'une faute de frappe ne passe pas inaperçue. Un outil peut ranger ses propres informations dans l'objet `meta`, que le jeu ignore.

## Exemple

Un niveau minuscule, valide mais sans intérêt de jeu : un bout de sol, un socle avec le laser vert, un bouton qui coupe une barrière verticale, un pic retourné et un téléporteur.

```json
{
  "format_version": 4,
  "id": "example",
  "name": "Example",
  "settings": {
    "spawn": [32, -16],
    "camera": {"offset": [72, -34], "limit_top": -200, "limit_bottom": 150, "drag_left_margin": 0.4},
    "background": "cave",
    "environment": "cave"
  },
  "layers": [
    {
      "role": "terrain",
      "tileset": "cave",
      "cells": [
        [0, 0, 0, 2, 3, 0],
        [1, 0, 0, 2, 3, 0],
        [2, 0, 0, 2, 3, 0],
        [0, 1, 0, 1, 6, 0],
        [1, 1, 0, 1, 6, 0],
        [2, 1, 0, 1, 6, 4096]
      ]
    }
  ],
  "entities": [
    {"id": "Stand", "type": "stand", "position": [64, -16], "properties": {"color": "green"}},
    {"id": "Button", "type": "floor_switch", "position": [96, 0], "properties": {"time": 2.5}},
    {"id": "Barrier", "type": "laser_barrier", "position": [128, -64], "properties": {"direction": "vertical", "length": 64}},
    {"id": "Spike", "type": "spike", "position": [160, -8], "rotation": 180},
    {"id": "Teleporter", "type": "teleporter", "position": [200, -16]}
  ],
  "links": [
    {"from": "Button", "to": "Barrier"}
  ]
}
```

## En-tête

| Champ | Type | Obligatoire | Description |
| --- | --- | --- | --- |
| `format_version` | entier | oui | Version du format. Cette page décrit la version `4`. |
| `id` | texte | oui | Identifiant du niveau : lettres minuscules, chiffres et `_`. C'est l'identifiant de la séquence des niveaux (`levels/level_sequence.tres`) et celui que nomme un téléporteur. |
| `name` | texte | non | Nom affichable du niveau. Par défaut, l'identifiant. |
| `settings` | objet | oui | Réglages du niveau, voir [Réglages](#réglages). |
| `layers` | tableau | non | Couches de tuiles, voir [Couches de tuiles](#couches-de-tuiles). Par défaut, aucune. |
| `entities` | tableau | non | Objets du niveau, voir [Entités](#entités). Par défaut, aucun. |
| `links` | tableau | non | Liens entre entités, voir [Liens](#liens). Par défaut, aucun. |
| `meta` | objet | non | Informations libres pour les outils, ignorées par le jeu. |

## Réglages

| Champ | Type | Obligatoire | Défaut | Description |
| --- | --- | --- | --- | --- |
| `spawn` | `[x, y]` | oui | | Point de départ et de réapparition du joueur. |
| `camera.offset` | `[x, y]` | non | `[72, -34]` | Position de la caméra par rapport au joueur. |
| `camera.limit_top` | entier | non | `-200` | Bord haut de la zone que la caméra peut montrer. |
| `camera.limit_bottom` | entier | non | `150` | Bord bas de cette zone. |
| `camera.drag_left_margin` | nombre de 0 à 1 | non | `0.4` | Distance dont le joueur peut aller à gauche de la caméra avant qu'elle le suive, en part de la demi-largeur de l'écran. |
| `background` | identifiant | oui | | Fond du niveau, parmi les fonds du catalogue. La version 4 n'en a qu'un : `cave`. |
| `environment` | identifiant | oui | | Environnement de rendu (lueur), parmi les environnements du catalogue. La version 4 n'en a qu'un : `cave`. |

L'objet `camera` est facultatif. Le zoom de la caméra et ses autres marges ne sont pas réglables : ils sont communs à tous les niveaux.

## Couches de tuiles

Un niveau a au plus une couche par rôle. Une couche absente est vide.

| Rôle | Description | Couche du jeu |
| --- | --- | --- |
| `paint` | Plateformes peignables par le laser. Elles portent les effets des couleurs. | `Platforms` |
| `terrain` | Sol, murs et plafonds, dessinés devant les objets. | `Landscape` |
| `decor` | Décor dessiné derrière les objets. | `BackLandscape` |

| Champ | Type | Obligatoire | Description |
| --- | --- | --- | --- |
| `role` | texte | oui | `paint`, `terrain` ou `decor`. |
| `tileset` | identifiant | oui | Tileset de la couche, parmi les tilesets du catalogue. La version 4 n'en a qu'un : `cave`, dont les tuiles font 16 × 16 pixels. |
| `cells` | tableau | oui | Les cellules occupées, dans n'importe quel ordre. |

Chaque cellule est un tableau de six entiers `[x, y, source, atlas_x, atlas_y, alternative]` :

- `x`, `y` : position de la cellule dans la grille. La cellule `[x, y]` couvre les pixels de `16·x` à `16·x + 16` en largeur, et de même en hauteur.
- `source` : source du tileset où se trouve la tuile. Le tileset `cave` n'en a qu'une, la source `0`.
- `atlas_x`, `atlas_y` : position de la tuile dans l'image de la source, en tuiles.
- `alternative` : variante de la tuile, combinée aux retournements de la cellule. La variante est le reste de la division par 4096 ; s'y ajoutent `4096` pour un retournement horizontal, `8192` pour un retournement vertical et `16384` pour une transposition (échange des axes). Ainsi `12288` est la tuile retournée dans les deux sens. Ce codage est celui de Godot.

Deux cellules d'une même couche ne peuvent pas avoir la même position.

## Entités

Une entité est un objet placé dans le niveau : un ennemi, un piège, un bouton…

| Champ | Type | Obligatoire | Défaut | Description |
| --- | --- | --- | --- | --- |
| `id` | texte | oui | | Identifiant unique dans le niveau : une lettre ou `_`, puis des lettres, des chiffres ou `_`. Il nomme l'objet dans le jeu, et les liens le désignent. |
| `type` | identifiant | oui | | Type de l'objet, parmi les types du catalogue (voir ci-dessous). |
| `position` | `[x, y]` | oui | | Position de l'objet. |
| `rotation` | nombre | non | `0` | Rotation, en degrés. |
| `scale` | `[x, y]` | non | `[1, 1]` | Échelle. `[-1, 1]` retourne l'objet horizontalement. |
| `properties` | objet | non | `{}` | Réglages propres au type. Une propriété absente prend sa valeur par défaut. |

Les identifiants des éléments communs à tous les niveaux sont réservés : `Player`, `Platforms`, `Landscape`, `BackLandscape`, `WorldEnvironment`, `ParallaxBackground`, `OutOfZone`, `Spawn`, `Lighting` et `PostProcess`.

L'ordre des entités compte peu, mais le jeu le respecte : à hauteur égale, une entité est dessinée par-dessus celles qui la précèdent.

### Types d'entités de la version 4

Les valeurs d'une propriété sont de l'un de ces types :

- **nombre** ou **entier**, éventuellement borné ;
- **choix**, un texte parmi une liste ;
- **liste de choix**, un tableau de textes pris dans une liste ;
- **niveau**, l'identifiant d'un niveau de la séquence, ou un texte vide.

| Type | Objet | Propriétés |
| --- | --- | --- |
| `slime` | Slime : patrouille, saute les murs bas et poursuit le joueur proche. La peinture sur laquelle il marche change ses déplacements. | `direction` : choix `left` ou `right`, défaut `right`, sens de départ.<br>`patrol_speed` : nombre ≥ 0, défaut `40`, vitesse de patrouille en px/s.<br>`chase_speed` : nombre ≥ 0, défaut `60`, vitesse de poursuite en px/s.<br>`laser_damage` : entier ≥ 0, défaut `10`, vie perdue à chaque image où le laser le touche. |
| `blotter` | Buvard : roule sur la rangée de tuiles peignables où il est posé et boit leur peinture. Sa position est le milieu de la case devant la rangée. Avec une rotation de 180°, il vit au plafond. | `speed` : nombre ≥ 0, défaut `24`, vitesse en px/s.<br>`drink_time` : nombre ≥ 0,05, défaut `0.6`, secondes pour boire une tuile.<br>`capacity` : entier ≥ 1, défaut `3`, tuiles bues avant d'être repu.<br>`digest_time` : nombre ≥ 0, défaut `4`, secondes de digestion.<br>`wake_distance` : nombre ≥ 1, défaut `160`, distance en pixels au-delà de laquelle il dort.<br>`laser_damage` : comme `slime`, sauf pour le laser de la dernière couleur bue, qui ne lui retire rien. |
| `spike` | Pic : tue le joueur, les slimes et les buvards au contact. Pointe vers le haut sans rotation. | aucune |
| `stand` | Socle portant un laser, que le joueur ramasse en le touchant. | `color` : choix `blue`, `green`, `purple` ou `red`, défaut `blue`, couleur du laser. |
| `floor_switch` | Bouton au sol, enfoncé par le joueur ou par un slime. | `time` : nombre ≥ 0,05, défaut `1`, secondes pendant lesquelles il reste enfoncé une fois libéré.<br>`hold` : nombre ≥ 0, défaut `0`, secondes pendant lesquelles il faut rester dessus avant qu'il s'enfonce. |
| `wall_switch` | Bouton mural, activé par le laser du joueur. | `time` : comme `floor_switch`. |
| `laser_barrier` | Barrière laser : tue le joueur, les slimes et les buvards, coupée tant qu'un de ses boutons est enfoncé. | `direction` : choix `horizontal` (vers la droite) ou `vertical` (vers le bas), défaut `horizontal`.<br>`length` : nombre ≥ 1, défaut `48`, longueur du rayon en pixels. |
| `teleporter` | Téléporteur de fin de niveau. | `target_level` : niveau, défaut vide. Vide, le téléporteur mène au niveau suivant de la séquence. |
| `mirror` | Miroir : renvoie le laser du joueur, des deux côtés, et sa portée repart de zéro. Sa position est son milieu. Il est horizontal sans rotation. | `length` : nombre ≥ 8, défaut `48`, longueur en pixels. |
| `glass` | Vitre teintée : le laser du joueur la traverse et prend sa couleur. Le joueur et les slimes ne passent pas. Sa position est son milieu. Elle est horizontale sans rotation. | `color` : choix `blue`, `green`, `purple` ou `red`, défaut `red`, couleur que prend le laser.<br>`length` : comme `mirror`. |
| `mural` | Fresque : un bouton enfoncé tant que les tuiles peignables placées dessous ont ses couleurs. Elle regarde la première rangée de tuiles peignables sous elle, à dix cases au plus. Sa position est le milieu de la case de sa première couleur, à la verticale de la première tuile. | `pattern` : liste d'au moins un choix parmi `neutral`, `blue`, `green`, `purple` et `red`, défaut `["blue"]`, couleurs attendues de gauche à droite. |
| `facet` | Facette : un hérisson de cristal qui renvoie le laser du joueur le long du piquant de sa couleur, d'où qu'il arrive. Un tir l'arrête. La peinture sur laquelle elle marche change ses déplacements, et rien ne la tue. Sa position est le milieu de la case au-dessus de son sol. | `direction` : comme `slime`.<br>`speed` : nombre ≥ 0, défaut `24`, vitesse en px/s.<br>`dazzle_time` : nombre ≥ 0,05, défaut `0.5`, secondes pendant lesquelles elle reste éblouie, sans marcher, après la fin du tir. |

Le catalogue du jeu, [entity_catalog.tres](../levels/entity_catalog.tres), fait foi pour ces types et leurs propriétés. Un éditeur de niveaux peut y lire la description de chaque propriété, et la valeur par défaut est celle de la scène de l'objet.

## Liens

Un lien fait commander une entité par une autre. En version 4, un bouton (`floor_switch` ou `wall_switch`) ou une fresque (`mural`) commande des barrières laser (`laser_barrier`) : il les coupe tant qu'il est enfoncé, et la fresque tant que ses tuiles sont justes.

| Champ | Type | Obligatoire | Description |
| --- | --- | --- | --- |
| `from` | identifiant d'entité | oui | L'entité qui commande : un bouton ou une fresque. |
| `to` | identifiant d'entité | oui | L'entité commandée : une barrière. |

Un bouton peut commander plusieurs barrières, et une barrière peut être commandée par plusieurs boutons. Un même lien ne peut pas apparaître deux fois.

## Ce que le format ne décrit pas

Tout ce qui est commun aux niveaux vient de la scène de base `levels/level_base.tscn`, et non du fichier :

- le joueur et sa caméra (zoom, marges de droite et du bas) ;
- l'environnement et le fond, choisis par leur identifiant mais définis une fois pour tous les niveaux ;
- la zone hors-jeu, qui fait réapparaître le joueur tombé ;
- l'ordre d'affichage des trois couches de tuiles et leur réglage.

L'ordre des niveaux n'est pas non plus dans le fichier : c'est la séquence des niveaux qui associe chaque identifiant à son fichier. Elle peut aussi donner des lasers au joueur dès le début d'un niveau (`lasers` de `LevelEntry`).

## Validation

Le jeu valide un fichier avant de construire le niveau, et refuse un fichier qui a un problème. Le validateur, `LevelValidator`, donne un message par problème, précédé de l'endroit du fichier. Il vérifie :

- les champs obligatoires et les champs inconnus de chaque objet ;
- le type de chaque valeur : nombre, nombre entier, texte, `[x, y]`, cellule de six entiers ;
- l'identifiant du niveau et ceux des entités : leur forme, leur unicité, les noms réservés ;
- les identifiants du catalogue : fond, environnement, tileset et type d'entité ;
- les rôles des couches, chacun au plus une fois ;
- les cellules : position déjà occupée, source, tuile et variante présentes dans le tileset ;
- les propriétés de chaque entité : propriété connue de son type, bornes, choix possibles, taille des listes, et niveau existant dans la séquence pour un téléporteur ;
- les liens : entités existantes, types compatibles, lien répété.

Exemples de messages :

```text
entities[1] (Button).properties.time: 0 is out of bounds: at least 0.05
entities[0] (Stand).properties.color: "pink" is not one of the choices (blue, green, purple, red)
entities[7] (Teleporter).properties.target_level: unknown level "level_9", see res://levels/level_sequence.tres
links[3]: a slime cannot command a laser_barrier
entities[11] (Mural).properties.pattern: 0 items is out of bounds: at least 1
layers[0].cells[0]: the source 0 has no tile (99, 0)
format_version: version 5 is newer than this game, which reads up to version 4
```

Un éditeur de niveaux peut appeler `LevelValidator.validate()` sur ce qu'il s'apprête à écrire.

## Versions

Cette page décrit la version 4 :

| Version | Changement | Migration depuis la version précédente |
| --- | --- | --- |
| 1 | Première version | |
| 2 | Type d'entité `blotter` | Aucune donnée ne change |
| 3 | Types d'entités `mirror`, `glass` et `mural`, propriété `hold` de `floor_switch` | Aucune donnée ne change |
| 4 | Type d'entité `facet` | Aucune donnée ne change |

Quand le format change, sa version augmente, et une migration fait passer les fichiers de la version précédente à la nouvelle :

- `LevelFile.FORMAT_VERSION` donne la version que le jeu écrit et lit ;
- `LevelMigrations` applique les migrations une version après l'autre, à la lecture, avant la validation ;
- un fichier plus récent que le jeu est refusé.

Pour changer le format :

1. augmenter `LevelFile.FORMAT_VERSION` ;
2. ajouter à `LevelMigrations.get_steps()` la fonction qui transforme les données de la version précédente en données de la nouvelle ;
3. décrire la nouvelle version dans cette page ;
4. réécrire les niveaux du jeu dans la nouvelle version, avec `tools/import_level.gd` puis `tools/export_level.gd`.

Tout changement du format demande une nouvelle version, même l'ajout d'un champ facultatif ou d'un type d'entité : une version plus ancienne du jeu les refuserait, car elle ne les connaît pas.

## Écriture par le jeu

Le jeu et ses outils écrivent les fichiers de façon stable, pour que leurs changements se relisent dans git :

- indentation de deux espaces ;
- un tableau ou un objet qui tient sur une ligne de 100 caractères est écrit sur une ligne : chaque cellule et la plupart des entités occupent une ligne ;
- les champs dans l'ordre de cette page, les cellules triées par ligne puis par colonne.

## Modifier un niveau dans l'éditeur Godot

En attendant un éditeur de niveaux, deux outils font passer un niveau par une scène Godot :

```sh
godot --headless --path . --script tools/import_level.gd -- \
    levels/data/level_1.json levels/editing/level_1.tscn
godot --headless --path . --script tools/export_level.gd -- \
    levels/editing/level_1.tscn levels/data/level_1.json
```

- Le premier construit le niveau et l'enregistre comme scène. On la modifie dans l'éditeur : tuiles, objets, réglages de caméra, marqueur `Spawn`. F6 la lance, avec les niveaux suivants.
- Le second réécrit le fichier de niveau. Il s'arrête sur ce que le format ne sait pas décrire : un objet absent du catalogue, une propriété hors catalogue modifiée, un lien vers un nœud qui n'est pas une entité.
- La scène n'est qu'une copie de travail : le jeu lit le fichier. Le dossier `levels/editing/` est ignoré par git.
- Un nœud `Node2D` sans transformation peut regrouper des objets dans la scène. Le format n'a pas de dossiers : ses objets deviennent des entités nommées d'après leur chemin.

## Correspondance avec les anciennes scènes

Les quatre niveaux de la version Godot (`level_1.tscn` à `level_4.tscn`) ont été convertis à l'étape 8.4 de la roadmap, puis supprimés. Ils s'exprimaient entièrement dans ce format :

| Dans la scène | Dans le fichier |
| --- | --- |
| Exports `camera_*` de la racine `Level` | `settings.camera` |
| Position du marqueur `Spawn` | `settings.spawn` |
| Couches `Platforms`, `Landscape` et `BackLandscape` | `layers`, rôles `paint`, `terrain` et `decor` |
| Instance d'un objet, son nom | Entité, son `id` |
| Scène de l'objet | `type` |
| `rotation` (radians) | `rotation` (degrés) |
| Exports de l'objet (`color`, `time`, `length`, `direction`, `target_level`…) | `properties`, les énumérations écrites par leur nom |
| `targets` d'un bouton | Un lien par barrière, dans l'ordre de `targets` |

Le niveau 4 rangeait une partie de ses pics dans un nœud `Spikes`, et sept d'entre eux portaient le même nom qu'un pic de la racine. Ces pics sont devenus des entités nommées d'après leur chemin (`Spikes_Spike`, `Spikes_Spike2`…), à leur place dans l'ordre des objets.
