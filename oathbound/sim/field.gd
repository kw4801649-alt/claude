class_name Field
extends RefCounted
## The ground a host fights on: what helps it, and whether it can still be fed.

const CUT_STEPS := 12
const CUT_WORST := 30

## True when the county is in enemy hands to this army: not yet taken, or held by their host.
static func barred(w: World, owner: int, province: int) -> bool:
	var county := Realm.county(w, province)
	if county == null:
		return false
	for war: Dictionary in War.of(w, owner):
		var mine := War.side(war, owner)
		var theirs := War.side_of_county(w, war, county)
		if theirs != "" and w.store.occupied.get(province, {}).get(war.id, theirs) != mine:
			return true
	return false

## Whether the county belongs to an enemy, taken or not.
static func enemy_ground(w: World, owner: int, province: int) -> bool:
	var county := Realm.county(w, province)
	if county == null:
		return false
	for war: Dictionary in War.of(w, owner):
		var theirs := War.side_of_county(w, war, county)
		if theirs != "" and theirs != War.side(war, owner):
			return true
	return false

## Cut off: deep in enemy country with no road out that the enemy does not hold.
static func cut_off(w: World, army: Dictionary) -> bool:
	if not enemy_ground(w, army.owner, army.at):
		return false
	var seen := {army.at: true}
	var edge: Array = [army.at]
	for step in CUT_STEPS:
		var next: Array = []
		for at: int in edge:
			var p: Dictionary = w.provinces[at - 1]
			# Ships only bring bread from a friendly shore.
			for s: Array in p.sea:
				var port := Realm.county(w, s[0])
				if port != null and War.friendly(w, army.owner, port) and not barred(w, army.owner, s[0]):
					return false
			var near: Array = p.neighbours
			for raw: Variant in near:
				var n := int(raw)
				if seen.has(n):
					continue
				seen[n] = true
				if barred(w, army.owner, n):
					continue
				if not enemy_ground(w, army.owner, n):
					return false
				next.append(n)
		if next.is_empty():
			return true
		edge = next
	return false

## Each day cut off costs a little more, up to a limit.
static func hunger_penalty(army: Dictionary) -> int:
	return mini(CUT_WORST, army.get("cut", 0))

## Everything that raises or lowers a host in a fight, as [reason, percent].
static func modifiers(w: World, army: Dictionary, defending: bool) -> Array:
	var c: Character = w.characters[army.owner]
	var out: Array = []
	var add := func(name: String, value: int) -> void:
		if value != 0:
			out.append([name, value])
	var leader: Character = w.characters[War.commander(w, army)]
	add.call("%s commands" % leader.name, leader.skills.war * 3)
	add.call("Seasoned in war", 10 if c.perks.has("war_1") else 0)
	add.call("Arms of the house", 10 if Legacy.has(w, c.dynasty, "arms") else 0)
	add.call("Ways of war", Beliefs.bonus(w, c.culture, "attack_percent"))
	add.call("War is blessed", 10 if w.store.blessed.values().has(army.owner) else 0)
	var county := Realm.county(w, army.at)
	if county != null and War.friendly(w, army.owner, county):
		add.call("Drilled on home ground", Land.built(w, county, "charge"))
		if defending:
			add.call("Castles at their back", mini(20, Land.built(w, county, "defence") / 4))
			var seat := Realm.capital(w, army.owner)
			add.call("Defending the seat", 10 if seat != null and seat.province == army.at else 0)
	if defending:
		var terrain: String = w.provinces[army.at - 1].terrain
		add.call("Holding the %s" % terrain, {"plains": 0, "hills": 20, "mountains": 40}[terrain])
	add.call("Cut off from home", -hunger_penalty(army))
	add.call("Spirit", (60 + army.get("morale", 100) * 2 / 5) - 100)
	return out

## Strength before fortune, as the two sides would meet.
static func weight(w: World, army: Dictionary, foe: Dictionary, defending: bool, opening: bool = false) -> int:
	var power: int = army.men
	for kind: String in army.arms:
		var unit: Dictionary = w.config.economy.units[kind]
		var blow: int = army.arms[kind] * unit.men * unit.power
		if unit.has("counters") and foe.arms.has(unit.counters):
			blow += blow / 2
		if opening:
			blow = blow * 2 if kind == "archers" else blow / 3
		power += blow
	if opening:
		power /= 2  # the lines have not closed yet
	for knight in Court.knights(w, army.owner):
		if not w.store.captives.has(knight):
			power += 40 + w.characters[knight].skills.war * 10
	for line: Array in modifiers(w, army, defending):
		power = power * (100 + line[1]) / 100
	return power

## The attacker's share of the two weights, in percent.
static func odds(w: World, attacker: Dictionary, defender: Dictionary) -> int:
	var standing := defender.duplicate()
	standing.at = defender.at
	var x := weight(w, attacker.merged({"at": defender.at}, true), standing, false)
	var y := weight(w, standing, attacker, true)
	return x * 100 / maxi(1, x + y)

static func explain(w: World, army: Dictionary, defending: bool) -> String:
	var lines := modifiers(w, army, defending)
	if lines.is_empty():
		return "Nothing helps or hinders them."
	return "\n".join(lines.map(func(l: Array) -> String: return "%s: %+d%%" % [l[0], l[1]]))
