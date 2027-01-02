class_name RulerAI
extends RefCounted
## Every computer ruler thinks once a quarter and leads armies every few weeks, each on their own day.
## It only uses Commands. What it does follows from temper and from what the ruler wants.
## score for war = gain * ambition - risk * caution + relationship + noise

func act(w: World) -> void:
	for id: int in Realm.rulers(w).duplicate():
		if id == w.player or not w.characters[id].is_alive():
			continue
		var fighting: bool = (w.today + id) % 10 == 0
		if not fighting and (w.today + id) % 90 != 0:
			continue
		if not War.of(w, id).is_empty():
			if fighting:
				_campaign(w, id)
		elif not War.army_of(w, id).is_empty() and fighting:
			w.apply(Act.Disband.new(id))
		if (w.today + id) % 90 == 0 and w.age(w.characters[id]) >= w.config.adult_age:
			_think(w, id)

func _think(w: World, id: int) -> void:
	var c: Character = w.characters[id]
	if Realm.primary(w, id) == null:
		return
	var want: Dictionary = w.store.wants.get(id, {"kind": "safety", "target": 0})
	var report := Economy.report(w, id)
	_offices(w, id)
	w.apply(Deeds.TakePerk.new(id))
	_money(w, id, report, want)
	_counties(w, id)
	if report.net > 0:
		_build(w, id, want)
		_troops(w, id, want)
	if c.stress > 120:
		w.apply(Deeds.Activity.new(id, ["feast", "hunt", "pilgrimage"][w.rng.below("ai", 3)]))
	for legacy: String in w.config.legacy.legacies:
		w.apply(Deeds.BuyLegacy.new(id, legacy))
	for v: int in Realm.vassals(w, id):
		if Opinion.total(w, v, id) < -20 and c.gold > 600:
			w.apply(Deeds.Gift.new(id, v))
			break
	_govern(w, id)
	_company(w, id, want)
	_assembly(w, id)
	_diplomacy(w, id, want)
	_plot(w, id, want)
	if War.of(w, id).is_empty() and c.gold >= 0:
		_consider_war(w, id, want)

## One evening with someone who matters, and favours called in when they are needed.
func _company(w: World, id: int, want: Dictionary) -> void:
	var c: Character = w.characters[id]
	var circle: Array = Realm.vassals(w, id).duplicate()
	if Realm.liege_of(w, id) != 0:
		circle.append(Realm.liege_of(w, id))
	circle.append_array(Court.courtiers(w, id).slice(0, 4))
	if not circle.is_empty() and w.rng.chance("ai", 1, 2):
		var other: int = circle[w.rng.below("ai", circle.size())]
		var kind := "flatter"
		if Opinion.total(w, id, other) <= -30 and Mind.temper(c, "boldness") > 0:
			kind = "insult"
		elif w.age(c) < 28 and c.gold > 800 and w.rng.chance("ai", 1, 4) and Ties.lesson(w, id, other) != "":
			kind = "mentor"
		elif c.stress > 100:
			kind = "confide"
		elif c.gold > 1500:
			kind = "feast"
		elif c.spouse == 0 or c.traits.has("lustful"):
			kind = "court"
		else:
			kind = ["flatter", "counsel"][w.rng.below("ai", 2)]
		w.apply(Deal.Spend.new(id, other, kind))
	for other: int in circle:
		if Ties.owed(w, other, id) > 0:
			if c.gold < 0:
				w.apply(Deal.CallFavour.new(id, other, "silver"))
			elif want.kind == "glory" or not War.of(w, id).is_empty():
				w.apply(Deal.CallFavour.new(id, other, "arms"))

## Ask the assembly for money or men when war calls, after working on the waverers.
func _assembly(w: World, id: int) -> void:
	if War.of(w, id).is_empty() or not Assembly.sits(w, id):
		return
	var c: Character = w.characters[id]
	var motion := "aid" if c.gold < 1000 else "muster"
	var ask := Deal.Propose.new(id, motion)
	if ask.validate(w) != "":
		return
	var count := Assembly.tally(w, id, motion)
	if not count.passes:
		for v: int in Assembly.voters(w, id):
			if Assembly.lean(w, v, id, motion) < 0 and c.gold > 600:
				w.apply(Deal.Lobby.new(id, v, "silver"))
		count = Assembly.tally(w, id, motion)
	if count.passes:
		w.apply(ask)

## Taxes follow the purse and the temper; debt is covered by lenders.
func _money(w: World, id: int, report: Dictionary, want: Dictionary) -> void:
	var c: Character = w.characters[id]
	var restless := Realm.domain(w, id).any(func(t: Title) -> bool: return t.order < 40)
	var level := "fair"
	if (report.net < 0 or c.gold < 0 or want.kind == "wealth" or Mind.temper(c, "greed") > 0) and not restless:
		level = "harsh"
	elif restless or (Mind.temper(c, "mercy") > 0 and c.gold > 2000):
		level = "light"
	w.apply(Act.SetTax.new(id, level))
	if c.gold < -200:
		w.apply(Act.Borrow.new(id, mini(5000, maxi(100, -c.gold + 300))))
	if c.gold < 100:
		w.apply(Campaign.DismissCompany.new(id))

func _counties(w: World, id: int) -> void:
	for t: Title in Realm.domain(w, id):
		if t.food < 3 or t.order < 30:
			w.apply(Act.Relieve.new(id, t.id))
		if t.damage >= 20:
			w.apply(Act.Repair.new(id, t.id))
		var rich: int = w.characters[id].gold
		if t.order < 40 and rich > 1500:
			w.apply(Act.Fair.new(id, t.id))
		if rich > 6000 and w.rng.chance("ai", 1, 40):
			w.apply(Act.Settle.new(id, t.id))

## One work at a time, chosen for what the county lacks.
func _build(w: World, id: int, want: Dictionary) -> void:
	var c: Character = w.characters[id]
	if c.gold < 1800:
		return
	var lands := Realm.domain(w, id)
	if lands.is_empty():
		return
	var t: Title = lands[w.rng.below("ai", lands.size())]
	var order: Array = []
	# The truly rich raise something that will outlast them.
	if c.gold > 7000:
		order += ["cathedral", "citadel", "grand_harbour"]
	if t.people * 100 > Land.room(w, t) * 85:
		order += ["farm", "pasture", "mill"]
	if t.order < 55:
		order += ["church", "granary", "keep"]
	if want.kind == "safety":
		order += ["walls", "keep"]
	elif want.kind in ["glory", "claim", "revenge"]:
		order += ["barracks", "stables"]
	order += ["market", "port", "mill", "road", "quarry", "monastery", "farm", "walls"]
	for kind: String in order:
		if w.apply(Act.Build.new(id, t.id, kind)) == "":
			return

## Hired soldiers chosen against the likeliest enemy.
func _troops(w: World, id: int, want: Dictionary) -> void:
	var c: Character = w.characters[id]
	var spare: int = 2500 if want.kind in ["glory", "claim", "revenge"] else 5000
	if c.gold < spare or not w.rng.chance("ai", 1, 3):
		return
	var kind: String = ["footmen", "archers", "horsemen"][w.rng.below("ai", 3)]
	var foe: int = want.target if want.kind == "revenge" else w.titles[want.target].holder if want.kind == "claim" else 0
	if foe != 0 and w.store.arms.get(foe, {}).get("horsemen", 0) > 0:
		kind = "spearmen"
	if w.apply(Act.Hire.new(id, kind)) != "":
		w.apply(Act.Hire.new(id, "archers"))

## Privileges bought when an estate turns sour; the church placated.
func _govern(w: World, id: int) -> void:
	for key: String in Estates.PRIVILEGES:
		var estate: String = Estates.PRIVILEGES[key].estate
		if Estates.favour(w, id, estate) < 30:
			w.apply(Rule.Grant.new(id, key))
		elif Estates.favour(w, id, estate) > 75:
			if w.rng.chance("ai", 1, 8):
				w.apply(Rule.Revoke.new(id, key))
	w.apply(Rule.SeekPardon.new(id))
	var c: Character = w.characters[id]
	for person: int in w.store.captives.keys():
		var held: Dictionary = w.store.captives[person]
		if held.by == id and Mind.temper(c, "mercy") > 0:
			w.apply(Rule.Release.new(id, person))
		elif w.apply(Campaign.Ransom.new(id, person)) == "":
			break
	var culture: String = c.culture
	if Beliefs.can_steer(w, id) and Beliefs.culture(w, culture).get("focus", "") == "" and w.rng.chance("ai", 1, 8):
		var open: Array = w.config.beliefs.innovations.keys().filter(func(k: String) -> bool:
			return not Beliefs.culture(w, culture).innovations.has(k) and Beliefs.ready(w, culture, k))
		if not open.is_empty():
			w.apply(Deeds.Pursue.new(id, open[w.rng.below("ai", open.size())]))
	for child: int in c.children:
		if not w.store.guardians.has(child):
			var teachers := Court.courtiers(w, id)
			if not teachers.is_empty() and w.apply(Rule.Guardian.new(id, child, teachers[0])) == "":
				break

func _diplomacy(w: World, id: int, want: Dictionary) -> void:
	if not w.rng.chance("ai", 1, 4) or Realm.liege_of(w, id) != 0:
		return
	var near: Array = _neighbours(w, id)
	if near.is_empty():
		return
	var other: int = near[w.rng.below("ai", near.size())]
	if want.kind in ["safety", "wealth"]:
		if _might(w, id) > _might(w, other) * 3 and want.kind == "wealth":
			w.apply(Rule.DemandTribute.new(id, other))
		else:
			w.apply(Rule.Pact.new(id, other))
	if Politics.marriage_tie(w, id, other):
		w.apply(Deeds.Alliance.new(id, other))
	var enemy: bool = Mind.bond(w, id, other) in ["rival", "nemesis"]
	if enemy:
		w.apply(Rule.Denounce.new(id, other))
	# Markets close against enemies and open again when the quarrel is forgotten.
	if enemy != Market.embargoed(w, id, other):
		w.apply(Deal.Embargo.new(id, other))
	# The faithless and the hungry for a crown will break their word.
	if want.kind == "claim" and w.titles[want.target].holder == other and Mind.temper(w.characters[id], "honour") < 0:
		w.apply(Deal.BreakPact.new(id, other))

func _neighbours(w: World, id: int) -> Array:
	var out: Dictionary = {}
	for county: Title in Realm.counties(w, id):
		for n: int in w.provinces[county.province - 1].neighbours:
			var other := Realm.county(w, int(n))
			if other != null:
				var top := Realm.top_liege(w, other.holder)
				if top != id:
					out[top] = true
		if out.size() > 6:
			break
	return out.keys()

func _offices(w: World, id: int) -> void:
	for seat: String in w.config.court.seats:
		if Court.seat(w, id, seat) != 0:
			continue
		var skill: String = w.config.court.seats[seat]
		var best := 0
		var best_score := 0
		for other: int in Court.candidates(w, id):
			if Court.has_seat(w, id, other):
				continue
			var score: int = w.characters[other].skills[skill] + (6 if Court.expects_seat(w, id, other) else 0)
			if Mind.bond(w, id, other) == "friend":
				score += 4
			elif Mind.bond(w, id, other) != "":
				score -= 8
			if score > best_score:
				best = other
				best_score = score
		if best != 0:
			w.apply(Deeds.Appoint.new(id, seat, best))
	if w.characters[id].gold > 1500 and Court.position(w, id, "physician") == 0:
		for other: int in Court.courtiers(w, id):
			if w.apply(Deeds.Appoint.new(id, "physician", other, true)) == "":
				break

func _plot(w: World, id: int, want: Dictionary) -> void:
	var c: Character = w.characters[id]
	for secret: Dictionary in Intrigue.known_by(w, id):
		if secret.owner != id and w.apply(Deeds.Blackmail.new(id, secret.id)) == "":
			return
	if w.store.schemes.has(id) or not w.rng.chance("ai", 1, 5):
		return
	var lord := Realm.liege_of(w, id)
	var wicked := Mind.temper(c, "honour") < 0 or Mind.temper(c, "mercy") < 0
	if want.kind == "revenge" and wicked and c.skills.intrigue >= 8:
		w.apply(Deeds.StartScheme.new(id, "murder", want.target))
	elif want.kind == "claim" and w.titles[want.target].holder != id and w.rng.chance("ai", 1, 2):
		w.apply(Deeds.StartScheme.new(id, "uncover", w.titles[want.target].holder))
	elif lord != 0 and want.kind != "freedom":
		w.apply(Deeds.StartScheme.new(id, "sway", lord))
	else:
		var vassals: Array = Realm.vassals(w, id)
		if not vassals.is_empty():
			var v: int = vassals[w.rng.below("ai", vassals.size())]
			w.apply(Deeds.StartScheme.new(id, "sway" if w.rng.chance("ai", 2, 3) else "uncover", v))

func _might(w: World, id: int) -> int:
	var total: int = Economy.levies(w, id).total
	var arms: Dictionary = w.store.arms.get(id, {})
	for kind: String in arms:
		var unit: Dictionary = w.config.economy.units[kind]
		total += arms[kind] * unit.men * unit.power
	return total

func _consider_war(w: World, id: int, want: Dictionary) -> void:
	var c: Character = w.characters[id]
	var ambition := 100 + Mind.temper(c, "boldness") * 15 - Mind.temper(c, "loyalty") * 5
	if want.kind in ["glory", "claim", "revenge"]:
		ambition += 15
	var caution := 100 - Mind.temper(c, "boldness") * 20
	var mine := _might(w, id)
	var targets: Array = []
	for claim: int in c.claims:
		targets.append([claim, "claim"])
	if w.rng.chance("ai", 1, 4):
		for county: Title in Realm.counties(w, id):
			for n: int in w.provinces[county.province - 1].neighbours:
				var other := Realm.county(w, int(n))
				if other != null:
					targets.append([other.id, "holy" if Beliefs.county_faith(w, int(n)) != c.faith else "conquest"])
			if targets.size() > 8:
				break
	var best: Array = []
	var best_score := 0
	# One enemy often holds several targets; weigh each enemy once.
	var weighed: Dictionary = {}
	for target: Array in targets:
		var title: Title = w.titles[target[0]]
		if War.objection(w, id, title, target[1]) != "":
			continue
		var foe := War.defender_for(w, id, title)
		var gain: int = War.target_counties(w, title).size() * 12 + 20
		if not weighed.has(foe):
			weighed[foe] = [_might(w, foe), Opinion.total(w, id, foe)]
		var risk: int = weighed[foe][0] * 100 / maxi(1, mine)
		var relationship: int = -weighed[foe][1] / 4
		var noise: int = w.rng.below("ai", 21)
		var score: int = gain * ambition / 100 - risk * caution / 200 + relationship + noise
		if not Realm.touches(w, id, War.target_counties(w, title)):
			score -= 25
		if c.gold < 500:
			score -= 10
		if score > best_score:
			best_score = score
			best = target
			w.store.ai_notes[id] = {"what": "war for " + title.name, "gain": gain, "ambition": ambition,
				"risk": risk, "caution": caution, "relationship": relationship, "noise": noise, "score": score}
	if not best.is_empty() and best_score >= 25:
		if c.gold > 4000:
			w.apply(Campaign.HireCompany.new(id))
		w.apply(Act.DeclareWar.new(id, best[0], best[1]))

func _campaign(w: World, id: int) -> void:
	var war: Dictionary = War.of(w, id)[0]
	var score: int = war.score if War.side(war, id) == "att" else -war.score
	var leader: bool = id == war.attacker or id == war.defender
	if leader:
		w.apply(Rule.Bless.new(id, war.id))
		for term: String in ["county", "renounce", "reparations", "gold"]:
			if score >= 60 and w.apply(Campaign.Terms.new(id, war.id, term)) == "":
				return
		if w.today - war.started > 360 and score < 25:
			if w.apply(Act.OfferPeace.new(id, war.id)) == "":
				return
	if War.army_of(w, id).is_empty():
		if Economy.levies(w, id).total > 200:
			w.apply(Act.RaiseArmy.new(id))
		return
	var army := War.army_of(w, id)
	if army.get("battle", 0) != 0:
		if army.morale < 45 and Mind.temper(w.characters[id], "boldness") < 0:
			w.apply(Campaign.Retreat.new(id, army.id))
		return
	if not army.path.is_empty():
		return
	# Hungry hosts go home to eat before anything else.
	if army.supply < 5:
		var home := Realm.capital(w, id)
		if home != null and home.province != army.at:
			w.apply(Act.MoveArmy.new(id, army.id, home.province))
			return
	if army.siege > 0:
		w.apply(Campaign.Storm.new(id, army.id))
		return
	w.apply(Campaign.Raid.new(id, army.id))
	var mine := War.strength(w, army)
	# A weaker enemy army in reach comes first, then the nearest county still to take.
	for other: Dictionary in w.store.armies.values():
		if not War.between(w, id, other.owner).is_empty() and War.strength(w, other) < mine:
			w.apply(Act.MoveArmy.new(id, army.id, other.at))
			return
	var goals: Array = War.target_counties(w, w.titles[war.title]) if War.side(war, id) == "att" \
		else Realm.counties(w, war.attacker) + War.target_counties(w, w.titles[war.title])
	var best := 0
	var distance := 1 << 30
	var here: Dictionary = w.provinces[army.at - 1]
	for county: Title in goals:
		if w.store.occupied.get(county.province, {}).get(war.id, War.side_of_county(w, war, county)) == War.side(war, id):
			continue
		var p: Dictionary = w.provinces[county.province - 1]
		var d := int(Vector2(p.x - here.x, p.y - here.y).length_squared())
		if d < distance:
			distance = d
			best = county.province
	if best != 0:
		w.apply(Act.MoveArmy.new(id, army.id, best))
