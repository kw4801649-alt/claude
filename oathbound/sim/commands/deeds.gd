class_name Deeds
extends RefCounted
## Commands for court, diplomacy, plots, faith and life.

static func _alive(w: World, id: int) -> bool:
	return w.characters.has(id) and w.characters[id].is_alive()

class Appoint extends Command:
	var actor: int
	var seat: String
	var person: int
	var post: bool
	func _init(by: int, name: String, who: int, is_position: bool = false) -> void:
		actor = by
		seat = name
		person = who
		post = is_position
	func validate(w: World) -> String:
		var known: Dictionary = w.config.court.positions if post else w.config.court.seats
		if Realm.primary(w, actor) == null or not known.has(seat):
			return "no such office"
		if person != 0 and not Court.candidates(w, actor).has(person):
			return "they are not at your court"
		return ""
	func execute(w: World) -> void:
		var table: Dictionary = w.store.positions if post else w.store.council
		if not table.has(actor):
			table[actor] = {}
		for other: String in table[actor].keys():
			if table[actor][other] == person:
				table[actor].erase(other)
		if person == 0:
			table[actor].erase(seat)
		else:
			table[actor][seat] = person

class SetObligation extends Command:
	var actor: int
	var vassal: int
	var level: String
	func _init(by: int, who: int, duty: String) -> void:
		actor = by
		vassal = who
		level = duty
	func validate(w: World) -> String:
		if not Realm.vassals(w, actor).has(vassal) or not level in ["light", "normal", "heavy"]:
			return "not your vassal"
		return ""
	func execute(w: World) -> void:
		w.store.obligations[vassal] = level

class Gift extends Command:
	const PRICE := 250
	var actor: int
	var other: int
	func _init(by: int, to: int) -> void:
		actor = by
		other = to
	func validate(w: World) -> String:
		if not Deeds._alive(w, other) or actor == other:
			return "no such person"
		if w.characters[actor].gold < PRICE:
			return "not enough gold"
		return ""
	func execute(w: World) -> void:
		w.characters[actor].gold -= PRICE
		w.characters[other].gold += PRICE
		var value := 20
		if w.characters[actor].perks.has("diplomacy_2"):
			value += 15
		if Beliefs.has_tenet(w, w.characters[actor].faith, "charity"):
			value += 8
		Opinion.modify(w, other, actor, "Gift", value, 1800)

class Alliance extends Command:
	var actor: int
	var other: int
	func _init(by: int, with: int) -> void:
		actor = by
		other = with
	func validate(w: World) -> String:
		if not Deeds._alive(w, other) or actor == other or Realm.primary(w, other) == null:
			return "they rule nothing"
		if Politics.allied(w, actor, other):
			return "already allies"
		if not War.between(w, actor, other).is_empty():
			return "you are at war"
		if not Politics.marriage_tie(w, actor, other):
			return "needs a marriage between your families"
		if Opinion.total(w, other, actor) < -10:
			return "they think too little of you"
		return ""
	func execute(w: World) -> void:
		w.store.allies[War.key(actor, other)] = true
		w.note("%s and %s swear alliance." % [w.full_name(actor), w.full_name(other)])

class TakeHostage extends Command:
	var actor: int
	var vassal: int
	func _init(by: int, who: int) -> void:
		actor = by
		vassal = who
	func validate(w: World) -> String:
		if not Realm.vassals(w, actor).has(vassal):
			return "not your vassal"
		if w.store.hostages.has(vassal):
			return "you already hold one"
		if _child(w) == 0:
			return "they have no child to send"
		return ""
	func execute(w: World) -> void:
		var child := _child(w)
		w.store.hostages[vassal] = child
		Opinion.modify(w, vassal, actor, "Holds my child", -20, 3650)
		w.note("%s sends %s to %s as a hostage." % [w.full_name(vassal), w.full_name(child), w.full_name(actor)])
	func _child(w: World) -> int:
		for id: int in w.characters[vassal].children:
			if w.characters[id].is_alive() and not w.characters[id].landed and w.age(w.characters[id]) < 16:
				return id
		return 0

class StartScheme extends Command:
	var actor: int
	var kind: String
	var target: int
	var title: int
	func _init(by: int, what: String, at: int, county: int = 0) -> void:
		actor = by
		kind = what
		target = at
		title = county
	func validate(w: World) -> String:
		if not w.config.intrigue.schemes.has(kind) or not Deeds._alive(w, target) or target == actor:
			return "no such plot"
		if w.store.schemes.has(actor):
			return "you are already scheming"
		if w.age(w.characters[actor]) < w.config.adult_age:
			return "too young to scheme"
		if kind == "seduce" and (w.age(w.characters[target]) < w.config.adult_age or Kinship.close(w, actor, target)
				or w.characters[target].sex == w.characters[actor].sex):
			return "not possible"
		if kind == "fabricate":
			if not w.titles.has(title) or w.titles[title].tier != Title.COUNTY or w.titles[title].holder != target:
				return "name one of their counties"
		return ""
	func execute(w: World) -> void:
		var agents: Array = []
		for id: int in Court.candidates(w, actor):
			if agents.size() < 2 and id != target and w.characters[id].skills.intrigue >= 9 \
					and Opinion.total(w, id, actor) >= 0:
				agents.append(id)
		w.store.schemes[actor] = {"owner": actor, "kind": kind, "target": target, "title": title,
			"progress": 0, "agents": agents}

class StopScheme extends Command:
	var actor: int
	func _init(by: int) -> void:
		actor = by
	func validate(w: World) -> String:
		return "" if w.store.schemes.has(actor) else "you have no plot"
	func execute(w: World) -> void:
		w.store.schemes.erase(actor)

class Expose extends Command:
	var actor: int
	var secret: int
	func _init(by: int, which: int) -> void:
		actor = by
		secret = which
	func validate(w: World) -> String:
		if not w.store.secrets.has(secret) or w.store.secrets[secret].exposed or not w.store.secrets[secret].known.has(actor):
			return "you do not know that"
		return ""
	func execute(w: World) -> void:
		Intrigue.expose(w, w.store.secrets[secret])

class Blackmail extends Command:
	var actor: int
	var secret: int
	func _init(by: int, which: int) -> void:
		actor = by
		secret = which
	func validate(w: World) -> String:
		if not w.store.secrets.has(secret) or w.store.secrets[secret].exposed or not w.store.secrets[secret].known.has(actor):
			return "you do not know that"
		if Intrigue.has_hook(w, actor, w.store.secrets[secret].owner):
			return "you already have a hold on them"
		return ""
	func execute(w: World) -> void:
		var who: int = w.store.secrets[secret].owner
		Intrigue.add_hook(w, actor, who, 7300 if w.characters[actor].perks.has("intrigue_3") else 3650)
		Opinion.modify(w, who, actor, "Blackmail", -25, 3650)

class CallInHook extends Command:
	var actor: int
	var target: int
	func _init(by: int, whom: int) -> void:
		actor = by
		target = whom
	func validate(w: World) -> String:
		return "" if Intrigue.has_hook(w, actor, target) and Deeds._alive(w, target) and w.characters[target].gold >= 200 \
			else "you have no hold, or they have nothing to give"
	func execute(w: World) -> void:
		var taken: int = w.characters[target].gold / 2
		w.characters[target].gold -= taken
		w.characters[actor].gold += taken
		w.store.hooks.erase("%d:%d" % [actor, target])

class SetFocus extends Command:
	var actor: int
	var focus: String
	func _init(by: int, what: String) -> void:
		actor = by
		focus = what
	func validate(w: World) -> String:
		return "" if Character.SKILLS.has(focus) and w.characters[actor].focus != focus else "no change"
	func execute(w: World) -> void:
		w.characters[actor].focus = focus

class TakePerk extends Command:
	var actor: int
	func _init(by: int) -> void:
		actor = by
	func validate(w: World) -> String:
		var c: Character = w.characters[actor]
		if Legacy.next_perk(w, c) == "":
			return "nothing left to learn here"
		return "" if c.xp >= Legacy.perk_cost(w, c) else "not enough experience yet"
	func execute(w: World) -> void:
		Legacy.take_perk(w, w.characters[actor])

class Activity extends Command:
	var actor: int
	var kind: String
	func _init(by: int, what: String) -> void:
		actor = by
		kind = what
	func validate(w: World) -> String:
		if not w.config.legacy.activities.has(kind):
			return "no such thing"
		if w.characters[actor].gold < w.config.legacy.activities[kind].cost:
			return "not enough gold"
		if w.store.get("rest", {}).get("%d:%s" % [actor, kind], 0) > w.today:
			return "too soon"
		if not War.of(w, actor).is_empty() and kind == "pilgrimage":
			return "not while at war"
		return ""
	func execute(w: World) -> void:
		var spec: Dictionary = w.config.legacy.activities[kind]
		var c: Character = w.characters[actor]
		c.gold -= spec.cost
		if not w.store.has("rest"):
			w.store.rest = {}
		w.store.rest["%d:%s" % [actor, kind]] = w.today + spec.cooldown
		Legacy.add_stress(w, actor, spec.stress)
		if kind == "feast":
			for v: int in Realm.vassals(w, actor):
				Opinion.modify(w, v, actor, "Feasted", 15, 720)
			c.prestige += 100
		elif kind == "pilgrimage":
			c.piety += 300 if Beliefs.has_tenet(w, c.faith, "pilgrimage") else 180
		w.note("%s: %s." % [w.full_name(actor), spec.name.to_lower()])
		var chosen := Events.pick(w, actor, kind)
		if chosen >= 0:
			Events.ask(w, actor, {"kind": "event", "event": chosen})

class Commission extends Command:
	const PRICE := 800
	var actor: int
	func _init(by: int) -> void:
		actor = by
	func validate(w: World) -> String:
		return "" if w.characters[actor].gold >= PRICE else "not enough gold"
	func execute(w: World) -> void:
		w.characters[actor].gold -= PRICE
		var a := Legacy.add_artifact(w, actor)
		w.note("%s has %s made." % [w.full_name(actor), a.name])

class BuyLegacy extends Command:
	var actor: int
	var legacy: String
	func _init(by: int, what: String) -> void:
		actor = by
		legacy = what
	func validate(w: World) -> String:
		var c: Character = w.characters[actor]
		if c.dynasty == 0 or not w.config.legacy.legacies.has(legacy) or Legacy.has(w, c.dynasty, legacy):
			return "not available"
		return "" if Legacy.house(w, c.dynasty).renown >= w.config.legacy.legacies[legacy].cost else "not enough renown"
	func execute(w: World) -> void:
		var record := Legacy.house(w, w.characters[actor].dynasty)
		record.renown -= w.config.legacy.legacies[legacy].cost
		record.legacies.append(legacy)

class Convert extends Command:
	var actor: int
	var faith: String
	func _init(by: int, to: String) -> void:
		actor = by
		faith = to
	func validate(w: World) -> String:
		if not (w.config.beliefs.faiths.has(faith) or w.store.faiths.has(faith)) or w.characters[actor].faith == faith:
			return "no change"
		return "" if w.characters[actor].piety >= 500 else "needs 50 piety"
	func execute(w: World) -> void:
		var c: Character = w.characters[actor]
		c.piety -= 500
		c.faith = faith
		for id: int in c.children:
			if w.age(w.characters[id]) < w.config.adult_age:
				w.characters[id].faith = faith
		for v: int in Realm.vassals(w, actor):
			if w.characters[v].faith != faith:
				Opinion.modify(w, v, actor, "Forsook the faith", -20, 3650)
		w.note("%s takes up the %s faith." % [w.full_name(actor), faith])

class FoundFaith extends Command:
	const PIETY := 1500
	var actor: int
	var name: String
	var tenets: Array
	func _init(by: int, faith_name: String, chosen: Array) -> void:
		actor = by
		name = faith_name
		tenets = chosen
	func validate(w: World) -> String:
		if name.length() < 3 or w.config.beliefs.faiths.has(name) or w.store.faiths.has(name):
			return "choose a new name"
		if tenets.size() != 3 or not tenets.all(func(t: String) -> bool: return w.config.beliefs.tenets.has(t)) \
				or tenets[0] == tenets[1] or tenets[1] == tenets[2] or tenets[0] == tenets[2]:
			return "choose three different tenets"
		var t := Realm.primary(w, actor)
		if t == null or t.tier < Title.DUCHY:
			return "only a great lord could lead a reform"
		return "" if w.characters[actor].piety >= PIETY else "needs 150 piety"
	func execute(w: World) -> void:
		var c: Character = w.characters[actor]
		c.piety -= PIETY
		w.store.faiths[name] = {"head": w.full_name(actor), "tenets": tenets.duplicate(), "from": c.faith}
		c.faith = name
		for id: int in c.children:
			w.characters[id].faith = name
		w.note("%s proclaims the %s faith." % [w.full_name(actor), name])

## A ruler of another people adopts a blend of their ways and their subjects'.
class Hybridise extends Command:
	var actor: int
	func _init(by: int) -> void:
		actor = by
	func other(w: World) -> String:
		var counts: Dictionary = {}
		for t: Title in Realm.counties(w, actor):
			var name := Beliefs.county_culture(w, t.province)
			counts[name] = counts.get(name, 0) + 1
		var best := ""
		for name: String in counts:
			if name != w.characters[actor].culture and (best == "" or counts[name] > counts[best]):
				best = name
		return best if best != "" and counts[best] >= 5 else ""
	func validate(w: World) -> String:
		if other(w) == "" or w.characters[actor].culture.contains("-"):
			return "needs five counties of another people"
		return "" if w.characters[actor].prestige >= 1000 else "needs 100 prestige"
	func execute(w: World) -> void:
		var c: Character = w.characters[actor]
		var mine := c.culture
		var theirs := other(w)
		var name := "%s-%s" % [mine, theirs]
		var record := Beliefs.culture(w, name)
		record.parents = [mine, theirs]
		for parent: String in [mine, theirs]:
			for id: String in Beliefs.culture(w, parent).innovations:
				if not record.innovations.has(id):
					record.innovations.append(id)
		c.prestige -= 1000
		c.culture = name
		for id: int in c.children:
			w.characters[id].culture = name
		for t in Realm.domain(w, actor):
			w.store.county_culture[t.province] = name
		w.note("A new people, the %s, take shape under %s." % [name, w.full_name(actor)])

class Answer extends Command:
	var actor: int
	var question: int
	var choice: int
	func _init(by: int, which: int, option: int) -> void:
		actor = by
		question = which
		choice = option
	func validate(w: World) -> String:
		return "" if choice in [0, 1] and w.store.pending.any(func(q: Dictionary) -> bool:
			return q.id == question and q.ruler == actor) else "nothing to answer"
	func execute(w: World) -> void:
		Events.answer(w, question, choice)

## A great ambition: once per ruling house.
class Decide extends Command:
	var actor: int
	var id: String
	func _init(by: int, decision: String) -> void:
		actor = by
		id = decision
	func entry(w: World) -> Dictionary:
		for d: Dictionary in w.config.decisions:
			if d.id == id:
				return d
		return {}
	func key(w: World) -> String:
		var house: int = w.characters[actor].dynasty
		return "%s/%d" % [id, house if house != 0 else -actor]
	func validate(w: World) -> String:
		var d := entry(w)
		if d.is_empty() or Realm.primary(w, actor) == null:
			return "only a ruler can do this"
		if w.store.get("decided", {}).has(key(w)):
			return "your house has done this"
		var held: Dictionary = {}
		for t: Title in Realm.counties(w, actor):
			held[t.id] = true
			held[t.name] = true
		for place: String in d.get("hold", []):
			if not held.has("County of " + place):
				return "you do not hold " + place
		if d.has("realm"):
			for title: Title in w.titles.values():
				if title.name == d.realm:
					var missing: int = Realm.index(w).under.get(title.id, []).filter(
						func(t: Title) -> bool: return not held.has(t.id)).size()
					if missing > 0:
						return "%d counties still to win" % missing
		if w.characters[actor].gold < d.get("cost", 0):
			return "not enough gold"
		return ""
	func execute(w: World) -> void:
		var d := entry(w)
		var c: Character = w.characters[actor]
		c.gold += d.get("gold", 0) - d.get("cost", 0)
		c.prestige += d.get("prestige", 0)
		c.piety += d.get("piety", 0)
		if c.dynasty != 0:
			Legacy.house(w, c.dynasty).renown += d.get("renown", 0)
		if not w.store.has("decided"):
			w.store.decided = {}
		w.store.decided[key(w)] = w.today
		w.note("%s: %s." % [w.full_name(actor), d.name])

## A great lord says what their people should learn next.
class Pursue extends Command:
	var actor: int
	var what: String
	func _init(by: int, innovation: String) -> void:
		actor = by
		what = innovation
	func validate(w: World) -> String:
		var culture: String = w.characters[actor].culture
		if not w.config.beliefs.innovations.has(what):
			return "no such thing"
		if not Beliefs.can_steer(w, actor):
			return "only a duke or king can set this"
		if Beliefs.culture(w, culture).innovations.has(what):
			return "already known"
		return "" if Beliefs.ready(w, culture, what) else "first learn %s" % w.config.beliefs.innovations[w.config.beliefs.innovations[what].needs].name.to_lower()
	func execute(w: World) -> void:
		Beliefs.culture(w, w.characters[actor].culture)["focus"] = what
