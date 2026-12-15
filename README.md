# Paint Runner (JameGam#11)

A 2D platformer made in 2021 for Jame Gam #11 (theme: *4 Colors*, special feature: *A Gun*).
Shoot paint at the platforms to change how you move on them:

- **Blue:** speed
- **Green:** jump
- **Purple:** reversed gravity
- **Red:** sticky

The paint also works on the slimes that walk on it. Blue sends them off the edge, green makes them
bounce on the spot, red sticks them to the floor and purple sends them to the ceiling. Spikes and
laser barriers kill them, and a slime stuck on a floor button keeps it pressed.

The **Blotter** drinks the paint of its platform, tile by tile, on a floor or under a ceiling. The
laser of the last colour it drank slides off it, so switch to another one. Burst it before it
digests and it gives the paint back.

Seven **puzzle rooms** use the laser to think: mirrors send it back, tinted glass changes its colour
and a mural opens the way once the platform below shows its colours. They are not part of the levels
yet, see [Development](#development) to play them.

Three of them are home to the **Facet**, a small crystal hedgehog, neither friend nor foe. It has one
quill for each colour, and your laser always leaves through the quill of its colour, wherever it
comes from. A shot dazzles it and stops it, and the paint moves it like a slime.

## Running the game

The game was first made with Godot 3.3 Mono (C#). It now runs on **Godot 4.8 (standard build, no .NET)** with GDScript only.

1. Install Godot 4.8 (the standard version, not the .NET one).
2. Open `project.godot` in the editor, or run `godot --path .` from this folder.
3. Press F5 to play.

The original 2021 Windows build (`paintrunner.exe`, Godot 3.3) and the code and assets the game no
longer uses are kept under the git tag `archive-2021`.

## Controls

Keys are read by physical position, so they also work on AZERTY keyboards (Q/Z/S/D there).

| Action | Key |
| --- | --- |
| Move | A / D |
| Jump, higher when held longer | Space or W |
| Drop / jump when gravity is reversed | S |
| Shoot paint | Left mouse button |
| Change paint colour | Right mouse button |
| Restart the level, with the lasers kept | R |
| Pause | Esc |

## Project layout

Each scene sits next to its script, grouped by feature. File names are in snake_case.

- `main/`: main scene (`main.tscn`): music, current level, HUD and menus
- `autoload/`: `GameState` (lasers, selected laser, player's life), `Settings` (volumes, full
  screen) and `SceneRouter` (levels, menus, pause)
- `common/`: names shared by the whole project (input actions, physics layers)
- `components/`: nodes that scenes share, such as `HitFlash`, `Health`, `ContactDamage` and `OneShotEffect`
- `player/`: the player (movement, controls, animation) and its paint laser
- `paint/`: the paint tiles, the paintable layer of the levels, the paint types (one resource per
  colour in `paint/types/`) and their effects on those who walk on them (`paint/effects/`)
- `enemies/`: the slime, the Blotter and the Facet
- `level_objects/`: stands, teleporters, spikes, switches (buttons and murals), laser barriers,
  mirrors, tinted glass, out-of-bounds zone
- `lighting/`: the lights of the caves: the soft light that objects share (`glow.tscn`), the
  light of the paint, the shadows of the rock, the ambience of a level and the post-process
- `effects/`: particles and one-shot sounds
- `levels/`: the level files (`data/`, format in `docs/LEVEL_FORMAT.md`), the base scene that
  the builder (`level_builder.gd`) fills with them (`level_base.tscn`), the catalog of what a
  level file can hold (`entity_catalog.tres`), the order of the levels (`level_sequence.tres`),
  the puzzle rooms (`room_sequence.tres`), the end screen and the shared background
- `ui/`: HUD, menus and themes
- `assets/`: sprites, sounds, music, fonts, tile set and shaders, sorted by type
- `tests/`: automated tests
- `tools/`: development tools
- `docs/`: analysis of the game, refactoring roadmap and level file format (in French)

## Development

Run the smoke test, which loads every scene and plays through the levels and menus. It exits
with code 1 if a check fails. With `--fixed-fps 60`, it takes a few seconds instead of minutes:

```sh
godot --headless --fixed-fps 60 --path . --script tests/smoke_test.gd
```

Check the GDScript style with [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit) 4.x
(`pip install "gdtoolkit==4.*"`). Run `gdformat` without `--check` to fix the formatting:

```sh
gdlint $(git ls-files '*.gd')
gdformat --check $(git ls-files '*.gd')
```

GitHub Actions runs these two commands and the smoke test on every push and pull request (see
`.github/workflows/ci.yml`).

Regenerate the screenshots of `docs/images/`. This one needs a window, so no `--headless`:

```sh
godot --path . --script tools/capture_docs.gd
```

The levels are JSON files in `levels/data/`. To change one in the Godot editor, make a scene
from it, edit the scene (F6 plays it), then write the level file again. `levels/editing/` is
ignored by git:

```sh
godot --headless --path . --script tools/import_level.gd -- \
    levels/data/level_1.json levels/editing/level_1.tscn
godot --headless --path . --script tools/export_level.gd -- \
    levels/editing/level_1.tscn levels/data/level_1.json
```

The puzzle rooms are level files too, `room_1.json` to `room_7.json`. No level leads to them. To
play them one after the other, run `tools/play_rooms.tscn` with F6 in the editor, or:

```sh
godot --path . tools/play_rooms.tscn            # from the first room
godot --path . tools/play_rooms.tscn -- room_3  # from another one
```

To put one in the game, add it to `levels/level_sequence.tres`. The `lasers` of its entry are the
ones the player has from its start.

Scenes and resources refer to their dependencies by uid. The editor adds these uids itself. For
files created or edited outside the editor, add the missing ones with:

```sh
godot --headless --path . --script tools/add_uids.gd
godot --headless --path . --import
```
