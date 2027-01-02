class_name Repute
extends RefCounted
## What is said of a person. Deeds make it; years wear it down. It colours every opinion.

const AXES := ["honour", "mercy", "generosity"]
const NAMES := {"honour": "Good faith", "mercy": "Mercy", "generosity": "Open hand"}

static func of(w: World, id: int, axis: String) -> int:
	return w.store.repute.get(id, {}).get(axis, 0)

static func change(w: World, id: int, axis: String, by: int) -> void:
	if not w.store.repute.has(id):
		w.store.repute[id] = {"honour": 0, "mercy": 0, "generosity": 0}
	w.store.repute[id][axis] = clampi(w.store.repute[id][axis] + by, -100, 100)

static func fade(w: World) -> void:
	for id: int in w.store.repute.keys():
		var any := false
		for axis: String in AXES:
			var at: int = w.store.repute[id][axis]
			w.store.repute[id][axis] = at - signi(at) * mini(absi(at), 2)
			any = any or w.store.repute[id][axis] != 0
		if not any or not w.characters[id].is_alive():
			w.store.repute.erase(id)

## The by-name a reputation earns, or "".
static func epithet(w: World, id: int) -> String:
	var words := {"honour": ["the Faithless", "the True"], "mercy": ["the Cruel", "the Merciful"],
		"generosity": ["the Grasping", "the Open-handed"]}
	var best := ""
	var most := 29
	for axis: String in AXES:
		var at := of(w, id, axis)
		if absi(at) > most:
			most = absi(at)
			best = words[axis][0 if at < 0 else 1]
	return best

## How `observer` feels about what is said of `about`.
static func lines(w: World, observer: Character, about: int) -> Array:
	var out: Array = []
	var said: Dictionary = w.store.repute.get(about, {})
	if said.is_empty():
		return out
	if absi(said.honour) >= 9:
		out.append(["Keeps their word" if said.honour > 0 else "Breaks their word", said.honour / 4])
	# The cruel do not mind cruelty.
	if absi(said.mercy) >= 10 and Mind.temper(observer, "mercy") >= 0:
		out.append(["Known as merciful" if said.mercy > 0 else "Known as cruel", said.mercy / (4 if Mind.temper(observer, "mercy") > 0 else 7)])
	if absi(said.generosity) >= 12:
		out.append(["Open-handed" if said.generosity > 0 else "Grasping", said.generosity / 8])
	return out

## Every command that succeeds passes through here, so a deed is judged once, whoever does it.
static func record(w: World, command: Command) -> void:
	if command is Rule.Arrest:
		var just: bool = Intrigue.has_hook(w, command.actor, command.other) or w.store.secrets.values().any(
			func(s: Dictionary) -> bool: return s.owner == command.other and s.exposed)
		if not just:
			change(w, command.actor, "mercy", -12)
			change(w, command.actor, "honour", -6)
	elif command is Rule.Release:
		change(w, command.actor, "mercy", 10)
	elif command is Rule.Exile:
		change(w, command.actor, "mercy", -4)
	elif command is Campaign.Raid:
		change(w, command.actor, "mercy", -9)
	elif command is Deeds.Gift:
		change(w, command.actor, "generosity", 3)
	elif command is Act.Relieve:
		change(w, command.actor, "generosity", 7)
		change(w, command.actor, "mercy", 2)
	elif command is Rule.Grant:
		change(w, command.actor, "generosity", 5)
	elif command is Rule.Revoke:
		change(w, command.actor, "honour", -8)
	elif command is Deeds.Blackmail:
		change(w, command.actor, "honour", -8)
	elif command is Deeds.TakeHostage:
		change(w, command.actor, "mercy", -5)
	elif command is Act.SetTax and command.level == "harsh":
		change(w, command.actor, "generosity", -8)
