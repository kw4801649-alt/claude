class_name NominateCommand
extends Command

var actor: int
var title: int
var candidate: int

func _init(by: int, title_id: int, heir: int) -> void:
	actor = by
	title = title_id
	candidate = heir

func validate(world: World) -> String:
	if not world.titles.has(title) or not world.characters.has(candidate):
		return "no such title or person"
	var t: Title = world.titles[title]
	if t.holder != actor:
		return "only the holder can nominate"
	if world.laws[t.law].type != "elective":
		return "this title is not elective"
	if not world.characters[candidate].is_alive():
		return "the candidate is dead"
	return ""

func execute(world: World) -> void:
	world.titles[title].nomination = candidate
