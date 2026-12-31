class_name Layers
## Physics layers. Never write raw layer numbers anywhere else.
const WORLD := 1 << 0      ## opaque static architecture and furniture
const GLASS := 1 << 1      ## blocks movement, never sight; breakable panes
const PROP := 1 << 2       ## rigid, movable
const PLAYER := 1 << 3
const ENEMY := 1 << 4      ## enemy movement capsules
const HITBOX := 1 << 5     ## damageable body zones (player and enemies)
const INTERACT := 1 << 6   ## focusable by the interaction ray
const TRIGGER := 1 << 7    ## room volumes, extraction
const DOOR := 1 << 8       ## moving opaque leaves
const SOFT := 1 << 9       ## curtains, foliage: block sight, not movement or bullets
## Bits 10 to 31 are reserved by AudioDirector: they select the reverb zone of a sound (area_mask). Do not use them.
const SOLID := WORLD | GLASS | PROP | DOOR
const SIGHT := WORLD | DOOR | SOFT
const BULLET := WORLD | GLASS | PROP | HITBOX | DOOR | SOFT
