class_name Ties
extends RefCounted
## Time spent between two people: what builds friendship, love and learning, or breaks them.
## Affinity runs from -100 to 100 and is shared by the pair. Favours are owed one way.

const KINDS := {
	"feast": {"name": "Share a feast", "gold": 150, "gain": 14, "does": "Costs 15 gold. Warms almost anyone."},
	"flatter": {"name": "Praise them", "gold": 0, "gain": 8, "does": "Costs nothing. The proud see through it."},
	"counsel": {"name": "Ask their counsel", "gold": 0, "gain": 11, "does": "Flatters the wise; eases your mind."},
	"confide": {"name": "Confide in them", "gold": 0, "gain": 18, "does": "Builds trust fast, but they may talk."},
	"court": {"name": "Court them", "gold": 50, "gain": 17, "does": "May make you lovers. Scandal if either is wed."},
	"mentor": {"name": "Learn from them", "gold": 100, "gain": 10, "does": "Needs someone far better at something."},
	"insult": {"name": "Insult them", "gold": 0, "gain": -35, "does": "Makes enemies, and relieves your temper."},
}
const WAIT := 150

static func affinity(w: World, a: int, b: int) -> int:
	return w.store.affinity.get(War.key(a, b), 0)

static func shift(w: World, a: int, b: int, by: int) -> void:
	w.store.affinity[War.key(a, b)] = clampi(affinity(w, a, b) + by, -100, 100)

static func owed(w: World, debtor: int, creditor: int) -> int:
	return w.store.favours.get("%d:%d" % [debtor, creditor], 0)

static func owe(w: World, debtor: int, creditor: int, by: int = 1) -> void:
	var key := "%d:%d" % [debtor, creditor]
	var n: int = clampi(w.store.favours.get(key, 0) + by, 0, 3)
	if n == 0:
		w.store.favours.erase(key)
	else:
		w.store.favours[key] = n

## The chance in a hundred that the other takes it well, with the reasons.
static func lines(w: World, actor: int, other: int, kind: String) -> Array:
	var a: Character = w.characters[actor]
	var b: Character = w.characters[other]
	var out: Array = [["Goodwill", 55]]
	var add := func(name: String, value: int) -> void:
		if value != 0:
			out.append([name, value])
	add.call("Your diplomacy", (a.skills.diplomacy - 8) * 3)
	add.call("What they think of you", Opinion.total(w, other, actor) / 3)
	var shared := a.traits.filter(func(t: String) -> bool: return b.traits.has(t) and w.traits[t].get("kind", "") == "personality")
	add.call("Like minds", shared.size() * 10)
	match kind:
		"flatter": add.call("Too proud to be fooled", -20 if b.traits.has("proud") or b.traits.has("honest") else 0)
		"court":
			add.call("Looks and manner", (a.skills.diplomacy + a.skills.intrigue - 16))
			add.call("Already wed", -20 if b.spouse != 0 else 0)
		"feast": add.call("Loves a table", 15 if b.traits.has("gregarious") else -15 if b.traits.has("shy") else 0)
		"confide": add.call("A deceitful ear", -15 if b.traits.has("deceitful") else 0)
	return out

static func chance(w: World, actor: int, other: int, kind: String) -> int:
	var total := 0
	for line: Array in lines(w, actor, other, kind):
		total += line[1]
	return clampi(total, 5, 95)

## The skill in which a teacher most outstrips a pupil, or "" if none by enough.
static func lesson(w: World, pupil: int, teacher: int) -> String:
	var best := ""
	var most := 3
	for skill: String in Character.SKILLS:
		var gap: int = w.characters[teacher].skills[skill] - w.characters[pupil].skills[skill]
		if gap > most:
			most = gap
			best = skill
	return best

static func spend(w: World, actor: int, other: int, kind: String) -> bool:
	var spec: Dictionary = KINDS[kind]
	var a: Character = w.characters[actor]
	a.gold -= spec.gold * 1
	if kind == "insult":
		shift(w, actor, other, spec.gain)
		Mind.remember(w, other, actor, "Insulted me", -28, 12)
		a.stress = maxi(0, a.stress - 12)
		if affinity(w, actor, other) <= -30:
			_bind(w, actor, other, "rival")
		return true
	var well: bool = w.rng.chance("ties", chance(w, actor, other, kind), 100)
	if not well:
		shift(w, actor, other, -6)
		Mind.remember(w, other, actor, "An awkward occasion", -6, 3)
		return false
	shift(w, actor, other, spec.gain)
	Mind.remember(w, other, actor, "Time well spent", spec.gain * 2 / 3, 6)
	match kind:
		"counsel":
			a.stress = maxi(0, a.stress - 10)
		"feast":
			a.stress = maxi(0, a.stress - 8)
		"confide":
			a.stress = maxi(0, a.stress - 25)
			Mind.remember(w, actor, other, "Heard me out", 10, 6)
		"mentor":
			var skill := lesson(w, actor, other)
			if skill != "" and w.rng.chance("ties", 2, 5):
				a.skills[skill] += 1
				w.note("%s learns from %s and grows in %s." % [w.full_name(actor), w.full_name(other), skill])
				_bind(w, actor, other, "mentor")
	if kind == "court" and affinity(w, actor, other) >= 30:
		_bind(w, actor, other, "lover")
	elif affinity(w, actor, other) >= 45 and Opinion.total(w, other, actor) >= 0:
		_bind(w, actor, other, "friend")
		# A friend stands ready to do you a good turn.
		if owed(w, other, actor) == 0:
			owe(w, other, actor)
	return true

static func _bind(w: World, a: int, b: int, kind: String) -> void:
	var key := War.key(a, b)
	var had: String = w.store.bonds.get(key, "")
	if had == kind or had == "nemesis" or (had == "lover" and kind == "friend"):
		return
	w.store.bonds[key] = kind
	if w.player in [a, b]:
		var words := {"friend": "fast friends", "rival": "rivals", "lover": "lovers", "mentor": "pupil and teacher"}
		w.note("%s and %s are now %s." % [w.full_name(a), w.full_name(b), words[kind]])

## Bonds need tending; affairs come out; favour and affinity cool.
static func monthly(w: World) -> void:
	for key: String in w.store.affinity.keys():
		var pair: PackedStringArray = key.split(":")
		var a := int(pair[0])
		var b := int(pair[1])
		if not w.characters[a].is_alive() or not w.characters[b].is_alive():
			w.store.affinity.erase(key)
			continue
		if w.rng.chance("ties", 1, 4):
			w.store.affinity[key] -= signi(w.store.affinity[key]) * 2
		if w.store.bonds.get(key, "") == "lover" and (w.characters[a].spouse not in [0, b] or w.characters[b].spouse not in [0, a]) \
				and w.rng.chance("ties", 1, 60):
			_scandal(w, a, b)
	for key: String in w.store.favours.keys():
		var pair: PackedStringArray = key.split(":")
		if not w.characters[int(pair[0])].is_alive() or not w.characters[int(pair[1])].is_alive():
			w.store.favours.erase(key)

static func _scandal(w: World, a: int, b: int) -> void:
	w.store.bonds.erase(War.key(a, b))
	for pair: Array in [[a, b], [b, a]]:
		var c: Character = w.characters[pair[0]]
		if c.spouse != 0 and c.spouse != pair[1]:
			Mind.remember(w, c.spouse, pair[0], "Betrayed my bed", -45, 20)
			Mind.remember(w, c.spouse, pair[1], "Stole my spouse", -50, 20)
		Standing.shift(w, pair[0], -8)
		Repute.change(w, pair[0], "honour", -10)
	w.note("The love of %s and %s is the talk of every hall." % [w.full_name(a), w.full_name(b)])
