class_name Kinship
extends RefCounted

## Ancestor and descendant within three generations, or a shared parent.
static func close(world: World, a: int, b: int) -> bool:
	if _ancestors(world, a, 3).has(b) or _ancestors(world, b, 3).has(a):
		return true
	var first := _ancestors(world, a, 1)
	for parent: int in _ancestors(world, b, 1):
		if first.has(parent):
			return true
	return false

static func _ancestors(world: World, id: int, depth: int) -> Dictionary:
	var found: Dictionary = {}
	var front: Array = [id]
	for level in depth:
		var next: Array = []
		for person: int in front:
			var c: Character = world.characters[person]
			for parent in [c.father, c.mother]:
				if parent != 0:
					found[parent] = true
					next.append(parent)
		front = next
	return found
