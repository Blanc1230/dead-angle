class_name PlayerCommand
extends RefCounted
## One frame of player intent. The human input reader and the QA bot both produce this,
## so automated tests exercise exactly the same gameplay code as a person.
var move := Vector2.ZERO        ## x = right, y = forward, length <= 1
var look := Vector2.ZERO        ## radians this frame: x = yaw right, y = pitch up
var sprint := false
var crouch := false
var lean := 0.0                 ## -1 left .. 1 right
var aim := false
var fire_held := false
var fire_pressed := false
var reload := false
var vault := false
var interact_pressed := false
var interact_held := false
var utility := false
var fire_mode := false
var flashlight := false
var slot := 0                   ## 1 primary, 2 secondary, 0 no change
