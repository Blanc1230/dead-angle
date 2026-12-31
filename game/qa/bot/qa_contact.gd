extends RefCounted
## What the human profile remembers about one opponent.
var pos := Vector3.ZERO
var error := 0.0
var time := -99.0            ## last seen or heard
var seen := -99.0            ## last seen
var since := -99.0           ## when the present view of him began
var ready := 0.0             ## when the hands may act on it
var notice := 0.0
var visible := false
var alive := true
var part := {}               ## visible part of the body: point, radius, part
