class_name CollisionLayers
## The 2D physics layers, as bit values for [member CollisionObject2D.collision_layer] and
## [member CollisionObject2D.collision_mask]. Their names are in the project settings
## ([code]layer_names/2d_physics[/code]).
##
## The values themselves are set in the scenes and in the cave tile set:
## [br]- the bodies, areas and rays are on [constant WORLD] and only see that layer, with the
## exceptions below;
## [br]- the paint tiles are on the four layers, the terrain tiles on [constant WORLD],
## [constant LASER_TARGET] and [constant SOLID];
## [br]- the wall switches ([WallSwitch]), the mirrors ([Mirror]), the blotters ([Blotter]) and the
## facets ([Facet]) are only on [constant LASER_TARGET]: the player walks through them, but the
## player's laser, whose mask is [constant LASER_MASK], hits them;
## [br]- the panes of glass ([TintedGlass]) are on [constant WORLD], [constant LASER_TARGET] and
## [constant SOLID];
## [br]- the facets only see [constant SOLID], to walk through everyone;
## [br]- the areas of the traps also see [constant LASER_TARGET], to kill the blotters and to turn
## the facets back.

## Solid for the player and the slimes.
const WORLD := 1 << 0
## Paint tiles. No mask reads this layer alone.
const PAINTABLE := 1 << 1
## What the player's laser hits besides the world: the wall switches, the mirrors, the blotters and
## the facets.
const LASER_TARGET := 1 << 2
## What stays in place and stops everyone: the tiles and the panes of glass, but nobody.
const SOLID := 1 << 3
## Mask of the player's laser.
const LASER_MASK := WORLD | PAINTABLE | LASER_TARGET
