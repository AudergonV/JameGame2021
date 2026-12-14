# Paint Runner (JameGam#11)

A 2D platformer made in 2021 for Jame Gam #11 (theme: *4 Colors*, special feature: *A Gun*).
Shoot paint at the platforms to change how you move on them:

- **Blue:** speed
- **Green:** jump
- **Purple:** reversed gravity
- **Red:** sticky

## Running the game

The game was first made with Godot 3.3 Mono (C#). It now runs on **Godot 4.8 (standard build, no .NET)** with GDScript only.

1. Install Godot 4.8 (the standard version, not the .NET one).
2. Open `project.godot` in the editor, or run `godot --path .` from this folder.
3. Press F5 to play.

`paintrunner.exe` is the original 2021 Windows build (Godot 3.3).

## Controls

Keys are read by physical position, so they also work on AZERTY keyboards (Q/Z/S/D there).

| Action | Key |
| --- | --- |
| Move | A / D |
| Jump | Space or W |
| Drop / jump when gravity is reversed | S |
| Shoot paint | Left mouse button |
| Change paint colour | Right mouse button |
| Pause | Esc |

## Project layout

- `scenes/`: Godot scenes (levels in `scenes/levels/`, menus in `scenes/menu/`)
- `scripts/`: GDScript files
- `sprites/`, `tilesets/`, `materials/`, `shaders/`, `themes/`, `fonts/`: assets
- `music/`, `sounds/`: audio
