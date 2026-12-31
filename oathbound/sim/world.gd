class_name World
extends RefCounted
## All game state. Player and AI change it only through apply().

var today: int = 0
var rng: Rng
var scheduler := Scheduler.new()
var characters: Dictionary = {}  # id -> Character
var living: Dictionary = {}  # id -> true, insertion order is ascending id
var titles: Dictionary = {}  # id -> Title
var dynasties: Dictionary = {}  # id -> name
var next_id: int = 1
var laws: Dictionary = {}
var traits: Dictionary = {}
var config: Dictionary = {}
var names: Dictionary = {}
var entries: Array[String] = []

func _init(seed: int = 0) -> void:
	rng = Rng.new(seed)

func load_content() -> void:
	laws = Content.load_json("res://content/laws.json")
	traits = Content.load_json("res://content/traits.json")
	config = Content.load_json("res://content/life.json")
	names = Content.load_json("res://content/names.json")

func _take_id() -> int:
	next_id += 1
	return next_id - 1

func add_character(c: Character) -> Character:
	c.id = _take_id()
	characters[c.id] = c
	if c.is_alive():
		living[c.id] = true
		scheduler.push(today + 1 + c.id % 28, "monthly", {"id": c.id})
	set_parents(c.id, c.father, c.mother)
	return c

func set_parents(child: int, father: int, mother: int) -> void:
	var c: Character = characters[child]
	c.father = father
	c.mother = mother
	for parent in [father, mother]:
		if parent != 0 and not characters[parent].children.has(child):
			characters[parent].children.append(child)

func add_title(t: Title) -> Title:
	t.id = _take_id()
	titles[t.id] = t
	if t.holder != 0:
		set_holder(t, t.holder)
	return t

func add_dynasty(dynasty_name: String) -> int:
	var id := _take_id()
	dynasties[id] = dynasty_name
	return id

func set_holder(t: Title, holder: int) -> void:
	t.holder = holder
	t.regent = 0
	t.nomination = 0
	t.history.append([today, holder])
	var c: Character = characters[holder]
	c.landed = true
	c.claims.erase(t.id)

func titles_of(holder: int) -> Array[Title]:
	var out: Array[Title] = []
	for t: Title in titles.values():
		if t.holder == holder:
			out.append(t)
	return out

func age(c: Character) -> int:
	return Calendar.age(c.birth, today if c.is_alive() else c.death)

func full_name(id: int) -> String:
	var c: Character = characters[id]
	if c.dynasty == 0:
		return c.name
	return "%s of %s" % [c.name, dynasties[c.dynasty]]

func note(text: String) -> void:
	entries.append("%s: %s" % [Calendar.text(today), text])

func kill(id: int, cause: String) -> void:
	var c: Character = characters[id]
	if not c.is_alive():
		return
	c.death = today
	c.pregnant = false
	living.erase(id)
	if c.spouse != 0:
		var other: Character = characters[c.spouse]
		other.spouse = 0
		other.former_spouses.append(id)
		c.former_spouses.append(c.spouse)
		c.spouse = 0
	note("%s dies of %s, aged %d." % [full_name(id), cause, age(c)])
	Succession.resolve(self, id)
	Succession.replace_regent(self, id)

func apply(command: Command) -> String:
	var reason := command.validate(self)
	if reason == "":
		command.execute(self)
	return reason

func to_dict() -> Dictionary:
	var people: Array = []
	for c: Character in characters.values():
		people.append(c.to_dict())
	var lands: Array = []
	for t: Title in titles.values():
		lands.append(t.to_dict())
	return {"today": today, "seed": rng.seed_value, "rng": rng.states,
		"schedule": scheduler.heap, "sequence": scheduler.sequence, "next_id": next_id,
		"characters": people, "titles": lands, "dynasties": dynasties}

func state_hash() -> String:
	return JSON.stringify(to_dict(), "", true).sha256_text()
