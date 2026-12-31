class_name Command
extends RefCounted
## The only way the player or AI changes the world.

## Returns "" when allowed, otherwise the reason to show.
func validate(_world: World) -> String:
	return "not implemented"

func execute(_world: World) -> void:
	pass
