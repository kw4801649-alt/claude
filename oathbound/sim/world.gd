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
var player: int = 0
var game_over: bool = false
var scenario_path: String = ""
var provinces: Array = []  # static map facts, not saved
var held: Dictionary = {}  # holder id -> title ids
## Wars, armies, schemes and other plain records, all saved as they are.
var store: Dictionary = {"wars": {}, "armies": {}, "truces": {}, "allies": {}, "modifiers": [], "council": {},
	"factions": {}, "schemes": {}, "secrets": {}, "hooks": {}, "artifacts": {}, "occupied": {}, "building": [],
	"cooldowns": {}, "pending": [], "ai_notes": {}, "houses": {}, "faiths": {}, "cultures": {}, "court": {},
	"positions": {}, "obligations": {}, "hostages": {}, "county_faith": {}, "county_culture": {}, "arms": {},
	"tax": {}, "risings": {}, "loans": {}, "legitimacy": {},
	"battles": {}, "companies": {}, "captives": {},
	"wants": {}, "bonds": {}, "guardians": {}, "disinherited": {}, "estates": {}, "privileges": {},
	"excommunicated": {}, "pacts": {}, "tributes": {}, "blessed": {}, "followups": [],
	"prices": {}, "weather": {}, "embargoes": {}, "repute": {}, "affinity": {}, "favours": {}, "sway": {}, "muster": {},
	"conquered": {}, "settling": {}, "fairs": {}, "record": []}
var cache: Dictionary = {}  # derived from titles, not saved
var entries: Array[String] = []

func _init(seed: int = 0) -> void:
	rng = Rng.new(seed)

func load_content() -> void:
	laws = Content.load_json("res://content/laws.json")
	traits = Content.load_json("res://content/traits.json")
	config = Content.load_json("res://content/life.json")
	names = Content.load_json("res://content/names.json")
	config.economy = Content.load_json("res://content/economy.json")
	for part: String in ["court", "intrigue", "beliefs", "legacy"]:
		config[part] = Content.load_json("res://content/%s.json" % part)
	config.events = Content.load_json("res://content/events.json").events
	config.history = Content.load_json("res://content/history.json").entries
	config.decisions = Content.load_json("res://content/decisions.json").entries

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
	if held.has(t.holder):
		held[t.holder].erase(t.id)
	if not held.has(holder):
		held[holder] = []
	if not held[holder].has(t.id):
		held[holder].append(t.id)
		held[holder].sort()
	t.holder = holder
	touch()
	t.regent = 0
	t.nomination = 0
	t.history.append([today, holder])
	var c: Character = characters[holder]
	c.landed = true
	c.claims.erase(t.id)

func touch() -> void:
	cache = {}

func titles_of(holder: int) -> Array[Title]:
	var out: Array[Title] = []
	for id: int in held.get(holder, []):
		out.append(titles[id])
	return out

func age(c: Character) -> int:
	return Calendar.age(c.birth, today if c.is_alive() else c.death)

func full_name(id: int) -> String:
	var c: Character = characters[id]
	var house: String = dynasties.get(c.dynasty, "")
	if house == "" or house.begins_with("Kin of ") or c.name.contains(" "):
		return c.name
	if house.begins_with("House of "):
		return "%s of %s" % [c.name, house.trim_prefix("House of ")]
	if house.ends_with(" dynasty") or house.ends_with("ids"):
		return "%s, %s" % [c.name, house]
	return "%s of %s" % [c.name, house]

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
	var top := Realm.primary(self, id)
	Succession.resolve(self, id)
	var heir: int = top.holder if top != null else 0
	if heir != 0:
		for claim: int in c.claims:
			if titles[claim].holder != heir and not characters[heir].claims.has(claim):
				characters[heir].claims.append(claim)
	War.inherit(self, id, heir)
	Mind.inherit(self, id, heir)
	Legacy.inherit(self, id, heir if heir != 0 else c.spouse)
	store.schemes.erase(id)
	store.pending = store.pending.filter(func(p: Dictionary) -> bool: return p.ruler != id)
	for near: int in [c.father, c.mother] + c.children + c.former_spouses:
		if near != 0 and characters[near].is_alive():
			Legacy.add_stress(self, near, 40)
	Succession.replace_regent(self, id)
	if id == player:
		_pass_play(c)

## Play moves to the heir of the highest title kept in the dynasty.
func _pass_play(dead: Character) -> void:
	var best: Title = null
	for t: Title in titles.values():
		var holder: Character = characters[t.holder]
		if dead.dynasty != 0 and holder.dynasty == dead.dynasty and (best == null or t.tier > best.tier
				or (t.tier == best.tier and dead.children.has(holder.id) and not dead.children.has(best.holder))):
			best = t
	if best == null:
		player = 0
		game_over = true
		note("The line of %s ends." % dead.name)
	else:
		player = best.holder
		note("You now play %s." % full_name(player))

func apply(command: Command) -> String:
	var reason := command.validate(self)
	if reason == "":
		command.execute(self)
		Repute.record(self, command)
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
		"characters": people, "titles": lands, "player": player, "game_over": game_over, "store": store, "dynasties": dynasties}

func state_hash() -> String:
	return JSON.stringify(to_dict(), "", true).sha256_text()

func new_id() -> int:
	return _take_id()

## Rebuilds a world from to_dict(). The scenario supplies the fixed map facts.
## `like` lends its content, so a copy need not read the files again.
static func from_dict(d: Dictionary, path: String, like: World = null) -> World:
	var w := World.new(d.seed)
	if like != null:
		for part: String in ["laws", "traits", "config", "names", "provinces"]:
			w.set(part, like.get(part))
	else:
		w.load_content()
	w.scenario_path = path
	if path != "" and like == null:
		var data := Content.load_json(path)
		w.provinces = data.get("provinces", [])
		w.config.merge(data.get("config", {}), true)
	w.today = d.today
	w.rng.states = d.rng.duplicate(true)
	w.scheduler.heap = d.schedule.duplicate(true)
	w.scheduler.sequence = d.sequence
	w.next_id = d.next_id
	w.player = d.player
	w.game_over = d.game_over
	w.dynasties = d.dynasties.duplicate(true)
	w.store.merge(d.store.duplicate(true), true)
	for entry: Dictionary in d.characters:
		var c := Character.new()
		for field: String in entry:
			c.set(field, entry[field].duplicate(true) if entry[field] is Array or entry[field] is Dictionary else entry[field])
		w.characters[c.id] = c
		if c.is_alive():
			w.living[c.id] = true
	for entry: Dictionary in d.titles:
		var t := Title.new()
		for field: String in entry:
			t.set(field, entry[field].duplicate(true) if entry[field] is Array else entry[field])
		w.titles[t.id] = t
		if not w.held.has(t.holder):
			w.held[t.holder] = []
		w.held[t.holder].append(t.id)
	return w
