class_name Events
extends RefCounted
## Data-driven events. Content can only name the conditions and effects listed here; nothing is evaluated.

const CHANCE := 5  # one in this many months for each ruler
const TIMELY := ["hungry", "rising", "plague", "low_order", "harsh_tax", "excommunicated", "captor"]

static func meets(w: World, id: int, conditions: Array) -> bool:
	var c: Character = w.characters[id]
	for pair: Array in conditions:
		var ok := false
		match pair[0]:
			"married": ok = c.spouse != 0
			"at_war": ok = not War.of(w, id).is_empty()
			"has_children": ok = c.children.any(func(k: int) -> bool: return w.characters[k].is_alive())
			"has_young": ok = c.children.any(func(k: int) -> bool:
				return w.characters[k].is_alive() and w.age(w.characters[k]) < 12)
			"has_vassals": ok = not Realm.vassals(w, id).is_empty()
			"has_liege": ok = Realm.liege_of(w, id) != 0
			"has_court": ok = not Court.courtiers(w, id).is_empty()
			"in_debt": ok = c.gold < 0
			"rich": ok = c.gold > 4000
			"stressed": ok = c.stress >= 150
			"ill": ok = c.ill
			"female": ok = c.sex == "f"
			"male": ok = c.sex == "m"
			"min_age": ok = w.age(c) >= int(pair[1])
			"max_age": ok = w.age(c) <= int(pair[1])
			"trait": ok = c.traits.has(pair[1])
			"hungry": ok = Realm.domain(w, id).any(func(t: Title) -> bool: return t.food < 4)
			"rising": ok = Realm.domain(w, id).any(func(t: Title) -> bool: return w.store.risings.has(t.id))
			"plague": ok = Realm.domain(w, id).any(func(t: Title) -> bool: return t.plague > 0)
			"low_order": ok = Realm.domain(w, id).any(func(t: Title) -> bool: return t.order < 50)
			"prosperous": ok = Realm.domain(w, id).any(func(t: Title) -> bool: return t.order >= 70 and t.food >= 10)
			"harsh_tax": ok = Land.policy(w, id) == "harsh"
			"excommunicated": ok = Estates.excommunicated(w, id)
			"captor": ok = w.store.captives.values().any(func(h: Dictionary) -> bool: return h.by == id)
			"has_rival": ok = Mind.bonds_of(w, id).any(func(p: Array) -> bool: return p[1] != "friend")
			"has_friend": ok = Mind.bonds_of(w, id).any(func(p: Array) -> bool: return p[1] == "friend")
		if not ok:
			return false
	return true

## A random event from a pool that fits this person, or -1.
static func pick(w: World, id: int, pool: String) -> int:
	var seen: Array = w.store.cooldowns.get(id, [])
	var fits: Array = []
	for e: Dictionary in w.config.events:
		if e.pool == pool and not seen.has(int(e.id)) and meets(w, id, e.when):
			fits.append(int(e.id))
			# Events about what is happening now come up more often than idle ones.
			if e.when.any(func(p: Array) -> bool: return p[0] in TIMELY):
				fits.append(int(e.id))
				fits.append(int(e.id))
	if fits.is_empty():
		return -1
	var chosen: int = fits[w.rng.below("events", fits.size())]
	seen.append(chosen)
	if seen.size() > 40:
		seen.pop_front()
	w.store.cooldowns[id] = seen
	return chosen

## Puts a question to a ruler. The player sees it; others answer at once.
static func ask(w: World, ruler: int, question: Dictionary) -> void:
	question.id = w.new_id()
	question.ruler = ruler
	w.store.pending.append(question)
	if ruler != w.player:
		answer(w, question.id, ai_choice(w, question))

static func ai_choice(w: World, q: Dictionary) -> int:
	var c: Character = w.characters[q.ruler]
	if q.kind == "ultimatum":
		var proud := c.traits.has("bold")
		return 0 if q.power > (170 if proud else 120) else 1
	var best := 0
	var best_score := -1000000
	var options: Array = w.config.events[q.event].options
	for i in options.size():
		var score: int = w.rng.below("events", 60)
		for e: Array in options[i].effects:
			match e[0]:
				"gold": score += int(e[1]) / (2 if c.gold < 1000 else 5)
				"prestige", "piety": score += int(e[1]) / 3
				"stress": score -= int(e[1]) * (2 if c.stress > 150 else 1)
				"health": score += int(e[1])
				"opinion_vassals": score += int(e[1]) * 3
				"skill", "artifact": score += 30
				"secret": score -= 80
				"order", "nobles", "church", "towns": score += int(e[1]) * 3
				"food": score += int(e[1]) * 12
				"legitimacy": score += int(e[1]) * 5
		if score > best_score:
			best_score = score
			best = i
	return best

static func answer(w: World, question_id: int, choice: int) -> void:
	for q: Dictionary in w.store.pending:
		if q.id == question_id:
			w.store.pending.erase(q)
			if q.kind == "ultimatum":
				Politics.answer(w, q.ruler, q, choice == 0)
			else:
				apply(w, q.ruler, w.config.events[q.event].options[choice].effects)
			return

static func apply(w: World, id: int, effects: Array) -> void:
	var c: Character = w.characters[id]
	for e: Array in effects:
		match e[0]:
			"gold": c.gold += int(e[1])
			"prestige": c.prestige += int(e[1])
			"piety": c.piety += int(e[1])
			"stress": Legacy.add_stress(w, id, int(e[1]))
			"health": c.health = clampi(c.health + int(e[1]), 100, 2000)
			"renown":
				if c.dynasty != 0:
					Legacy.house(w, c.dynasty).renown += int(e[1])
			"opinion_vassals":
				for v: int in Realm.vassals(w, id):
					Opinion.modify(w, v, id, "Recent dealings", int(e[1]), 1080)
			"opinion_spouse":
				if c.spouse != 0:
					Opinion.modify(w, c.spouse, id, "Home life", int(e[1]), 1080)
			"opinion_court":
				for other: int in Court.courtiers(w, id):
					Opinion.modify(w, other, id, "Life at court", int(e[1]), 1080)
			"skill":
				if w.rng.chance("events", 1, 3):
					c.skills[e[1]] += 1
			"secret": Intrigue.add_secret(w, id, e[1])
			"order":
				for t: Title in Realm.domain(w, id):
					t.order = clampi(t.order + int(e[1]), 0, 100)
			"food":
				for t: Title in Realm.domain(w, id):
					t.food = clampi(t.food + int(e[1]), 0, Land.MAX_FOOD)
			"legitimacy": Standing.shift(w, id, int(e[1]))
			"nobles", "church", "towns": Estates.change(w, id, e[0], int(e[1]))
			"next":
				w.store.followups.append({"ruler": id, "title": e[1], "when": w.today + 60 + w.rng.below("events", 240)})
			"artifact": Legacy.add_artifact(w, id)
			"courtier":
				var guest := Life.newcomer(w, "m" if w.rng.chance("events", 1, 2) else "f", 16 + w.rng.below("events", 20), 0, c.culture, c.faith)
				guest.court = id
				if not w.store.court.has(id):
					w.store.court[id] = []
				w.store.court[id].append(guest.id)

## Matters that come back months after a choice.
static func _follow(w: World) -> void:
	for f: Dictionary in w.store.followups.duplicate():
		if f.when > w.today:
			continue
		w.store.followups.erase(f)
		if not w.characters[f.ruler].is_alive() or Realm.primary(w, f.ruler) == null:
			continue
		for e: Dictionary in w.config.events:
			if e.title == f.title:
				ask(w, f.ruler, {"kind": "event", "event": int(e.id)})
				break

static func monthly(w: World) -> void:
	_follow(w)
	# Full events are for the player and a few others each month, to keep the simulation quick.
	for ruler in Realm.rulers(w):
		if (ruler == w.player or (ruler + Calendar.ymd(w.today)[1]) % 6 == 0) and w.rng.chance("events", 1, CHANCE if ruler == w.player else 3):
			var chosen := pick(w, ruler, "monthly")
			if chosen >= 0:
				ask(w, ruler, {"kind": "event", "event": chosen})
