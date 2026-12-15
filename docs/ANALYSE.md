# Paint Runner : analyse du jeu et du code

Paint Runner est un jeu de plateforme 2D créé en 2021 pour la Jame Gam #11 (thème *4 Colors*, contrainte *A Gun*). En décembre 2026, il a été porté de Godot 3.3 Mono (C#) vers Godot 4.8 en GDScript.

Ce document décrit le jeu tel qu'il fonctionne après le portage, puis son architecture et les points faibles du code. La roadmap de refactoring qui en découle est dans [ROADMAP_REFACTORING.md](ROADMAP_REFACTORING.md).

Les captures sont prises automatiquement dans le jeu en 1280×720 par `tools/capture_docs.gd`, qui ajoute aussi des repères sur les cartes de niveau.

## Sommaire

1. [En bref](#1-en-bref)
2. [Le jeu](#2-le-jeu)
3. [Architecture](#3-architecture)
4. [Diagnostic du code](#4-diagnostic-du-code)
5. [Défauts de comportement relevés](#5-défauts-de-comportement-relevés)

## 1. En bref

| Élément | Valeur |
| --- | --- |
| Moteur | Godot 4.8, GDScript uniquement, rendu Forward+ |
| Affichage | 1280×720, mode d'étirement `canvas_items`, pixel art en filtrage *nearest* |
| Code | 25 scripts `.gd`, environ 1 170 lignes |
| Scènes | 30 scènes d'objets dans `scenes/`, 5 menus, 7 niveaux (4 jouables, 2 prototypes, 1 écran de fin) |
| Assets | 118 images PNG, 13 sons et musiques, 3 tilesets, 1 police |
| Tests | un test automatique de bout en bout, `tests/smoke_test.gd` (ajouté à l'étape 0.1 de la roadmap) |

## 2. Le jeu

### 2.1 Principe

Le joueur traverse quatre grottes. Dans chaque niveau, il ramasse sur un socle un nouveau laser de peinture. Le laser repeint les plateformes *peignables*, reconnaissables à leurs hachures orange et noires quand elles sont neutres. La couleur d'une plateforme change la façon dont le joueur s'y déplace.

![Le joueur peint une plateforme en rouge ; à gauche, des plateformes déjà peintes en bleu, vert et violet](images/paint_colors.png)

| Couleur | Nom dans le HUD | Effet | Laser obtenu au |
| --- | --- | --- | --- |
| Bleu | Speed | Accélère jusqu'à 250 px/s au lieu de 75 tant qu'on court dessus | Niveau 1 |
| Vert | Jump | Rebond automatique, d'autant plus haut que la chute était longue (force de 170 à 500) | Niveau 2 |
| Rouge | Sticky | Peinte au plafond, colle le joueur dessous : la gravité est suspendue | Niveau 3 |
| Violet | Gravity | Sauter depuis une plateforme violette inverse la gravité | Niveau 4 |

| Rouge : collé au plafond (niveau 3) | Violet : gravité inversée (niveau 4) |
| --- | --- |
| ![Joueur collé sous un plafond peint en rouge](images/sticky.png) | ![Joueur la tête en bas sous une plateforme violette](images/gravity.png) |

Depuis un ajout fait après la phase 8, la peinture agit aussi sur les slimes qui marchent dessus :

| Couleur | Effet sur le slime |
| --- | --- |
| Bleu | Il marche jusqu'à trois fois plus vite et tombe au bord au lieu de faire demi-tour |
| Vert | Il rebondit sur place, assez haut pour que le joueur passe dessous |
| Rouge | Il reste collé au milieu de sa tuile tant qu'elle est rouge. Le toucher blesse toujours. |
| Violet | Sa gravité s'inverse dès qu'il marche dessus, et il part marcher au plafond. Un slime qui patrouille fait demi-tour devant le violet, comme au bord du vide : il faut l'attirer, ou peindre sous lui. |

Les slimes deviennent donc des outils : un slime collé sur un bouton au sol le garde enfoncé, et les pics et les barrières laser tuent ceux qu'on y attire. Dans les quatre niveaux, aucun bouton au sol n'a été placé pour cela. Une des [salles d'énigmes](#les-salles-dénigmes) repose dessus. [La Facette](#la-facette) marche comme le slime, et la peinture a les mêmes effets sur elle, sauf que le bleu ne la fait pas tomber et qu'elle ne se méfie pas du violet.

Le clic droit passe au laser suivant parmi ceux déjà ramassés. Les commandes complètes sont dans le [README](../README.md#controls).

### 2.2 Éléments de niveau et dangers

| Élément | Comportement | Script |
| --- | --- | --- |
| Socle (*Stand*) | Donne un laser et affiche un message de tutoriel | [stand.gd](../level_objects/stand/stand.gd) |
| Slime | Patrouille, saute par-dessus les murs et fonce sur le joueur quand il entre dans sa zone de détection (vitesse 40 puis 60). Au contact, il inflige 20 dégâts, suivis d'une seconde d'invincibilité. Il a 300 PV ; le laser lui en retire 10 par image de physique, soit environ 0,5 s de tir continu pour le tuer. | [slime.gd](../enemies/slime/slime.gd) |
| Buvard (*Blotter*) | Ajouté après la phase 8. Il roule sur une rangée de tuiles peignables, au sol ou au plafond, et boit leur peinture (voir [plus bas](#le-buvard)). Au contact, il inflige 10 dégâts. Il a 180 PV, soit 0,3 s de tir continu. | [blotter.gd](../enemies/blotter/blotter.gd) |
| Facette (*Facet*) | Ajoutée pour les énigmes. Un hérisson de cristal, neutre et indestructible, qui renvoie le laser le long du piquant de sa couleur (voir [plus bas](#la-facette)). | [facet.gd](../enemies/facet/facet.gd) |
| Pics (*Spike*) | Mort immédiate (100 dégâts), y compris pour les slimes depuis qu'ils réagissent à la peinture, et pour les buvards. Une Facette fait demi-tour. | [spike.tscn](../level_objects/spike/spike.tscn), avec une zone [ContactDamage](../components/contact_damage.gd) depuis l'étape 6.5 (`death_object.gd` avant) |
| Barrière laser | Mort immédiate, y compris pour les slimes et les buvards. Une Facette fait demi-tour. Elle est coupée tant que le bouton ou la fresque qui lui est relié est actif. | [laser_barrier.gd](../level_objects/laser_barrier/laser_barrier.gd), qui remplace depuis l'étape 6.1 `horizontal_laser.gd` et `vertical_laser.gd` |
| Bouton au sol | Actif tant que le joueur ou un slime est dessus, puis pendant `time` secondes (0,25 s au niveau 1, 5 s au niveau 4). Avec `hold`, ajouté pour les énigmes, il faut rester dessus ce nombre de secondes avant qu'il s'active, et une jauge le montre. | [floor_switch.gd](../level_objects/switches/floor_switch.gd) (`floor_button.gd` avant l'étape 6.2) |
| Bouton mural | S'active quand le laser le touche, puis reste actif `time` secondes (1 s si `time` vaut 0, à cause de la valeur par défaut du `Timer`) | [wall_switch.gd](../level_objects/switches/wall_switch.gd) (`wall_button.gd` avant l'étape 6.2) |
| Miroir (*Mirror*) | Ajouté pour les énigmes. Renvoie le laser, des deux côtés. La portée de 300 px repart de zéro. | [mirror.gd](../level_objects/mirror/mirror.gd) |
| Vitre teintée (*TintedGlass*) | Ajoutée pour les énigmes. Le laser la traverse et prend sa couleur, même si le joueur n'a pas ce laser. Ni le joueur ni les slimes ne passent. | [tinted_glass.gd](../level_objects/glass/tinted_glass.gd) |
| Fresque (*Mural*) | Ajoutée pour les énigmes. Un bouton actif tant que les tuiles peignables placées dessous ont ses couleurs, tuiles neutres comprises. Un voyant par tuile montre ce qui est juste, et chaque couleur porte aussi un signe. | [mural.gd](../level_objects/switches/mural.gd) |
| Zone hors-jeu | Placée sous le niveau, elle renvoie le joueur au point de départ et lui inflige 30 dégâts | [out_of_zone.tscn](../level_objects/out_of_zone/out_of_zone.tscn), une zone `ContactDamage` depuis l'étape 6.5 (`out_of_zone.gd` avant) |
| Téléporteur | Joue une animation, puis charge le niveau suivant. Depuis l'animation de téléportation ajoutée après la phase 8, le joueur s'arrête et glisse au centre du socle. Une colonne de lumière monte avec des étincelles, et le joueur s'y efface en 0,75 s : il brille, puis s'amincit en un trait. Pendant ce temps, il n'obéit plus aux commandes et ne subit aucun dégât. | [teleporter.gd](../level_objects/teleporter/teleporter.gd), [Player.teleport_from](../player/player.gd#L171) |

Le joueur a 100 PV, affichés en haut à gauche. À 0, il clignote puis réapparaît au point de départ du niveau avec 100 PV. Il n'y a pas de *game over*, et la peinture posée reste en place, sauf celle que boit un Buvard.

| Ramassage du laser bleu : HUD et message | Slimes et leur barre de vie |
| --- | --- |
| ![Le HUD affiche Speed et le message du laser bleu](images/pickup.png) | ![Deux slimes sur une plateforme neutre](images/slime.png) |

| Niveau 4 : barrières laser verticales et inclinée, pics | Niveau 2 : trois barrières coupées par un bouton mural |
| --- | --- |
| ![Barrières laser et pics du niveau 4](images/traps.png) | ![Puits barré par trois lasers horizontaux](images/wall_button.png) |

#### Le Buvard

| Un Buvard du niveau 2 boit sa troisième tuile |
| --- |
| ![Un Buvard presque plein de peinture bleue sur une plateforme dont trois tuiles sont redevenues neutres](images/blotter.png) |

Il oblige à repeindre, et à changer de laser pendant un combat :

- **Il dort** tant que le joueur est à plus de 160 px. Il ne peut donc pas vider un niveau avant l'arrivée du joueur.
- **Il boit** la tuile peinte la plus proche en 0,6 s, et elle redevient neutre. Il roule à 24 px/s d'une tuile à l'autre, sans jamais quitter sa rangée. Il laisse les couleurs dont le joueur n'a pas encore le laser : tout ce qu'il efface peut être repeint.
- **Il est repu** après trois tuiles, et s'arrête 4 s pour digérer. Cette peinture est alors perdue.
- **Le laser de la dernière couleur bue glisse sur lui.** Les autres le blessent. Blanc, il les craint tous.
- **En éclatant**, il rend les tuiles qu'il n'a pas digérées, dans la dernière couleur bue. Il repeint les plus proches qui n'ont pas déjà cette couleur.

Il ne subit aucun effet de la peinture et n'enfonce pas les boutons au sol. Boire le rouge libère ce qui y était collé : le joueur tombe du plafond, et un slime repart.

#### La Facette

| Le laser vert entre de côté et sort par le piquant vert |
| --- |
| ![Une Facette éblouie par le laser vert, qui repart vers le haut le long de son piquant vert](images/facet.png) |

Elle transforme la couleur en direction. C'est un relais du laser, comme un miroir, mais qui se promène :

- **Elle a un piquant par couleur.** Le laser sort toujours par celui de sa couleur, d'où qu'il arrive : il suffit de la regarder pour savoir où ira le tir. Quand elle va vers la droite, le bleu sort à 20° au-dessus du sol, le vert à 65°, le violet à 115° et le rouge à 160°. La portée de 300 px repart de zéro.
- **Ses piquants se tournent avec elle.** Quand elle fait demi-tour, le bleu et le rouge échangent leurs directions, le vert et le violet aussi. Au plafond, les quatre pointent vers le bas.
- **Un tir l'éblouit.** Elle s'arrête tant que le laser la touche, puis repart 0,5 s après. Elle sonne alors d'une note de cristal, plus ou moins aiguë selon la couleur. La ligne de visée la traverse sans l'éblouir : on peut donc préparer son tir pendant qu'elle marche.
- **La peinture la déplace.** Sur le bleu, elle va trois fois plus vite. Le vert la fait rebondir sur place, le rouge la colle et le violet l'envoie au plafond.
- **Rien ne la blesse**, et elle ne blesse personne. Elle marche à 24 px/s et fait demi-tour devant les murs, les bords, les vitres, les pics et les barrières allumées. Le joueur et les slimes passent au travers, et elle n'enfonce pas les boutons au sol.

### 2.3 Les niveaux

| Niveau | Laser obtenu | Contenu | Suite |
| --- | --- | --- | --- |
| 1 | Bleu | 5 slimes, 1 pic, 1 barrière verticale et son bouton au sol | Niveau 2 |
| 2 | Vert | 4 slimes, 1 buvard, 3 barrières horizontales et un bouton mural | Niveau 3 |
| 3 | Rouge | 2 slimes, 2 buvards (dont 1 au plafond), 12 pics, 2 barrières horizontales et 2 boutons muraux | Niveau 4 |
| 4 | Violet | 3 slimes, 1 buvard, 34 pics, 3 barrières (2 verticales, 1 inclinée) et 2 boutons au sol | Écran de fin |
| 5 | aucun | Prototype : 29 pics, pas de téléporteur. Aucun niveau n'y mène. | aucune |
| 6 | aucun | Prototype presque vide. Aucun niveau n'y mène. | Écran de fin |

**Niveau 1**
![Carte du niveau 1](images/level1_map.png)

**Niveau 2**
![Carte du niveau 2](images/level2_map.png)

**Niveau 3**
![Carte du niveau 3](images/level3_map.png)

**Niveau 4**
![Carte du niveau 4](images/level4_map.png)

#### Les salles d'énigmes

Ajoutées après la phase 8. Sept salles d'un écran où le laser sert à réfléchir. Elles ne sont pas encore placées dans le jeu : aucun niveau n'y mène. Leur ordre et les lasers que chacune donne au départ sont dans [room_sequence.tres](../levels/room_sequence.tres), et [tools/play_rooms.tscn](../tools/play_rooms.tscn) permet d'y jouer (voir le [README](../README.md#development)).

| 1. Le miroir (laser bleu) | 2. La vitre (bleu, vert) |
| --- | --- |
| ![Le laser bleu passe sous un pilier, rebondit sur un miroir et atteint le bouton caché derrière](images/room_1.png) | ![Le laser vert rebondit sur le miroir du plafond, par-dessus une vitre rouge, et complète la fresque](images/room_2.png) |
| Le bouton est derrière le pilier. Un tir sous le pilier, vers le miroir, revient dessus. | La fresque demande bleu, rouge, vert. La vitre donne le rouge de la tuile du milieu, et le miroir du plafond laisse passer les deux autres couleurs. |
| **3. La fresque effacée (bleu, vert, rouge)** | **4. Le slime captif (les quatre)** |
| ![Un Buvard repu a vidé trois tuiles et le joueur peint la dernière en vert](images/room_3.png) | ![Le laser rouge rebondit sur deux miroirs jusqu'à la tuile du bouton](images/room_4.png) |
| Trois tuiles doivent redevenir neutres, et seul le Buvard le peut. Il faut le laisser boire, puis peindre les deux autres pendant qu'il digère. | Le bouton demande un poids pendant une seconde. Par les deux miroirs, le rouge y colle le slime. La vitre, elle, change le rouge en vert. |
| **5. L'éventail (bleu, vert)** | **6. Le chassé-croisé (bleu, vert)** |
| ![Le laser vert passe par une Facette et monte jusqu'au bouton du plafond](images/room_5.png) | ![Le laser bleu passe par une Facette, traverse une vitre verte et complète la fresque](images/room_6.png) |
| Le bouton est au fond d'un puits, au plafond. Il faut tirer en vert quand la Facette passe dessous, dans le bon sens. | La fresque demande bleu, puis vert. Chaque tuile ne reçoit la bonne couleur qu'à travers une vitre, donc avec le laser de l'autre : le vert la peint en bleu, et le bleu en vert. |
| **7. Tête en bas (vert, violet)** | |
| ![La Facette marche au plafond et renvoie le laser violet derrière le rocher](images/room_7.png) | |
| La fresque est derrière un rocher. Peindre du violet devant la Facette l'envoie au plafond. De là-haut, ses piquants visent les deux tuiles, chacune dans un sens de marche. | |

Un slime tué ou un Buvard abattu trop tôt rendent une salle insoluble. La touche R et le bouton *Restart level* du menu pause recommencent donc le niveau en cours. Le joueur garde ses lasers. Cela marche aussi dans les quatre niveaux.

Le test de fumée joue la solution de chaque salle. Dans les trois salles à miroirs et les trois salles à Facette, il tire aussi dans toutes les directions depuis les endroits où le joueur peut se tenir, pour vérifier qu'aucun tir direct ne contourne la solution. Dans les salles 6 et 7, une barrière que rien ne coupe garde le joueur à distance : la toucher le ramène au départ.

### 2.4 Menus

| Écran titre | Réglages |
| --- | --- |
| ![Écran titre](images/title.png) | ![Réglages : volumes et plein écran](images/settings.png) |
| **Pause** | **Crédits** |
| ![Menu pause par-dessus le niveau 4](images/pause.png) | ![Crédits](images/credits.png) |

L'écran de fin affiche « Thank you for playing my Game! », puis revient à l'écran titre à la fin de son animation.

![Écran de fin](images/level_end.png)

## 3. Architecture

### 3.1 Arbre des scènes pendant le jeu

`Global.tscn` est la scène principale du projet. Ce n'est pas un *autoload* : les autres scripts la trouvent par son chemin absolu `/root/Global`.

```text
Global (Node, global.gd) : état partagé, volumes, armes, pause, navigation
├── Music (AudioStreamPlayer) : theme.wav en boucle, bus Music
├── SceneLoader (Node2D, scene_loader.gd) : contient le niveau courant
│   └── LevelN (Node2D ; depuis l'étape 7.1, `level.gd`, hérite de `level_base.tscn` ; depuis l'étape 8.4, construit à partir de `levels/data/level_N.json`)
│       ├── WorldEnvironment : glow 2D
│       ├── Lighting, PostProcess : pénombre, ombres, lumières et image finale (ajoutés après la phase 8, voir 3.7)
│       ├── Player (CharacterBody2D, player.gd ; depuis l'étape 7.2, avec `Controls` et `Sprite` (`player_controls.gd`, `player_animator.gd`))
│       │   ├── Camera2D : limites propres à chaque niveau
│       │   └── Weapon (RayCast2D, laser.gd) : 4 Line2D et 4 bras, un par couleur (un seul de chaque depuis l'étape 5.2)
│       ├── Platforms (TileMapLayer, groupe "paint_platforms") : tuiles peignables (`paint_layer.gd` depuis l'étape 5.3)
│       ├── Landscape, BackLandscape (TileMapLayer) : décor et collisions
│       ├── ParallaxBackground
│       └── Slime, Spike, Stand, Teleporter, OutOfZone, boutons, barrières
├── UI (CanvasLayer, ui.gd) : HUD (GameUI.tscn), vie, laser courant, message
└── Menu (CanvasLayer, menu.gd) : un menu à la fois (TitleScreen, Settings, Credits, Pause)
```

### 3.2 Enchaînement des écrans

```mermaid
flowchart LR
    Title[Écran titre] -->|Play| L1[Niveau 1]
    Title --> Settings[Réglages]
    Title --> Credits[Crédits]
    L1 -->|téléporteur| L2[Niveau 2] -->|téléporteur| L3[Niveau 3] -->|téléporteur| L4[Niveau 4]
    L4 -->|téléporteur| End[Écran de fin]
    End -->|fin de l'animation| Title
    L1 & L2 & L3 & L4 -.->|Échap| Pause
    Pause -->|Resume| L1
    Pause -->|Restart level| L1
    Pause --> Settings
    Pause -->|Main menu| Title
    Settings -->|Back| Title
```

`SceneLoader.load_level("2")` charge `res://scenes/levels/Level2.tscn`. Le téléporteur du niveau 4 a `teleport_to = "End"`, qui charge `LevelEnd.tscn`. `Menu.load_menu("Pause")` charge `res://scenes/menu/Pause.tscn` de la même manière. Le menu Réglages revient au menu qui l'a ouvert grâce à `Menu.back_menu`. Depuis l'étape 4.3, l'ordre des niveaux est dans `levels/level_sequence.tres`, et les menus sont référencés par des scènes exportées.

### 3.3 Communication entre objets

| Mécanisme | Où |
| --- | --- |
| Chemin absolu `get_node("/root/Global")` | 10 scripts : player, laser, slime, stand, teleporter, title_screen, pause, settings, credits, level_end |
| Appels directs au HUD (`_global.ui.set_life`, `set_weapon`, `show_text`). Depuis l'étape 4.2, le HUD écoute les signaux de `GameState`. | [player.gd](../player/player.gd), [laser.gd](../player/laser_weapon.gd), [stand.gd](../level_objects/stand/stand.gd) |
| Test de type `body is Player` dans les zones de contact | death_object, out_of_zone, barrières, boutons, slime, stand, teleporter. Depuis l'étape 6.5, les pièges et le slime passent par [contact_damage.gd](../components/contact_damage.gd). |
| Groupe `paint_platforms` pour trouver la couche peignable | [player.gd:74](../player/player.gd#L74), [laser.gd:47](../player/laser_weapon.gd#L47) |
| Signal `status_changed(bool)` des boutons, relié à `toggle_laser` des barrières dans chaque niveau. Depuis l'étape 6.2, chaque bouton a la liste `targets` de ses barrières ; depuis l'étape 8.4, ce sont les liens (`links`) des fichiers de niveau. | `[connection]` dans les fichiers `Level*.tscn` ; depuis l'étape 8.4, [levels/data/](../levels/data/level_1.json) |
| Le laser teste le type de ce qu'il touche : `WallButton`, puis `Slime`, sinon il peint. Depuis l'étape 5.3, il appelle la méthode `on_laser_hit` de sa cible. Depuis l'ajout des énigmes, il appelle d'abord `relay_laser` des miroirs, des vitres et des Facettes qu'il rencontre. | [laser.gd:69-73](../player/laser_weapon.gd#L69-L73) |
| Pistes d'animation qui appellent des méthodes | `Teleporter.teleport()`, `LevelEnd.end()` |

### 3.4 La peinture

Les tuiles peignables sont dans la source 0 du tileset `CaveTileSet.tres`. L'atlas range 5 blocs de 3×2 tuiles côte à côte, un par couleur, dans l'ordre de l'énumération `PaintTiles.PaintColor` :

![Atlas des tuiles peignables : neutre, bleu, vert, violet, rouge](images/paint_atlas.png)

- **Lire une couleur :** [`PaintTiles.get_color`](../paint/paint_tiles.gd#L26) divise la coordonnée x de la tuile dans l'atlas par 3.
- **Peindre :** [`PaintTiles.paint_hit`](../paint/paint_tiles.gd#L39) déplace la tuile vers le bloc de la nouvelle couleur. Elle garde sa forme (position dans le bloc) et ses retournements. `PaintTiles.set_color` fait de même à partir d'une cellule : le Buvard s'en sert pour vider une tuile, et `PaintLayer.splash` pour en repeindre plusieurs.
- **Viser :** le laser avance par étapes ([`LaserWeapon._trace`](../player/laser_weapon.gd#L130)). À chaque miroir, vitre ou Facette, son [LaserRay](../player/laser_ray.gd) change de direction ou de couleur, pour quatre relais au plus : deux miroirs face à face ne bloquent donc pas le jeu. Chaque étape est dessinée par un [LaserLeg](../player/laser_leg.gd). La ligne de visée suit le même chemin, s'arrête là où le tir arrive et a la couleur du laser. Avant, elle était toujours rouge et traversait la roche.
- **Effets sur le joueur :** à chaque image de physique, `Player._get_surface` lit la tuile sous les pieds du joueur, ou au-dessus de sa tête pour le rouge, puis applique l'effet de la couleur. Depuis l'étape 5.4, [`Player._apply_paint`](../player/player.gd#L215) appelle l'effet (`PaintEffect`) de la peinture touchée.
- **Collisions :** le tileset a deux couches physiques. Les tuiles peignables sont sur les calques 1, 2 et 3 (masque 7). Le terrain est sur les calques 1 et 3 (masque 5). Ces calques n'ont pas de nom dans `project.godot`. Depuis l'étape 2.1, ils en ont un, et l'ajout de la Facette en crée un quatrième, `Solid` : les tuiles et les vitres, sans les personnages. Elle ne voit que celui-là, et traverse donc tout le monde.

### 3.5 Physique du joueur

- **Gravité :** elle est ajoutée à chaque image de physique, sans facteur `delta` : `velocity.y += gravity * 10` ([player.gd:91](../player/player.gd#L91)). À 60 images par seconde, cela fait 600 px/s². Depuis l'étape 7.3, `GamePhysics.GRAVITY` vaut 600 px/s² et il est multiplié par `delta`.
- **Freinage :** des `lerp` à facteur fixe (0,1, 0,3, 0,05) sont appliqués à chaque image.
- **Vitesse et saut :** ils varient entre des bornes en constantes (`MIN_SPEED`/`MAX_SPEED`, `MIN_JUMP_FORCE`/`MAX_JUMP_FORCE`).
- **Élan (ajouté après la phase 8) :** la course part à 40 % de sa vitesse et l'atteint en 0,3 s, puis recommence après un demi-tour. Avant, elle était immédiate. Les exports `run_start` et `run_up_time` le règlent. Un saut à l'arrêt doit encore franchir 5 tuiles (69 px), car les niveaux en ont besoin : il porte à 70 px, contre 85 px avec de l'élan.
- **Saut selon l'appui (ajouté après la phase 8) :** si la touche est relâchée pendant la montée, la gravité est multipliée par 3 (`SHORT_JUMP_GRAVITY`) jusqu'au sommet. Le saut va de 9 px environ pour l'appui le plus bref à 22,7 px, la hauteur fixe d'avant. Les rebonds sur le vert et les sauts depuis le violet n'en dépendent pas.
- **Rebond vert :** `_energy` s'accumule pendant la chute, et la force du rebond vaut `170 + énergie × 5`, plafonnée à 500.
- **Gravité inversée :** `gravity` change de signe, et `up_direction` est retourné pour que `is_on_floor()` reste juste.
- **Collé au plafond :** la gravité n'est plus appliquée tant que la tuile au-dessus de la tête est rouge.
- **Animations :** chaque animation existe en version « Left », dessinée à part pour que le bras qui tient le laser reste devant le corps.

L'étape 5.4 a sorti les effets des couleurs du joueur. Chacun est une ressource `PaintEffect` (`paint/effects/`), avec ses valeurs en exports : `max_speed` pour le bleu, `max_jump_strength` pour le vert… Les noms de variables ci-dessus sont ceux d'avant.

### 3.6 Organisation des fichiers

```text
fonts/  gradients/  materials/  music/  shaders/  sounds/  sprites/  themes/  tilesets/
scenes/          30 scènes à plat : joueur, ennemis, pièges, effets, sons, prototypes…
scenes/levels/   Level1 à Level6, LevelEnd
scenes/menu/     menus et HUD (GameUI.tscn)
scripts/         les 25 scripts, séparés de leurs scènes
paintrunner.exe  build Windows de 2021 (Godot 3.3), 42 Mo
```

L'étape 3.1 de la roadmap a réorganisé ces fichiers par fonctionnalité (voir le [README](../README.md#project-layout)). Les liens de ce document pointent vers les nouveaux emplacements.

### 3.7 Lumières et shaders

Ajoutés après la phase 8. Les grottes sont dans la pénombre, éclairées par la peinture, les lasers, les cristaux et une lueur autour du joueur. Les lumières ne changent rien aux règles du jeu : les slimes suivent les mêmes trajectoires qu'avant.

| Élément | Rôle | Fichier |
| --- | --- | --- |
| `Glow` | Lumière douce que les objets partagent : une `PointLight2D`, avec un halo dans l'air et une pulsation. `stretch` l'étire le long d'un segment, `fade_to` change sa force. | [glow.gd](../lighting/glow.gd) |
| `LevelLighting` | Ambiance d'un niveau, dans le nœud `Lighting` de la scène de base : assombrit la grotte (`ambient`), crée les ombres, éclaire les tuiles lumineuses et fait flotter la poussière. | [level_lighting.gd](../lighting/level_lighting.gd) |
| `PaintGlow` | Lumière de la peinture : une `Glow` par groupe de 4 colonnes, par rangée et par couleur. Elle suit la couche peignable quand le joueur la repeint. | [paint_glow.gd](../lighting/paint_glow.gd) |
| `TerrainShadows` | Ombres de la roche : un occulteur par côté, 9 px à l'intérieur, pour que le bord reste éclairé. Seule la lumière du joueur projette des ombres. | [terrain_shadows.gd](../lighting/terrain_shadows.gd) |
| `PostProcess` | Dernière retouche de l'image, sous le HUD : vignette, contraste, ombres violettes, léger décalage des couleurs sur les bords. Cachée dans l'éditeur, où elle couvrirait le niveau. | [post_process.gd](../lighting/post_process.gd) |

Les shaders sont dans `assets/shaders/` :

- [tiles.gdshader](../assets/shaders/tiles.gdshader) donne du relief à la roche et fait briller la peinture, les cristaux et les champignons malgré la pénombre ;
- [background.gdshader](../assets/shaders/background.gdshader), [mist.gdshader](../assets/shaders/mist.gdshader) et [light_shafts.gdshader](../assets/shaders/light_shafts.gdshader) habillent le fond : brume selon la profondeur, nappes qui dérivent, rayons de lumière ;
- [beam.gdshader](../assets/shaders/beam.gdshader) dessine le laser du joueur et les barrières : cœur blanc, bords colorés, pulsations ;
- [blotter.gdshader](../assets/shaders/blotter.gdshader) remplit le papier du Buvard, de bas en haut, avec la couleur qu'il a bue. Ses onze images servent ainsi aux quatre couleurs ;
- [post_process.gdshader](../assets/shaders/post_process.gdshader) applique la retouche finale.

Les lumières renseignent aussi le joueur :

- un slime calme luit en vert, un slime qui poursuit le joueur en rouge ;
- un Buvard luit de la couleur qu'il a bue, d'autant plus fort qu'il est plein, et la lumière de la peinture s'éteint sous lui ;
- une Facette luit en blanc, puis de la couleur du laser qui la traverse ;
- un bouton ou une fresque passe du turquoise au rouge quand il est actif ;
- un socle s'éteint quand son laser est ramassé ;
- une barrière coupée n'éclaire plus.

Pour régler ou étendre le système :

- **Lumière d'une peinture :** export `glow_color` de son `PaintType`.
- **Tuile lumineuse :** donnée personnalisée `glow` du tileset, dont l'alpha donne la force. Les autres tuiles gardent le noir par défaut.
- **Pénombre :** export `ambient` du nœud `Lighting`. Elle s'applique au lancement du jeu : dans l'éditeur, le niveau reste clair.
- **Limite du moteur :** un élément 2D reçoit 16 lumières au plus. Les tuiles sont donc dessinées par carrés de 8 (`rendering_quadrant_size`). Un niveau entièrement repeint d'une couleur ne dépasse pas 14 lumières par carré, ni une salle d'énigme avec le laser allumé, ce que le test de fumée vérifie. Un damier de quatre couleurs pourrait la dépasser : quelques lumières manqueraient alors sur la roche.

## 4. Diagnostic du code

### 4.1 Points forts

- La base de code est petite et lisible. Chaque script a un rôle clair, et le code est typé depuis le portage.
- Les objets de niveau sont des scènes instanciables qu'on peut placer et régler dans l'éditeur (`length`, `time`, `color`, `teleport_to`).
- Les boutons pilotent les barrières par signal : un niveau peut relier n'importe quel bouton à n'importe quelle barrière sans code.
- La logique de l'atlas de peinture est isolée dans [paint_tiles.gd](../paint/paint_tiles.gd).

### 4.2 Points faibles

Chaque point a un identifiant, repris dans la roadmap.

**F1. Tout dépend de `Global`, trouvé par chemin absolu.** Dix scripts font `get_node("/root/Global")`. Lancé seul (F6 dans l'éditeur), un niveau produit une erreur à chaque image (`Invalid access to property 'gravity_scale' on a null instance`) : le joueur ne tombe pas et le laser ne marche pas. `Global` mélange aussi beaucoup de rôles : volumes, plein écran, inventaire des lasers, pause, retour au titre, et références vers le HUD, le chargeur de niveaux et les menus. L'étape 4.1 de la roadmap a remplacé `Global` par trois autoloads.

**F2. La notion de couleur est éclatée et numérotée de trois façons.**
- `PaintTiles.PaintColor` : 0 = neutre, 1 à 4 = couleurs.
- Les index d'arme de `Laser`, `Global` et `UI` vont de 1 à 4.
- `Stand.StandColor` va de 0 à 3, d'où un `color + 1` dans [stand.gd](../level_objects/stand/stand.gd).

Ajouter une couleur demande de modifier une dizaine d'endroits :
- `paint_tiles.gd` et l'atlas ;
- les effets dans `player.gd` ;
- `laser.gd` (4 exports de matériau, 4 `Line2D`, 4 bras) et `LaserWeapon.tscn` ;
- les 4 scènes `*Laser.tscn` et les 4 matériaux de particules ;
- le `match` de [ui.gd](../ui/hud/ui.gd#L19-L28) et les 4 icônes exportées dans `Global.tscn` ;
- les messages, teintes et 8 textures de `stand.gd`.

L'étape 5.1 a gardé une seule numérotation : les lasers et les socles utilisent aussi `PaintTiles.PaintColor`. L'étape 5.2 a regroupé l'apparence de chaque couleur dans une ressource `PaintType`, que lisent le laser, le HUD et le socle.

**F3. `player.gd` fait tout.** En 240 lignes, il gère :
- les entrées clavier et souris ;
- la physique et les effets des quatre couleurs (le `match` de `_get_surface`) ;
- l'animation, la vie et la mort ;
- la création des effets visuels et sonores.

Les effets de couleur partagent cinq variables d'état (`_sticky`, `_on_gravity_cell`, `_energy`, `_actual_speed`, `_actual_jump_force`), ce qui rend leurs interactions difficiles à suivre. L'étape 5.4 a sorti ces effets du joueur : chaque `PaintType` porte un `PaintEffect`, et `player.gd` n'a plus de `match` sur les couleurs. L'étape 6.4 a sorti les PV et l'invincibilité dans un composant [Health](../components/health.gd). L'étape 7.2 a sorti la lecture des entrées dans [player_controls.gd](../player/player_controls.gd) et l'animation dans [player_animator.gd](../player/player_animator.gd) : `player.gd` garde le déplacement, l'application de la peinture et la mort (163 lignes, dont 95 de code).

**F4. Le laser connaît chaque type de cible.** Pour qu'un nouvel objet réagisse au laser, il faut modifier `_physics_process` dans [laser.gd](../player/laser_weapon.gd). L'étape 5.3 a remplacé ces tests de type par une méthode `on_laser_hit` que chaque cible implémente.

**F5. Du code est dupliqué.**
- `horizontal_laser.gd` et `vertical_laser.gd` ne diffèrent que par l'axe. L'étape 6.1 les a remplacés par [laser_barrier.gd](../level_objects/laser_barrier/laser_barrier.gd).
- `floor_button.gd` et `wall_button.gd` partagent la même logique d'état, de minuteur et de couleur. L'étape 6.2 l'a regroupée dans [switch.gd](../level_objects/switches/switch.gd).
- Le clignotement (`hit_strength`) est recodé dans `player.gd`, `laser.gd` et `slime.gd`. L'étape 6.3 l'a remplacé par un composant [HitFlash](../components/hit_flash.gd).
- Les dégâts infligés au contact du joueur sont recodés dans 5 scripts. L'étape 6.5 les a remplacés par une zone [ContactDamage](../components/contact_damage.gd).
- La création d'effets ponctuels est recodée dans `player.gd`, `laser.gd` et `bullet.gd`. L'étape 6.6 l'a regroupée dans [OneShotEffect](../components/one_shot_effect.gd).

**F6. Des chaînes et des conventions restent implicites.**
- Les chemins de niveaux et de menus sont construits par concaténation (`"Level%s"`, `"End"`). L'étape 4.3 les a remplacés par une séquence de niveaux et des scènes exportées.
- Les noms d'animation (`"Running"`, `"RunningLeft"`…) et les chemins de nœuds profonds (`$Control/HBoxContainer/Control/TextureProgress`) sont écrits en dur.
- Les calques de collision n'ont pas de nom (masques 7, 5, 4).
- Le groupe `traps` n'est utilisé par aucun script.
- `time = 0` signifie en fait « 1 seconde ».

La phase 2 de la roadmap traite ce point.

**F7. La physique dépend de la fréquence des images.** La gravité et les freinages sont appliqués par image, sans `delta`, dans [player.gd](../player/player.gd#L83-L97) et [walker.gd:61](../enemies/walker.gd#L61). Changer `physics_ticks_per_second` changerait donc le comportement du jeu. L'étape 7.3 les a exprimés par seconde : à 30 et 120 images par seconde, la course sur le bleu et le rebond sur le vert restent à moins de 8 % de leur valeur à 60, alors que le rebond variait avant du simple au double.

**F8. Chaque niveau recopie la même structure.** Chaque niveau redéclare son `Environment`, sa caméra, le `ParallaxBackground`, l'`OutOfZone` et le joueur. L'étape 7.1 a regroupé ces nœuds dans [level_base.tscn](../levels/level_base.tscn), dont les niveaux héritent. Le point de réapparition est saisi deux fois (`Player.respawn_point` et `OutOfZone.respawn_point`) ; depuis l'étape 6.5, la zone hors-jeu reprend celui du joueur, et depuis l'étape 7.1, un marqueur `Spawn` le donne au joueur. L'ordre des niveaux est réparti entre les téléporteurs (`teleport_to`) ; l'étape 4.3 l'a centralisé dans `levels/level_sequence.tres`. Les niveaux 1, 2 et 3 contiennent des couches `TileMapLayer` vides (`TileMap`, `Traps`, `Traps2`). Depuis l'étape 8.3, [level_builder.gd](../levels/level_builder.gd) peut remplir cette base à partir d'un fichier de niveau.

**F9. L'état de la partie est dispersé.**
- Les lasers ramassés sont dans `Global`.
- Le laser sélectionné est dans `Laser` et repart à zéro à chaque niveau.
- La vie est dans `Player`.
- Le HUD est mis à jour par appels directs.

Cette dispersion crée des désynchronisations (voir D1). L'étape 4.2 a regroupé le laser sélectionné et la vie dans `GameState`, que le HUD écoute. Depuis l'étape 6.4, la vie du joueur est dans son composant `Health`, qu'il relaie à `GameState`.

**F10. L'organisation des fichiers n'aide pas.**
- Les scripts sont loin de leurs scènes.
- `scenes/` mélange 30 fichiers de natures différentes.
- Le nommage est mixte : PascalCase pour les `.tscn`, snake_case pour les `.gd`.
- Le HUD est rangé dans `menu/`.
- Les scènes référencent leurs dépendances par chemin `res://`, sans `uid://` : déplacer un fichier hors de l'éditeur casse les scènes qui l'utilisent.

**F11. Du code et des assets ne servent plus.**
- Code et scènes : `weapon.gd`, `bullet.gd`, `Weapon.tscn` et les 4 `*Bullet.tscn` (l'ancien pistolet à billes de peinture), `TestScene.tscn`, `Level5.tscn`, `Level6.tscn`.
- Ressources : `CloudsTileSet.tres`, `GrassTileSet.tres`, `FlashSlime.tres`, `YellowRamp.tres`.
- 15 fichiers d'assets référencés nulle part (liste ci-dessous).
- `paintrunner.exe` (42 Mo) est versionné dans le dépôt.

Les étapes 1.1 et 1.2 de la roadmap ont retiré ces fichiers ; le tag git `archive-2021` permet de les retrouver.

<details>
<summary>Les 15 assets référencés nulle part</summary>

- `sounds/220174__gameaudio__spacey-loose.wav`
- `sounds/47127__gyzhor__lightsaber5.mp3`
- `sounds/530617__lukeo135__slime.ogg`
- `sprites/UI/EnergyIcon.png`
- `sprites/UI/EnergyTexture.png`
- `sprites/UI/UnderEnergyTexture.png`
- `sprites/UI/hologram_lines-b1399a8d-150x150.png`
- `sprites/env/ground.png`
- `sprites/env/jump.png`
- `sprites/env/neutral.png`
- `sprites/env/paint.png`
- `sprites/env/speed.png`
- `sprites/normal.png`
- `sprites/player/player.png`
- `sprites/player/weapon.png`

</details>

**F12. Il n'y a ni test ni outil de qualité dans le dépôt.** Le portage a été vérifié avec un test automatique qui charge chaque niveau, fait jouer le joueur et vérifie la peinture, les dégâts, la pause et les menus. Ce test n'était pas versionné ; les étapes 0.1 et 0.3 de la roadmap traitent ce point.

**F13. Les niveaux n'existent que sous forme de scènes Godot.** Chaque niveau est un `.tscn` de 125 à 184 Ko, qu'on ne peut créer ou modifier que dans l'éditeur Godot. Il n'y a pas de format de niveau indépendant du moteur, donc pas d'éditeur de niveaux possible sans passer par Godot. Le lien entre un bouton et ses barrières n'existe que comme connexion de signal posée à la main dans la scène. Depuis l'étape 6.2, ce lien est une propriété du bouton, `targets`. L'étape 8.1 définit un format de niveau indépendant du moteur, décrit dans [LEVEL_FORMAT.md](LEVEL_FORMAT.md). Depuis l'étape 8.4, chaque niveau n'existe plus que sous la forme de son fichier de données, `levels/data/level_N.json`, que le jeu lit pour construire le niveau. Depuis l'étape 8.5, le jeu valide un fichier avant de le construire, et des migrations feront passer les fichiers d'une version du format à la suivante.

## 5. Défauts de comportement relevés

Ces défauts existaient déjà dans la version de 2021, sauf mention contraire. Les corriger change le comportement du jeu, donc ils ne font pas partie des étapes de refactoring. Décision du 14 décembre 2026 : ils seront corrigés au fil de la roadmap, chacun dans un commit séparé, juste après l'étape qui rend la correction simple (voir [Corrections de défauts](ROADMAP_REFACTORING.md#corrections-de-défauts)).

| # | Défaut | Origine |
| --- | --- | --- |
| D1 | Après un changement de niveau, le HUD affiche le dernier laser choisi, mais le nouveau joueur repart avec le laser bleu. **Corrigé après l'étape 4.2 :** le laser choisi est gardé dans `GameState`, et le joueur du niveau suivant le reprend. La barre de vie suit aussi le nouveau joueur, et le HUD n'affiche plus de laser après un retour au titre. | [laser.gd](../player/laser_weapon.gd) : le HUD n'est mis à jour que dans `change_weapon` |
| D2 | Deux messages de tutoriel rapprochés : le minuteur du premier masque le second trop tôt. **Corrigé après l'étape 4.2 :** un nouveau message relance le minuteur de la boîte et se tape depuis le début. | [text_box.gd](../ui/hud/text_box.gd) |
| D3 | Le HUD n'est jamais masqué : il reste visible sur l'écran de fin. Sur l'écran titre, les réglages et les crédits, seul le fond opaque de ces menus le cache. **Corrigé après l'étape 4.1 :** le HUD ne s'affiche que pendant un niveau joué. | `UI` n'est masqué nulle part (`Global.tscn`, `Global.restart`) |
| D4 | La vitesse exportée du slime est ignorée : elle est écrasée par 40 ou 60 à chaque image. **Corrigé après l'étape 7.4 :** l'export `speed` est remplacé par `patrol_speed` (40) et `chase_speed` (60), que le slime utilise. Aucun niveau ne réglait la vitesse : les niveaux ne changent pas. | [slime.gd:68-72](../enemies/slime/slime.gd#L68-L72) |
| D5 | On peut mettre le jeu en pause sur l'écran de fin. **Corrigé après l'étape 4.1 :** la pause n'est possible que pendant un niveau joué. | `Global._process` ; depuis l'étape 4.1, [scene_router.gd](../autoload/scene_router.gd) |
| D6 | Les particules et les sons ponctuels ne sont jamais libérés. Ceux ajoutés à la racine de l'arbre (sons de rebond et d'éclaboussure, particules de peinture) s'accumulent pendant toute la session. **Sans objet, erreur d'analyse :** chaque scène d'effet se libérait au bout d'1 s, par une piste de son animation qui appelle `queue_free`, et ce dès le projet de 2021. L'étape 6.6 a remplacé ces animations par le composant `OneShotEffect`, et le test automatique vérifie que les effets sont libérés. | [one_shot_effect.gd](../components/one_shot_effect.gd) ; avant l'étape 6.6, l'`AnimationPlayer` de chaque scène de `effects/` |
| D7 | Le minuteur d'invincibilité n'est pas en `one_shot` : il se redéclenche toutes les secondes. C'est sans effet visible. **Corrigé après l'étape 6.4 :** le minuteur du composant `Health` s'arrête à la fin de l'invincibilité. | `Player.tscn` ; depuis l'étape 6.4, [health.gd](../components/health.gd) |
| D8 | Les réglages (volumes, plein écran) ne sont pas sauvegardés, et le jeu repasse en plein écran à chaque lancement. **Corrigé après l'étape 4.1 :** ils sont enregistrés dans `user://settings.cfg` à la fermeture du menu des réglages. | `Global._ready` ; depuis l'étape 4.1, [settings.gd](../autoload/settings.gd) |
| D9 | Si le niveau change pendant l'animation de mort, la suite des `await` de `Player.die()` reprend sur un nœud libéré. Ce cas n'a pas été observé. **Corrigé après l'étape 7.2 :** le joueur n'est pas encore libéré, mais retiré de l'arbre : `SceneRouter` retire l'ancien niveau tout de suite et ne le libère qu'en fin d'image. Si un minuteur du clignotement ou de la réapparition expire dans cette image, `get_tree()` est nul et le script s'arrête sur une erreur. Le clignotement et la mort s'arrêtent maintenant quand le joueur a quitté l'arbre. | [player.gd:193-211](../player/player.gd#L193-L211), [hit_flash.gd](../components/hit_flash.gd) |
| D10 | Si le joueur passe d'une case violette à une case verte, le rebond sur le vert inverse la gravité, comme un saut depuis le violet. Le joueur note la peinture de son sol à la fin de chaque image, après les effets. Quand l'effet vert le fait rebondir, `jump()` voit donc encore la peinture violette de l'image précédente, et c'est l'effet violet qui reçoit le saut. Le cas se produit aussi en tombant d'un bord violet sur du vert, sans sauter. **Corrigé après la phase 8, à la demande :** la peinture du sol est notée avant les effets, et le rebond part du vert. Une trace de 900 images où le joueur saute depuis le violet puis évolue en gravité inversée est identique avant et après la correction. | Le drapeau `_on_gravity_cell` du `player.gd` d'origine ; depuis l'étape 5.4, `_floor_paint` dans [player.gd:215-220](../player/player.gd#L215-L220) |
| D11 | Chaque slime part dans le sens opposé à son réglage `direction`. Sa zone de contact détecte son propre corps à la première image, et le slime fait demi-tour comme s'il croisait un autre slime. **Non corrigé :** la correction changerait les trajectoires de tous les slimes. Il faudrait inverser leur `direction` dans les fichiers de niveau en même temps. | `_on_death_area_body_entered` dans [slime.gd](../enemies/slime/slime.gd) |
| D12 | Le joueur, son bras et les slimes sont plus sombres que leurs dessins : le shader de clignotement multiplie la texture deux fois. Le défaut date du portage : dans Godot 4, `COLOR` contient déjà la texture au début de `fragment()`. **Corrigé avant l'ajout des lumières.** | [flash.gdshader](../assets/shaders/flash.gdshader) |
