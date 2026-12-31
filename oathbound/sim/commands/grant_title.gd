class_name GrantTitleCommand
extends Command

var giver: int
var title: int
var receiver: int

func _init(from: int, title_id: int, to: int) -> void:
	giver = from
	title = title_id
	receiver = to

func validate(world: World) -> String:
	if not world.titles.has(title) or not world.characters.has(receiver):
		return "no such title or person"
	if world.titles[title].holder != giver:
		return "only the holder can grant this title"
	if giver == receiver:
		return "they already hold it"
	if not world.characters[receiver].is_alive():
		return "the receiver is dead"
	return ""

func execute(world: World) -> void:
	var t: Title = world.titles[title]
	world.set_holder(t, receiver)
	if world.age(world.characters[receiver]) < world.config.adult_age:
		Succession.appoint_regent(world, t)
	world.note("%s is granted %s." % [world.full_name(receiver), t.name])
