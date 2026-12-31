class_name Politics
extends RefCounted
## Alliances, factions, ultimatums and revolts.

const ANGER_NEEDED := 8

static func allied(w: World, a: int, b: int) -> bool:
	return w.store.allies.has(War.key(a, b))

## A living marriage between the two households.
static func marriage_tie(w: World, a: int, b: int) -> bool:
	var house := func(id: int) -> Array:
		var c: Character = w.characters[id]
		return [id] + c.children
	var theirs: Array = house.call(b)
	for id: int in house.call(a):
		var spouse: int = w.characters[id].spouse
		if spouse != 0 and theirs.has(spouse):
			return true
	return false

static func strength_percent(w: World, faction: Dictionary) -> int:
	var theirs := 0
	for id: int in faction.members:
		theirs += Economy.levies(w, id).total
	var lords: int = maxi(1, Economy.levies(w, faction.lord).total)
	return theirs * 100 / lords

static func _unhappy(w: World, vassal: int, lord: int) -> bool:
	if w.store.get("hostages", {}).has(vassal) or Intrigue.has_hook(w, lord, vassal):
		return false
	var threshold := -10 if not w.characters[vassal].traits.has("cautious") else -30
	return Opinion.total(w, vassal, lord) < threshold

static func monthly(w: World) -> void:
	for lord in Realm.rulers(w):
		var members: Array = Realm.vassals(w, lord).filter(func(v: int) -> bool:
			return _unhappy(w, v, lord) and War.of(w, v).is_empty())
		if members.is_empty():
			w.store.factions.erase(lord)
			continue
		var f: Dictionary = w.store.factions.get(lord, {"lord": lord, "anger": 0, "claimant": 0})
		f.members = members
		var title := Realm.primary(w, lord)
		if title == null:
			continue
		f.claimant = 0
		for v: int in members:
			if w.characters[v].claims.has(title.id):
				f.claimant = v
		var power := strength_percent(w, f)
		f.anger = f.anger + 1 if power >= 60 else maxi(0, f.anger - 1)
		w.store.factions[lord] = f
		if f.anger >= ANGER_NEEDED and War.of(w, lord).is_empty():
			f.anger = 0
			Events.ask(w, lord, {"kind": "ultimatum", "members": members.duplicate(), "claimant": f.claimant, "power": power})
	for key: String in w.store.allies.keys():
		var pair: PackedStringArray = key.split(":")
		if not marriage_tie(w, int(pair[0]), int(pair[1])):
			w.store.allies.erase(key)

## The lord either gives way or faces a war.
static func answer(w: World, lord: int, ultimatum: Dictionary, give_way: bool) -> void:
	var members: Array = ultimatum.members.filter(func(v: int) -> bool:
		return w.characters[v].is_alive() and Realm.liege_of(w, v) == lord)
	var title := Realm.primary(w, lord)
	if members.is_empty() or title == null:
		return
	w.store.factions.erase(lord)
	if give_way:
		if ultimatum.claimant != 0 and members.has(ultimatum.claimant):
			w.set_holder(title, ultimatum.claimant)
			w.note("%s gives up %s to %s." % [w.full_name(lord), title.name, w.full_name(ultimatum.claimant)])
		else:
			for v: int in members:
				w.store.obligations[v] = "light"
				Opinion.modify(w, v, lord, "Concessions", 25, 1800)
			w.characters[lord].prestige -= 200
			w.note("%s gives way to the discontented." % w.full_name(lord))
		return
	var leader: int = ultimatum.claimant if members.has(ultimatum.claimant) else members[0]
	if War.between(w, leader, lord).is_empty():
		var war := War.declare(w, leader, title, "revolt", lord)
		for v: int in members:
			if not war.att.has(v):
				war.att.append(v)
			war.def.erase(v)
