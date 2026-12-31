extends Node
## Scene root: World holds the mission or the menu stage, UI holds every screen.
func _ready() -> void:
	Game.world = $World
	if QA.is_active(): QA.start()
	else: Game.to_menu()
