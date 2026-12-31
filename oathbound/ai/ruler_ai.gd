class_name RulerAI
extends RefCounted
## Every computer ruler thinks once a quarter and leads armies monthly, each on their own day.
## It only uses Commands.
## score = gain * ambition - risk * caution + relationship + noise

func act(w: World) -> void:
	for id: int in Realm.rulers(w).duplicate():
		if id == w.player or not w.characters[id].is_alive() or (w.today + id) % 30 != 0:
			continue
		if not War.of(w, id).is_empty():
			_campaign(w, id)
		elif not War.army_of(w, id).is_empty():
			w.apply(Act.Disband.new(id))
		if (w.today + id) % 90 == 0 and w.age(w.characters[id]) >= w.config.adult_age:
			_think(w, id)

func _think(w: World, id: int) -> void:
	var c: Character = w.characters[id]
	var t := Realm.primary(w, id)
	if t == null:
		return
	_offices(w, id)
	w.apply(Deeds.TakePerk.new(id))
	if Economy.report(w, id).net > 0:
		if c.gold > 2500:
			for county in Realm.domain(w, id):
				var kinds: Array = w.config.economy.buildings.keys()
				if w.apply(Act.Build.new(id, county.id, kinds[w.rng.below("ai", kinds.size())])) == "":
					break
		if c.gold > 4000 and w.rng.chance("ai", 1, 3):
			w.apply(Act.Hire.new(id, ["footmen", "archers", "horsemen", "spearmen"][w.rng.below("ai", 4)]))
	if c.stress > 120:
		w.apply(Deeds.Activity.new(id, ["feast", "hunt", "pilgrimage"][w.rng.below("ai", 3)]))
	for legacy: String in w.config.legacy.legacies:
		w.apply(Deeds.BuyLegacy.new(id, legacy))
	for v: int in Realm.vassals(w, id):
		if Opinion.total(w, v, id) < -20 and c.gold > 600:
			w.apply(Deeds.Gift.new(id, v))
			break
	_plot(w, id)
	if War.of(w, id).is_empty() and c.gold >= 0:
		_consider_war(w, id)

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
			if score > best_score:
				best = other
				best_score = score
		if best != 0:
			w.apply(Deeds.Appoint.new(id, seat, best))
	if w.characters[id].gold > 1500 and Court.position(w, id, "physician") == 0:
		for other: int in Court.courtiers(w, id):
			if w.apply(Deeds.Appoint.new(id, "physician", other, true)) == "":
				break

func _plot(w: World, id: int) -> void:
	var c: Character = w.characters[id]
	for secret: Dictionary in Intrigue.known_by(w, id):
		if secret.owner != id and w.apply(Deeds.Blackmail.new(id, secret.id)) == "":
			return
	if w.store.schemes.has(id) or not w.rng.chance("ai", 1, 6):
		return
	var lord := Realm.liege_of(w, id)
	if lord != 0 and Opinion.total(w, id, lord) < -40 and c.skills.intrigue >= 10:
		w.apply(Deeds.StartScheme.new(id, "murder", lord))
	elif lord != 0:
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

func _consider_war(w: World, id: int) -> void:
	var c: Character = w.characters[id]
	var ambition := 130 if c.traits.has("bold") else 100
	var caution := 140 if c.traits.has("cautious") else 100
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
		if score > best_score:
			best_score = score
			best = target
			w.store.ai_notes[id] = {"what": "war for " + title.name, "gain": gain, "ambition": ambition,
				"risk": risk, "caution": caution, "relationship": relationship, "noise": noise, "score": score}
	if not best.is_empty() and best_score >= 25:
		w.apply(Act.DeclareWar.new(id, best[0], best[1]))

func _campaign(w: World, id: int) -> void:
	var war: Dictionary = War.of(w, id)[0]
	var score: int = war.score if War.side(war, id) == "att" else -war.score
	if (id == war.attacker or id == war.defender) and w.today - war.started > 360 and score < 25:
		if w.apply(Act.OfferPeace.new(id, war.id)) == "" :
			return
	if War.army_of(w, id).is_empty():
		if Economy.levies(w, id).total > 200:
			w.apply(Act.RaiseArmy.new(id))
		return
	var army := War.army_of(w, id)
	if not army.path.is_empty():
		return
	if army.siege > 0:
		return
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
