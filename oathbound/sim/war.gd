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

static func target_counties(w: World, title: Title) -> Array:
	return Realm.index(w).under.get(title.id, [])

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
	if w.store.pacts.get(key(attacker, defender), 0) > w.today:
		return "you have sworn peace with them"
	if not cb in ["independence", "revolt"] and not council_agrees(w, attacker, defender):
		return "your council will not follow a ruler so doubted"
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

## A ruler with a weak claim on loyalty needs the council's consent for war.
static func council_agrees(w: World, ruler: int, foe: int) -> bool:
	var seats: Array = w.store.council.get(ruler, {}).values().filter(func(id: int) -> bool:
		return w.characters[id].is_alive())
	if seats.size() < 2 or Standing.legitimacy(w, ruler) >= 40:
		return true
	var against := 0
	for member: int in seats:
		if Opinion.total(w, member, ruler) < Opinion.total(w, member, foe):
			against += 1
	return against * 2 <= seats.size()

## An ally called to arms may find reasons to stay at home.
static func _answers(w: World, ally: int, caller: int) -> bool:
	if ally == w.player:
		return true
	if Opinion.total(w, ally, caller) >= -10 and w.characters[ally].gold >= 0:
		return true
	w.store.allies.erase(key(ally, caller))
	Mind.remember(w, caller, ally, "Failed me in war", -30, 15)
	Standing.shift(w, ally, -6)
	w.note("%s will not answer the call of %s." % [w.full_name(ally), w.full_name(caller)])
	return false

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
			if _answers(w, other, defender):
				war.def.append(other)
		elif with_attacker and not with_defender:
			if _answers(w, other, attacker):
				war.att.append(other)
	if cb == "conquest":
		w.characters[attacker].prestige -= 100
	elif cb == "holy":
		w.characters[attacker].piety -= 100
	w.store.wars[war.id] = war
	w.note("%s declares war on %s for %s." % [w.full_name(attacker), w.full_name(defender), title.name])
	return war

# --- armies ----------------------------------------------------------------

static func armies_of(w: World, id: int) -> Array:
	return w.store.armies.values().filter(func(a: Dictionary) -> bool: return a.owner == id)

## The ruler's main host: the largest they have in the field.
static func army_of(w: World, id: int) -> Dictionary:
	var best: Dictionary = {}
	for army: Dictionary in w.store.armies.values():
		if army.owner == id and (best.is_empty() or army.men > best.men):
			best = army
	return best

## A levy gathers: half at once, the rest as men walk in from the villages.
static func raise(w: World, id: int) -> Dictionary:
	var arms: Dictionary = w.store.arms.get(id, {}).duplicate()
	var total: int = Economy.levies(w, id).total
	var army := {"id": w.new_id(), "owner": id, "at": Realm.capital(w, id).province, "path": [], "left": 0,
		"men": total / 2, "coming": total - total / 2, "arms": arms, "siege": 0, "morale": 100, "supply": 30,
		"dead": 0, "battle": 0, "commander": best_commander(w, id), "mercs": 0}
	if w.store.companies.has(id):
		army.mercs = w.store.companies[id].men
		army.men += army.mercs
	w.store.armies[army.id] = army
	return army

static func best_commander(w: World, id: int, taken: Array = []) -> int:
	var best := id
	var skill: int = w.characters[id].skills.war
	var seat := Court.seat(w, id, "marshal")
	for other: int in Court.knights(w, id) + ([seat] if seat != 0 else []):
		if w.characters[other].skills.war > skill and not taken.has(other) and not w.store.captives.has(other):
			best = other
			skill = w.characters[other].skills.war
	return best

static func commander(w: World, army: Dictionary) -> int:
	var id: int = army.get("commander", army.owner)
	if id != army.owner and (not w.characters[id].is_alive() or w.store.captives.has(id)):
		id = best_commander(w, army.owner)
		army.commander = id
	return id

## True where an army may eat from the barns.
static func friendly(w: World, owner: int, county: Title) -> bool:
	if county == null:
		return false
	var wars := of(w, owner)
	for link in Realm.chain(w, county):
		if link.holder == owner:
			return true
		for war: Dictionary in wars:
			if side(war, link.holder) != "" and side(war, link.holder) != side(war, owner):
				return false
	return true

static func most_supply(w: World, county: Title) -> int:
	return 30 + (Land.built(w, county, "trade") + Beliefs.bonus(w, Beliefs.county_culture(w, county.province), "supply") if county != null else 0)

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
	for id: int in w.store.battles.keys():
		if w.store.battles.has(id):
			_round(w, w.store.battles[id])
	if w.store.armies.is_empty():
		return
	for id: int in w.store.armies.keys():
		if not w.store.armies.has(id):
			continue
		var army: Dictionary = w.store.armies[id]
		_provision(w, army)
		if not w.store.armies.has(id) or army.get("battle", 0) != 0:
			continue
		if not army.path.is_empty():
			army.left -= 1
			if army.left <= 0:
				army.at = army.path.pop_front()
				army.siege = 0
				if not army.path.is_empty():
					_set_out(w, army)
		_meet(w, army)
		if w.store.armies.has(id) and army.get("battle", 0) == 0 and army.path.is_empty():
			var county := Realm.county(w, army.at)
			if county != null and w.store.risings.has(county.id) and friendly(w, army.owner, county):
				Land.crush(w, county, army)
			_besiege(w, army)

## Starts the next leg of a march. Crossing the sea means hiring ships.
static func _set_out(w: World, army: Dictionary) -> void:
	army.left = days_to(w, army.at, army.path[0])
	for s: Array in w.provinces[army.at - 1].sea:
		if s[0] == army.path[0]:
			w.characters[army.owner].gold -= army.men / 20

## Men join, bread runs short, spirits rise and fall.
static func _provision(w: World, army: Dictionary) -> void:
	var county := Realm.county(w, army.at)
	var home := friendly(w, army.owner, county)
	if army.get("coming", 0) > 0 and home:
		var arrived: int = mini(army.coming, maxi(20, (army.men + army.coming) / 20))
		army.men += arrived
		army.coming -= arrived
	var change := 3 if home and county.food > 0 else -1
	if Field.cut_off(w, army):
		army.cut = army.get("cut", 0) + 1
		change -= 2
		if army.cut == 5 and army.owner == w.player:
			w.note("Your host at %s is cut off from home." % w.provinces[army.at - 1].name)
	else:
		army.cut = 0
	if county != null and army.men > 1500 + county.development * 500:
		change -= 2
	var month: int = Calendar.ymd(w.today)[1]
	if (month == 12 or month <= 2) and w.provinces[army.at - 1].terrain == "mountains":
		change -= 1
	army.supply = clampi(army.get("supply", 30) + change, 0, most_supply(w, county))
	if army.supply == 0:
		var lost: int = maxi(1, army.men / 150)
		army.men -= lost
		army.dead = army.get("dead", 0) + lost
		army.morale = maxi(20, army.get("morale", 100) - 1)
	elif army.get("battle", 0) == 0:
		army.morale = mini(100, army.get("morale", 100) + 1)
	if army.men < 50 and army.get("coming", 0) == 0:
		remove_army(w, army)

static func remove_army(w: World, army: Dictionary) -> void:
	Land.lose_men(w, army.owner, army.get("dead", 0))
	w.store.armies.erase(army.id)

static func _meet(w: World, army: Dictionary) -> void:
	for other: Dictionary in w.store.armies.values():
		if other.id == army.id or other.at != army.at or other.get("battle", 0) != 0:
			continue
		var war := between(w, army.owner, other.owner)
		if not war.is_empty():
			begin_battle(w, war, army, other)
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
		power += power * Beliefs.bonus(w, w.characters[army.owner].culture, "breach_percent") / 100
		if county.food <= 0:
			power *= 2  # a starving town opens its gates sooner
		var need: int = 30000 + county.development * 6000
		need += need * Land.built(w, county, "defence") / 100
		need += need * Beliefs.bonus(w, Beliefs.county_culture(w, county.province), "siege_percent") / 100
		if army.siege >= need:
			capture(w, war, army, county)
		return

static func capture(w: World, war: Dictionary, army: Dictionary, county: Title) -> void:
	army.siege = 0
	if not w.store.occupied.has(army.at):
		w.store.occupied[army.at] = {}
	w.store.occupied[army.at][war.id] = side(war, army.owner)
	county.damage = mini(60, county.damage + 10)
	w.note("%s takes %s." % [w.full_name(army.owner), county.name])
	_score(w, war)

static func garrison(w: World, county: Title) -> int:
	return 100 + Land.built(w, county, "defence") * 6 + county.development * 30

static func _might(w: World, army: Dictionary, foe: Dictionary, defending: bool, opening: bool = false) -> int:
	return Field.weight(w, army, foe, defending, opening) * (85 + w.rng.below("war", 31)) / 100

## The army that was already standing there holds the ground.
static func begin_battle(w: World, war: Dictionary, a: Dictionary, b: Dictionary) -> Dictionary:
	var battle := {"id": w.new_id(), "war": war.id, "at": b.at, "a": a.id, "b": b.id, "days": 0,
		"holds": b.path.is_empty(), "fallen": {a.id: 0, b.id: 0}}
	battle.why = {a.id: Field.explain(w, a, false), b.id: Field.explain(w, b, battle.holds)}
	a.battle = battle.id
	b.battle = battle.id
	a.path = []
	b.path = []
	a.siege = 0
	b.siege = 0
	w.store.battles[battle.id] = battle
	w.note("Battle is joined at %s." % w.provinces[b.at - 1].name)
	return battle

## Fights a whole battle at once.
static func fight(w: World, war: Dictionary, a: Dictionary, b: Dictionary) -> void:
	var battle := begin_battle(w, war, a, b)
	while w.store.battles.has(battle.id):
		_round(w, battle)

## One day of fighting: arrows first, then hand to hand until one side breaks.
static func _round(w: World, battle: Dictionary) -> void:
	if not w.store.armies.has(battle.a) or not w.store.armies.has(battle.b) or not w.store.wars.has(battle.war):
		_part(w, battle)
		return
	var a: Dictionary = w.store.armies[battle.a]
	var b: Dictionary = w.store.armies[battle.b]
	battle.days += 1
	var opening: bool = battle.days <= 2
	var x := _might(w, a, b, false, opening)
	var y := _might(w, b, a, battle.holds, opening)
	for pair: Array in [[a, y, x], [b, x, y]]:
		var army: Dictionary = pair[0]
		var dead: int = mini(army.men, maxi(5, pair[1] / 30))
		army.men -= dead
		army.dead = army.get("dead", 0) + dead
		battle.fallen[army.id] += dead
		var pressed: int = clampi(pair[1] * 100 / maxi(1, pair[2]), 40, 300)
		army.morale = maxi(0, army.morale - (4 if opening else 11) * pressed / 100)
	if a.morale <= 30 or b.morale <= 30 or a.men < 100 or b.men < 100 or battle.days >= 20:
		var winner: Dictionary = a if a.morale * maxi(1, a.men) >= b.morale * maxi(1, b.men) else b
		_rout(w, w.store.wars[battle.war], battle, winner, b if winner == a else a)

static func _part(w: World, battle: Dictionary) -> void:
	for id: int in [battle.a, battle.b]:
		if w.store.armies.has(id):
			w.store.armies[id].battle = 0
	w.store.battles.erase(battle.id)

static func _rout(w: World, war: Dictionary, battle: Dictionary, winner: Dictionary, loser: Dictionary) -> void:
	# Pursuit: horsemen cut down the fleeing.
	var ridden: int = mini(loser.men, loser.men / 12 + winner.arms.get("horsemen", 0) * 40)
	loser.men -= ridden
	loser.dead += ridden
	var fallen: int = battle.fallen[loser.id] + ridden
	for army: Dictionary in [winner, loser]:
		for kind: String in army.arms:
			army.arms[kind] -= army.arms[kind] * (10 if army == winner else 30) / 100
		Land.lose_men(w, army.owner, army.dead)
		army.dead = 0
	var worth := clampi(fallen / 40, 5, 30)
	war.battles += worth if side(war, winner.owner) == "att" else -worth
	w.note("%s defeats %s at %s: %d fall against %d." % [w.full_name(winner.owner), w.full_name(loser.owner),
		w.provinces[winner.at - 1].name, fallen, battle.fallen[winner.id]])
	w.characters[winner.owner].prestige += 100
	Standing.shift(w, winner.owner, 5)
	Standing.shift(w, loser.owner, -5)
	Legacy.add_stress(w, loser.owner, 25)
	if Beliefs.has_tenet(w, w.characters[winner.owner].faith, "martial"):
		w.characters[winner.owner].piety += 50
	_report(w, battle, winner, loser, fallen)
	_captives(w, war, winner, loser)
	Court.battle_toll(w, winner.owner, loser.owner)
	_part(w, battle)
	if not w.store.armies.has(loser.id):
		return
	loser.morale = 35
	var away: Array = w.provinces[loser.at - 1].neighbours
	if loser.men < 100 or away.is_empty():
		remove_army(w, loser)
	else:
		loser.at = away[w.rng.below("war", away.size())]
	_score(w, war)

static func _report(w: World, battle: Dictionary, winner: Dictionary, loser: Dictionary, lost: int) -> void:
	if w.player == 0 or (winner.owner != w.player and loser.owner != w.player):
		return
	var won: bool = winner.owner == w.player
	var mine: Dictionary = winner if won else loser
	var theirs: Dictionary = loser if won else winner
	var paid: int = battle.fallen[winner.id]
	var text := "Your dead: %d. Theirs: %d.\nYou have %d men left, they have %d.\n\nWhat told for you:\n%s\n\nWhat told for them:\n%s" % [
		paid if won else lost, lost if won else paid, mine.men, theirs.men,
		battle.why.get(mine.id, ""), battle.why.get(theirs.id, "")]
	if not w.store.has("news"):
		w.store.news = []
	w.store.news.append({"date": w.today, "title": "%s at %s" % ["Victory" if won else "Defeat", w.provinces[winner.at - 1].name], "text": text})

## Lords taken on the field are worth a ransom.
static func _captives(w: World, war: Dictionary, winner: Dictionary, loser: Dictionary) -> void:
	var at_risk: Array = Court.knights(w, loser.owner)
	at_risk.append(commander(w, loser))
	for person: int in at_risk:
		if not w.store.captives.has(person) and w.characters[person].is_alive() \
				and w.rng.chance("war", 3 if person == loser.owner else 8, 100):
			w.store.captives[person] = {"by": winner.owner, "since": w.today}
			w.note("%s is taken prisoner." % w.full_name(person))
			if person == war.attacker or person == war.defender:
				war.battles += 30 if side(war, winner.owner) == "att" else -30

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
		Land.lose_men(w, army.owner, army.get("dead", 0))
		army.dead = 0
		if of(w, army.owner).is_empty():
			w.store.armies.erase(army.id)
	# Unpaid sellswords leave; captives long held are let go.
	for ruler: int in w.store.companies.keys():
		if not w.characters[ruler].is_alive() or w.characters[ruler].gold < 0:
			for army: Dictionary in armies_of(w, ruler):
				army.men = maxi(0, army.men - army.mercs)
				army.mercs = 0
			w.store.companies.erase(ruler)
	for person: int in w.store.captives.keys():
		if not w.characters[person].is_alive() or not w.characters[w.store.captives[person].by].is_alive() \
				or w.today - w.store.captives[person].since > 1095:
			w.store.captives.erase(person)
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
	w.store.blessed.erase(war.id)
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
		Standing.shift(w, a.id, 10)
		Standing.shift(w, d.id, -10)
		Mind.remember(w, d.id, a.id, "Took what was mine", -40, 20)
		w.note("%s wins the war for %s." % [w.full_name(a.id), title.name])
	elif winner == "def":
		var paid := maxi(0, a.gold / 2)
		a.gold -= paid
		d.gold += paid
		a.prestige -= 150
		d.prestige += 150
		Standing.shift(w, a.id, -8)
		Standing.shift(w, d.id, 6)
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
	for t: Title in lands:
		if t.province != 0:
			Land.conquered(w, t)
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
	var keep: bool = heir != 0 and armies_of(w, heir).is_empty()
	for army: Dictionary in armies_of(w, dead):
		if keep:
			army.owner = heir
			army.commander = heir
		else:
			remove_army(w, army)

static func finish_quietly(w: World, war: Dictionary) -> void:
	w.store.wars.erase(war.id)
	for province: int in w.store.occupied:
		w.store.occupied[province].erase(war.id)
