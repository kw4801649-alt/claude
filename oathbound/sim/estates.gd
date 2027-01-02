class_name Estates
extends RefCounted
## The three powers of a realm, the privileges they hold and the church's anger.

const NAMES := {"nobles": "The nobles", "church": "The clergy", "towns": "The townspeople"}
const PRIVILEGES := {
	"noble_courts": {"name": "Courts for the nobles", "estate": "nobles", "does": "Vassal taxes fall by a third."},
	"church_lands": {"name": "Church lands untaxed", "estate": "church", "does": "Your own taxes fall by a tenth."},
	"town_charters": {"name": "Charters for the towns", "estate": "towns", "does": "Trade grows by a quarter; taxes fall a little."},
}

static func holds(w: World, ruler: int, privilege: String) -> bool:
	return w.store.privileges.get(ruler, []).has(privilege)

static func favour(w: World, ruler: int, estate: String) -> int:
	return w.store.estates.get(ruler, {}).get(estate, 50)

static func change(w: World, ruler: int, estate: String, by: int) -> void:
	if not w.store.estates.has(ruler):
		w.store.estates[ruler] = {"nobles": 50, "church": 50, "towns": 50}
	w.store.estates[ruler][estate] = clampi(w.store.estates[ruler][estate] + by, 0, 100)

## Where an estate's favour is heading, and why.
static func lines(w: World, ruler: int, estate: String) -> Array:
	var out: Array = [["As things are", 50]]
	var add := func(name: String, value: int) -> void:
		if value != 0:
			out.append([name, value])
	var tax := Land.policy(w, ruler)
	var weight: int = {"nobles": 8, "church": 4, "towns": 14}[estate]
	add.call("%s taxes" % tax.capitalize(), weight if tax == "light" else -weight if tax == "harsh" else 0)
	for key: String in PRIVILEGES:
		if PRIVILEGES[key].estate == estate and holds(w, ruler, key):
			add.call(PRIVILEGES[key].name, 20)
	var lands := Realm.domain(w, ruler)
	var count := func(kinds: Array) -> int:
		var n := 0
		for t: Title in lands:
			for kind: String in kinds:
				n += Land.level(t, kind)
		return n
	var each: int = maxi(1, lands.size())
	match estate:
		"nobles":
			var seated := 0
			for v: int in Realm.vassals(w, ruler):
				seated += 1 if Court.has_seat(w, ruler, v) else 0
			add.call("Vassals on the council", seated * 5)
			add.call("A doubtful ruler", mini(0, Standing.legitimacy(w, ruler) - 50) / 2)
		"church":
			add.call("Churches and monasteries", mini(25, count.call(["church", "monastery"]) * 10 / each))
			add.call("Your piety", clampi(w.characters[ruler].piety / 500, -10, 8))
			add.call("Unblessed war on fellow believers", -18 if War.of(w, ruler).any(func(war: Dictionary) -> bool:
				return war.attacker == ruler and war.cb != "revolt" and w.store.blessed.get(war.id, 0) != ruler and w.characters[war.defender].faith == w.characters[ruler].faith) else 0)
			add.call("A murderer rules", -30 if w.store.secrets.values().any(func(s: Dictionary) -> bool:
				return s.owner == ruler and s.exposed and s.kind == "murderer") else 0)
		"towns":
			add.call("Markets and roads", mini(25, count.call(["market", "road", "port"]) * 10 / each))
			add.call("War at the gates", -12 if not War.of(w, ruler).is_empty() else 0)
	return out

static func excommunicated(w: World, id: int) -> bool:
	return w.store.excommunicated.has(id)

static func monthly(w: World, slice: int = -1) -> void:
	for ruler in Realm.rulers(w):
		if slice >= 0 and ruler % 2 != slice:
			continue
		for estate: String in NAMES:
			var goal := 0
			for line: Array in lines(w, ruler, estate):
				goal += line[1]
			change(w, ruler, estate, clampi(clampi(goal, 0, 100) - favour(w, ruler, estate), -2, 2))
		var c: Character = w.characters[ruler]
		var faith: Dictionary = w.config.beliefs.faiths.get(c.faith, w.store.faiths.get(c.faith, {}))
		if faith.get("head", "") != "" and not excommunicated(w, ruler) and favour(w, ruler, "church") < 40 \
				and w.rng.chance("estates", 1, 36):
			excommunicate(w, ruler, faith.head)
	for id: int in w.store.excommunicated.keys():
		if not w.characters[id].is_alive():
			w.store.excommunicated.erase(id)
	if slice <= 0:
		_tributes(w)

static func excommunicate(w: World, id: int, by: String) -> void:
	w.store.excommunicated[id] = w.today
	Standing.shift(w, id, -20)
	w.note("%s is cast out of the faith by %s." % [w.full_name(id), by])

static func _tributes(w: World) -> void:
	for payer: int in w.store.tributes.keys():
		var t: Dictionary = w.store.tributes[payer]
		if not w.characters[payer].is_alive() or not w.characters[t.to].is_alive():
			w.store.tributes.erase(payer)
			continue
		w.characters[payer].gold -= t.monthly
		w.characters[t.to].gold += t.monthly
		t.left -= 1
		if t.left <= 0:
			w.store.tributes.erase(payer)
