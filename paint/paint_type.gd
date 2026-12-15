class_name PaintType
extends Resource
## One paint color: its effect on the player, and how it looks in the HUD, on the player's laser
## and on its stand.
##
## There is one of them per color but [constant PaintTiles.PaintColor.NEUTRAL], in
## [code]paint/types/[/code]. [PaintPalette] lists them.

## Color of the paint tiles, in the atlas.
@export var color := PaintTiles.PaintColor.BLUE
## How the paint changes the way the player moves.
@export var effect: PaintEffect

## Color of the light that the paint gives to the cave.
@export var glow_color := Color.WHITE

@export_group("HUD")
## Name of the laser in the HUD, after its effect.
@export var display_name := ""
## Icon of the laser in the HUD.
@export var icon: Texture2D
## Tutorial message shown when the player picks up the laser.
@export_multiline var pickup_message := ""

@export_group("Laser")
## Color of the beam. Channels above 1 make it glow.
@export var beam_color := Color.WHITE
## Arm of the player holding the laser.
@export var arm_texture: Texture2D
## Particles thrown where the laser paints.
@export var particles_material: Material

@export_group("Stand")
@export var stand_texture: Texture2D
@export var ball_texture: Texture2D
## Tint of the stand and its ball while the laser is on it. Channels above 1 make it glow.
@export var stand_tint := Color.WHITE
## Tint of the stand once the player took the laser.
@export var stand_tint_taken := Color.WHITE
