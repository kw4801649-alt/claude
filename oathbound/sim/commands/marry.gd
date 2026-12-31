class_name MarryCommand
extends Command

var a: int
var b: int

func _init(first: int, second: int) -> void:
	a = first
	b = second

func validate(world: World) -> String:
	if a == b:
		return "a person cannot marry themselves"
	if not world.characters.has(a) or not world.characters.has(b):
		return "no such person"
	var x: Character = world.characters[a]
	var y: Character = world.characters[b]
	for c: Character in [x, y]:
		if not c.is_alive():
			return "%s is dead" % c.name
		if world.age(c) < world.config.adult_age:
			return "%s is not yet an adult" % c.name
		if c.spouse != 0:
			return "%s is already married" % c.name
	if x.sex == y.sex:
		return "marriage is between a man and a woman in this era"
	if Kinship.close(world, a, b):
		return "they are too closely related"
	return ""

func execute(world: World) -> void:
	world.characters[a].spouse = b
	world.characters[b].spouse = a
	world.note("%s marries %s." % [world.full_name(a), world.full_name(b)])
