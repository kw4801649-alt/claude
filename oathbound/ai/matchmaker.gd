class_name Matchmaker
extends RefCounted
## Arranges marriages for people close to a title. Stand-in until the M5 AI.

func act(world: World) -> void:
	var month: int = Calendar.ymd(world.today)[1]
	for id: int in world.living.keys():
		if (id + month) % 12 != 0 or id == world.player:
			continue
		var c: Character = world.characters[id]
		var years := world.age(c)
		if c.spouse != 0 or years < world.config.adult_age or years > (40 if c.sex == "f" else 55) \
				or not _noble(world, c, 2) or not world.rng.chance("match", 2, 3):
			continue
		var partner := _find(world, c)
		if partner == 0:
			var sex := "f" if c.sex == "m" else "m"
			partner = Life.newcomer(world, sex, 17 + world.rng.below("match", 10), 0, c.culture, c.faith).id
		world.apply(MarryCommand.new(id, partner))

func _noble(world: World, c: Character, depth: int) -> bool:
	if c.landed:
		return true
	if depth == 0:
		return false
	for parent in [c.father, c.mother]:
		if parent != 0 and _noble(world, world.characters[parent], depth - 1):
			return true
	return false

func _find(world: World, c: Character) -> int:
	var options: Array[int] = []
	for id: int in world.living:
		var other: Character = world.characters[id]
		if id == world.player or other.sex == c.sex or other.spouse != 0 or (c.dynasty != 0 and other.dynasty == c.dynasty):
			continue
		var years := world.age(other)
		if years >= world.config.adult_age and years <= 40 and _noble(world, other, 2) \
				and not Kinship.close(world, c.id, id):
			options.append(id)
	if options.is_empty():
		return 0
	return options[world.rng.below("match", options.size())]
