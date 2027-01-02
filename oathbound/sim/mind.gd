class_name Mind
extends RefCounted
## What people remember, whom they love or hate, what they want and what sort they are.

## Each axis runs from -2 to 2, read from traits.
const AXES := {"honour": ["honest", "deceitful"], "greed": ["greedy", "generous"],
	"boldness": ["bold", "cautious"], "loyalty": ["loyal", "ambitious"], "mercy": ["kind", "cruel"]}

static func temper(c: Character, axis: String) -> int:
	var ends: Array = AXES[axis]
	return (2 if c.traits.has(ends[0]) else 0) - (2 if c.traits.has(ends[1]) else 0)

## A memory that weakens year by year until forgotten.
static func remember(w: World, who: int, about: int, what: String, value: int, years: int) -> void:
	if who == about or who == 0 or about == 0:
		return
	for m: Dictionary in w.store.modifiers:
		if m.from == who and m.to == about and m.name == what:
			m.value = clampi(m.value + value, -80, 80)
			m.since = w.today
			m.until = w.today + years * 365
			return
	w.store.modifiers.append({"from": who, "to": about, "name": what, "value": value, "since": w.today,
		"until": w.today + years * 365})

static func bond(w: World, a: int, b: int) -> String:
	return w.store.bonds.get(War.key(a, b), "")

static func bonds_of(w: World, id: int) -> Array:
	var out: Array = []
	for key: String in w.store.bonds:
		var pair: PackedStringArray = key.split(":")
		if int(pair[0]) == id or int(pair[1]) == id:
			var other := int(pair[1]) if int(pair[0]) == id else int(pair[0])
			if w.characters[other].is_alive():
				out.append([other, w.store.bonds[key]])
	return out

## The people a ruler deals with daily.
static func _circle(w: World, id: int) -> Array:
	var out: Array = Realm.vassals(w, id).duplicate()
	out.append_array(Court.courtiers(w, id))
	var lord := Realm.liege_of(w, id)
	if lord != 0:
		out.append(lord)
	return out

static func _friendships(w: World, id: int) -> void:
	var circle := _circle(w, id)
	if circle.is_empty() or not w.rng.chance("mind", 1, 3):
		return
	var other: int = circle[w.rng.below("mind", circle.size())]
	if other == id or bond(w, id, other) != "":
		return
	var mine := Opinion.total(w, id, other)
	var theirs := Opinion.total(w, other, id)
	var kind := ""
	if mine >= 20 and theirs >= 20:
		kind = "friend"
	elif mine <= -15 or theirs <= -25:
		kind = "rival"
	if kind == "":
		return
	w.store.bonds[War.key(id, other)] = kind
	if w.player in [id, other]:
		w.note("%s and %s are now %s." % [w.full_name(id), w.full_name(other), "fast friends" if kind == "friend" else "rivals"])

## What a ruler is striving for just now: {kind, target}.
static func choose_want(w: World, id: int) -> Dictionary:
	var c: Character = w.characters[id]
	var lord := Realm.liege_of(w, id)
	for pair: Array in bonds_of(w, id):
		if pair[1] in ["rival", "nemesis"] and (pair[1] == "nemesis" or temper(c, "mercy") < 0 or w.rng.chance("mind", 1, 4)):
			return {"kind": "revenge", "target": pair[0]}
	if not c.claims.is_empty() and (temper(c, "boldness") > 0 or temper(c, "loyalty") < 0 or w.rng.chance("mind", 1, 3)):
		return {"kind": "claim", "target": c.claims[w.rng.below("mind", c.claims.size())]}
	if c.spouse == 0 and w.age(c) >= w.config.adult_age:
		return {"kind": "marriage", "target": 0}
	if lord != 0 and Court.expects_seat(w, lord, id) and not Court.has_seat(w, lord, id):
		return {"kind": "seat", "target": lord}
	if lord != 0 and temper(c, "loyalty") < 0:
		return {"kind": "freedom", "target": lord}
	if c.gold < 0 or temper(c, "greed") > 0:
		return {"kind": "wealth", "target": 0}
	if temper(c, "boldness") > 0:
		return {"kind": "glory", "target": 0}
	return {"kind": "safety", "target": 0}

static func describe_want(w: World, want: Dictionary) -> String:
	match want.kind:
		"revenge": return "to bring down %s" % w.full_name(want.target)
		"claim": return "to win %s" % w.titles[want.target].name
		"marriage": return "to find a match"
		"seat": return "a seat on %s's council" % w.full_name(want.target)
		"freedom": return "to be free of %s" % w.full_name(want.target)
		"wealth": return "to grow rich"
		"glory": return "to win a name in war"
	return "to keep what they have"

static func _want(w: World, id: int) -> void:
	var have: Dictionary = w.store.wants.get(id, {})
	if not have.is_empty():
		var done := false
		match have.kind:
			"revenge": done = not w.characters[have.target].is_alive()
			"claim": done = w.titles[have.target].holder == id or not w.characters[id].claims.has(have.target)
			"marriage": done = w.characters[id].spouse != 0
			"seat":
				done = Court.has_seat(w, have.target, id)
				if done:
					remember(w, id, have.target, "Raised me to the council", 15, 8)
		if not done and w.today - have.since < 1800:
			return
	var want := choose_want(w, id)
	want.since = w.today
	w.store.wants[id] = want

## The wrongs done to a parent are not forgotten at the graveside.
static func inherit(w: World, dead: int, heir: int) -> void:
	if heir != 0:
		for m: Dictionary in w.store.modifiers.duplicate():
			if m.from == dead and m.value <= -25:
				remember(w, heir, m.to, "My house remembers", m.value / 2, 15)
	for key: String in w.store.bonds.keys():
		var pair: PackedStringArray = key.split(":")
		if int(pair[0]) == dead or int(pair[1]) == dead:
			w.store.bonds.erase(key)
	w.store.wants.erase(dead)

static func monthly(w: World) -> void:
	var month: int = Calendar.ymd(w.today)[1]
	for id in Realm.rulers(w):
		# A third of rulers each month keeps the day light.
		if (id + month) % 3 == 0:
			_friendships(w, id)
			_want(w, id)
