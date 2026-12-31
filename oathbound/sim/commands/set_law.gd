class_name SetLawCommand
extends Command

var actor: int
var title: int
var law: String

func _init(by: int, title_id: int, law_id: String) -> void:
	actor = by
	title = title_id
	law = law_id

func validate(world: World) -> String:
	if not world.titles.has(title):
		return "no such title"
	if world.titles[title].holder != actor:
		return "only the holder can change the law"
	if not world.laws.has(law):
		return "no such succession law"
	return ""

func execute(world: World) -> void:
	world.titles[title].law = law
	world.titles[title].nomination = 0
