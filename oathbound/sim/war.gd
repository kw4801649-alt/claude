class_name War
extends RefCounted
## Armies, movement, battles, sieges and peace.

const TRUCE_DAYS := 1826
const LONGEST := 1826

static func key(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]

static func between(w: World, a: int, b: int) -> Dictionary:
	for war: Dictionary in w.store.wars.values():
		if (war.att.has(a) and war.def.has(b)) or (war.att.has(b) and war.def.has(a)):
			return war
	return {}

static func of(w: World, id: int) -> Array:
	return w.store.wars.values().filter(func(war: Dictionary) -> bool:
		return war.att.has(id) or war.def.has(id))

static func defender_for(w: World, attacker: int, title: Title) -> int:
	var holder := title.holder
	var top := Realm.top_liege(w, holder)
	return holder if top == Realm.top_liege(w, attacker) else top

static func target_counties(w: World, title: Title) -> Array[Title]:
	var out: Array[Title] = []
	for t: Title in w.titles.values():
		if t.province != 0 and Realm.chain(w, t).has(title):
			out.append(t)
	return out

## Why this war may not be declared, or "".
static func objection(w: World, attacker: int, title: Title, cb: String) -> String:
	var c: Character = w.characters[attacker]
	if Realm.primary(w, attacker) == null:
		return "only a title holder can make war"
	if title.holder == attacker:
		return "you already hold it"
	var defender := defender_for(w, attacker, title)
	if defender == attacker:
		return "they are your own vassal"
	if not between(w, attacker, defender).is_empty():
		return "already at war with them"
	if w.store.truces.get(key(attacker, defender), 0) > w.today:
		return "a truce still holds"
	if w.store.allies.has(key(attacker, defender)):
		return "they are your ally"
	match cb:
		"claim":
			if not c.claims.has(title.id):
				return "you have no claim to it"
		"conquest":
			if title.tier != Title.COUNTY:
				return "only a county can be taken by conquest"
			if c.prestige < 100:
				return "needs 10 prestige"
			if not Realm.touches(w, attacker, [title]):
				return "it does not border your land"
		"holy":
			if title.province == 0 or Beliefs.county_faith(w, title.province) == c.faith:
				return "they share your faith"
			if c.piety < 100:
				return "needs 100 piety"
		"independence":
			if Realm.liege_of(w, attacker) != title.holder:
				return "they are not your liege"
		"revolt":
			return ""
		_:
			return "unknown justification"
	return ""

static func declare(w: World, attacker: int, title: Title, cb: String, against: int = 0) -> Dictionary:
	var defender := against if against != 0 else title.holder if cb == "independence" else defender_for(w, attacker, title)
	var war := {"id": w.new_id(), "attacker": attacker, "defender": defender, "cb": cb, "title": title.id,
		"score": 0, "battles": 0, "started": w.today, "att": [attacker], "def": [defender]}
	for other in Realm.rulers(w):
		if other in [attacker, defender]:
			continue
		var with_defender: bool = w.store.allies.has(key(other, defender))
		var with_attacker: bool = w.store.allies.has(key(other, attacker))
		if with_defender and not with_attacker:
			war.def.append(other)
		elif with_attacker and not with_defender:
			war.att.append(other)
	if cb == "conquest":
		w.characters[attacker].prestige -= 100
	elif cb == "holy":
		w.characters[attacker].piety -= 100
	w.store.wars[war.id] = war
	w.note("%s declares war on %s for %s." % [w.full_name(attacker), w.full_name(defender), title.name])
	return war

# --- armies ----------------------------------------------------------------

static func army_of(w: World, id: int) -> Dictionary:
	for army: Dictionary in w.store.armies.values():
		if army.owner == id:
			return army
	return {}

static func raise(w: World, id: int) -> Dictionary:
	var arms: Dictionary = w.store.arms.get(id, {}).duplicate()
	var army := {"id": w.new_id(), "owner": id, "at": Realm.capital(w, id).province, "path": [], "left": 0,
		"men": Economy.levies(w, id).total, "arms": arms, "siege": 0}
	w.store.armies[army.id] = army
	return army

static func strength(w: World, army: Dictionary) -> int:
	var total: int = army.men
	for kind: String in army.arms:
		var unit: Dictionary = w.config.economy.units[kind]
		total += army.arms[kind] * unit.men * unit.power
	return total

static func days_to(w: World, from: int, to: int) -> int:
	var p: Dictionary = w.provinces[from - 1]
	for s: Array in p.sea:
		if s[0] == to:
			return s[1]
	return {"plains": 6, "hills": 8, "mountains": 12}[w.provinces[to - 1].terrain]

## Quickest route, without the starting province. Empty when unreachable.
static func path(w: World, from: int, to: int) -> Array:
	var cost := {from: 0}
	var back := {}
	var buckets := {0: [from]}  # days so far -> provinces
	var at_cost := 0
	var queued := 1
	while queued > 0:
		if not buckets.has(at_cost):
			at_cost += 1
			continue
		var at: int = buckets[at_cost].pop_back()
		if buckets[at_cost].is_empty():
			buckets.erase(at_cost)
		queued -= 1
		if at == to:
			break
		if cost[at] != at_cost:
			continue
		var p: Dictionary = w.provinces[at - 1]
		var next: Array = p.neighbours.duplicate()
		for s: Array in p.sea:
			next.append(s[0])
		for raw: Variant in next:
			var n := int(raw)
			var d: int = at_cost + days_to(w, at, n)
			if not cost.has(n) or d < cost[n]:
				cost[n] = d
				back[n] = at
				if not buckets.has(d):
					buckets[d] = []
				buckets[d].append(n)
				queued += 1
	var out: Array = []
	var step := to
	while step != from:
		if not back.has(step):
			return []
		out.push_front(step)
		step = back[step]
	return out

## "att", "def" or "" for the side that owns a county in this war.
static func side_of_county(w: World, war: Dictionary, county: Title) -> String:
	for link in Realm.chain(w, county):
		if war.att.has(link.holder):
			return "att"
		if war.def.has(link.holder):
			return "def"
	return ""

static func side(war: Dictionary, id: int) -> String:
	return "att" if war.att.has(id) else "def" if war.def.has(id) else ""

static func day(w: World) -> void:
	if w.store.armies.is_empty():
		return
	for id: int in w.store.armies.keys():
		if not w.store.armies.has(id):
			continue
		var army: Dictionary = w.store.armies[id]
		if not army.path.is_empty():
			army.left -= 1
			if army.left <= 0:
				army.at = army.path.pop_front()
				army.siege = 0
				if not army.path.is_empty():
					army.left = days_to(w, army.at, army.path[0])
		_meet(w, army)
		if w.store.armies.has(id) and army.path.is_empty():
			_besiege(w, army)

static func _meet(w: World, army: Dictionary) -> void:
	for other: Dictionary in w.store.armies.values():
		if other.id == army.id or other.at != army.at:
			continue
		var war := between(w, army.owner, other.owner)
		if not war.is_empty():
			fight(w, war, army, other)
			return

static func _besiege(w: World, army: Dictionary) -> void:
	var county := Realm.county(w, army.at)
	if county == null:
		return
	for war: Dictionary in of(w, army.owner):
		var mine := side(war, army.owner)
		var theirs := side_of_county(w, war, county)
		if theirs == "":
			continue
		var holder_side: String = w.store.occupied.get(army.at, {}).get(war.id, theirs)
		if holder_side == mine:
			continue
		var power: int = army.men
		for kind: String in army.arms:
			power += army.arms[kind] * w.config.economy.units[kind].get("siege", 0) * 100
		army.siege += mini(power, 3000)
		var need: int = 30000 + county.development * 6000
		for b: String in county.buildings:
			need += need * w.config.economy.buildings[b].get("defence", 0) / 100
		need += need * Beliefs.bonus(w, Beliefs.county_culture(w, county.province), "siege_percent") / 100
		if army.siege >= need:
			army.siege = 0
			if not w.store.occupied.has(army.at):
				w.store.occupied[army.at] = {}
			w.store.occupied[army.at][war.id] = mine
			w.note("%s takes %s." % [w.full_name(army.owner), county.name])
			_score(w, war)
		return

static func _might(w: World, army: Dictionary, foe: Dictionary, defending: bool) -> int:
	var c: Character = w.characters[army.owner]
	var power := strength(w, army)
	for kind: String in army.arms:
		var unit: Dictionary = w.config.economy.units[kind]
		if unit.has("counters") and foe.arms.has(unit.counters):
			power += army.arms[kind] * unit.men * unit.power / 2
	var skill: int = c.skills.war
	var seat := Court.seat(w, army.owner, "marshal")
	if seat != 0:
		skill = maxi(skill, w.characters[seat].skills.war)
	power = power * (100 + skill * 3) / 100
	for knight in Court.knights(w, army.owner):
		power += 40 + w.characters[knight].skills.war * 10
	if c.perks.has("war_1"):
		power = power * 110 / 100
	if Legacy.has(w, c.dynasty, "arms"):
		power = power * 110 / 100
	if defending:
		power = power * (100 + {"plains": 0, "hills": 20, "mountains": 40}[w.provinces[army.at - 1].terrain]) / 100
	return power * (85 + w.rng.below("war", 31)) / 100

static func fight(w: World, war: Dictionary, a: Dictionary, b: Dictionary) -> void:
	# The army that was already standing there holds the ground.
	var x := _might(w, a, b, false)
	var y := _might(w, b, a, b.path.is_empty())
	var winner: Dictionary = a if x >= y else b
	var loser: Dictionary = b if x >= y else a
	var fallen: int = 0
	for pair: Array in [[winner, 12], [loser, 35]]:
		var army: Dictionary = pair[0]
		var dead: int = army.men * pair[1] / 100
		army.men -= dead
		if army == loser:
			fallen = dead
		for kind: String in army.arms:
			army.arms[kind] -= army.arms[kind] * pair[1] / 200
	var worth := clampi(fallen / 40, 5, 30)
	war.battles += worth if side(war, winner.owner) == "att" else -worth
	w.note("%s defeats %s at %s." % [w.full_name(winner.owner), w.full_name(loser.owner), w.provinces[winner.at - 1].name])
	w.characters[winner.owner].prestige += 100
	Legacy.add_stress(w, loser.owner, 25)
	if Beliefs.has_tenet(w, w.characters[winner.owner].faith, "martial"):
		w.characters[winner.owner].piety += 50
	Court.battle_toll(w, winner.owner, loser.owner)
	loser.siege = 0
	loser.path = []
	var away: Array = w.provinces[loser.at - 1].neighbours
	if loser.men < 100 or away.is_empty():
		w.store.armies.erase(loser.id)
	else:
		loser.at = away[w.rng.below("war", away.size())]
	_score(w, war)

static func _score(w: World, war: Dictionary) -> void:
	var goal := target_counties(w, w.titles[war.title])
	var taken := 0
	for t in goal:
		if w.store.occupied.get(t.province, {}).get(war.id, "") == "att":
			taken += 1
	var lost := 0
	var home := Realm.counties(w, war.attacker)
	for t in home:
		if w.store.occupied.get(t.province, {}).get(war.id, "") == "def":
			lost += 1
	war.score = clampi(war.battles + taken * 100 / maxi(1, goal.size()) - lost * 100 / maxi(1, home.size()), -100, 100)

static func month(w: World) -> void:
	for army: Dictionary in w.store.armies.values():
		var county := Realm.county(w, army.at)
		var supply: int = 1500 + (county.development * 500 if county != null else 500)
		if army.men > supply:
			army.men -= (army.men - supply) / 10
		if of(w, army.owner).is_empty():
			w.store.armies.erase(army.id)
	for war: Dictionary in w.store.wars.values().duplicate():
		if war.score >= 100:
			finish(w, war, "att")
		elif war.score <= -100:
			finish(w, war, "def")
		elif w.today - war.started > LONGEST:
			finish(w, war, "")
		else:
			# Holding the whole goal slowly wins the war.
			var goal := target_counties(w, w.titles[war.title])
			if not goal.is_empty() and goal.all(func(t: Title) -> bool:
					return w.store.occupied.get(t.province, {}).get(war.id, "") == "att"):
				war.battles += 5
				_score(w, war)

## winner is "att", "def" or "" for a peace with no gains.
static func finish(w: World, war: Dictionary, winner: String) -> void:
	w.store.wars.erase(war.id)
	for province: int in w.store.occupied.keys():
		w.store.occupied[province].erase(war.id)
		if w.store.occupied[province].is_empty():
			w.store.occupied.erase(province)
	var a: Character = w.characters[war.attacker]
	var d: Character = w.characters[war.defender]
	var title: Title = w.titles[war.title]
	w.store.truces[key(war.attacker, war.defender)] = w.today + TRUCE_DAYS
	if winner == "att":
		_enforce(w, war, title)
		a.prestige += 200
		a.renown += 50
		w.note("%s wins the war for %s." % [w.full_name(a.id), title.name])
	elif winner == "def":
		var paid := maxi(0, a.gold / 2)
		a.gold -= paid
		d.gold += paid
		a.prestige -= 150
		d.prestige += 150
		w.note("%s throws back %s." % [w.full_name(d.id), w.full_name(a.id)])
	else:
		w.note("%s and %s make peace." % [w.full_name(a.id), w.full_name(d.id)])
	for army: Dictionary in w.store.armies.values():
		if of(w, army.owner).is_empty():
			w.store.armies.erase(army.id)

static func _enforce(w: World, war: Dictionary, title: Title) -> void:
	var winner: int = war.attacker
	if war.cb in ["independence", "revolt"]:
		for t in w.titles_of(winner):
			if t.province == 0 or t.liege == title.id:
				t.liege = 0
		w.touch()
		if war.cb == "revolt" and w.characters[winner].claims.has(title.id):
			w.set_holder(title, winner)
		elif war.cb == "revolt":
			for v: int in war.att:
				w.store.obligations[v] = "light"
		return
	var loser := title.holder
	var lands := target_counties(w, title)
	w.set_holder(title, winner)
	for t in lands:
		if t.holder == loser or t == title:
			w.set_holder(t, winner)
	if title.tier == Title.COUNTY:
		var mine := Realm.primary(w, winner)
		title.liege = mine.id if mine.tier > Title.COUNTY else 0
	elif title.tier >= Title.KINGDOM:
		title.liege = 0
	w.touch()
	w.characters[winner].claims.erase(title.id)
	var former: Character = w.characters[loser]
	if former.is_alive() and not former.claims.has(title.id):
		former.claims.append(title.id)

## A dead leader's wars, army and claims pass to the heir.
static func inherit(w: World, dead: int, heir: int) -> void:
	for war: Dictionary in w.store.wars.values().duplicate():
		for list: Array in [war.att, war.def]:
			var at := list.find(dead)
			if at >= 0:
				if heir == 0 or list.has(heir):
					list.remove_at(at)
				else:
					list[at] = heir
		var leader: int = war.attacker if war.attacker != dead else heir
		var foe: int = war.defender if war.defender != dead else heir
		if leader == 0 or foe == 0 or leader == foe or war.att.has(foe) or w.titles[war.title].holder == leader:
			finish_quietly(w, war)
		else:
			war.attacker = leader
			war.defender = foe
	var army := army_of(w, dead)
	if not army.is_empty():
		if heir != 0 and army_of(w, heir).is_empty():
			army.owner = heir
		else:
			w.store.armies.erase(army.id)

static func finish_quietly(w: World, war: Dictionary) -> void:
	w.store.wars.erase(war.id)
	for province: int in w.store.occupied:
		w.store.occupied[province].erase(war.id)
