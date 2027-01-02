class_name Rule
extends RefCounted
## Commands for governing: privileges, justice, heirs, church and foreign dealings.

static func _alive(w: World, id: int) -> bool:
	return w.characters.has(id) and w.characters[id].is_alive()

class Grant extends Command:
	var actor: int
	var privilege: String
	func _init(by: int, what: String) -> void:
		actor = by
		privilege = what
	func validate(w: World) -> String:
		if Realm.primary(w, actor) == null or not Estates.PRIVILEGES.has(privilege):
			return "no such privilege"
		return "already granted" if Estates.holds(w, actor, privilege) else ""
	func execute(w: World) -> void:
		if not w.store.privileges.has(actor):
			w.store.privileges[actor] = []
		w.store.privileges[actor].append(privilege)
		Estates.change(w, actor, Estates.PRIVILEGES[privilege].estate, 15)

class Revoke extends Command:
	var actor: int
	var privilege: String
	func _init(by: int, what: String) -> void:
		actor = by
		privilege = what
	func validate(w: World) -> String:
		return "" if Estates.holds(w, actor, privilege) else "not granted"
	func execute(w: World) -> void:
		w.store.privileges[actor].erase(privilege)
		Estates.change(w, actor, Estates.PRIVILEGES[privilege].estate, -30)
		Standing.shift(w, actor, -4)

class Arrest extends Command:
	var actor: int
	var other: int
	func _init(by: int, who: int) -> void:
		actor = by
		other = who
	## A proven crime or a hook makes it lawful.
	func lawful(w: World) -> bool:
		return Intrigue.has_hook(w, actor, other) or w.store.secrets.values().any(
			func(s: Dictionary) -> bool: return s.owner == other and s.exposed)
	func validate(w: World) -> String:
		if not Rule._alive(w, other) or (Realm.liege_of(w, other) != actor and not Court.courtiers(w, actor).has(other)):
			return "not your subject"
		if w.store.captives.has(other):
			return "already a prisoner"
		if not lawful(w) and Standing.legitimacy(w, actor) < 55:
			return "you lack the right: expose a crime or gain a hook"
		return ""
	func execute(w: World) -> void:
		var just := lawful(w)
		w.store.captives[other] = {"by": actor, "since": w.today}
		Mind.remember(w, other, actor, "Threw me in a cell", -50, 20)
		if not just:
			Standing.shift(w, actor, -8)
			for v: int in Realm.vassals(w, actor):
				Mind.remember(w, v, actor, "Arrests without cause", -12, 5)
		w.note("%s has %s seized." % [w.full_name(actor), w.full_name(other)])

class Release extends Command:
	var actor: int
	var other: int
	func _init(by: int, who: int) -> void:
		actor = by
		other = who
	func validate(w: World) -> String:
		return "" if w.store.captives.get(other, {}).get("by", 0) == actor else "you do not hold them"
	func execute(w: World) -> void:
		w.store.captives.erase(other)
		Mind.remember(w, other, actor, "Set me free", 30, 10)
		Standing.shift(w, actor, 2)

class Exile extends Command:
	var actor: int
	var other: int
	func _init(by: int, who: int) -> void:
		actor = by
		other = who
	func validate(w: World) -> String:
		return "" if Court.courtiers(w, actor).has(other) else "only a courtier can be sent away"
	func execute(w: World) -> void:
		w.store.court[actor].erase(other)
		w.characters[other].court = 0
		w.store.captives.erase(other)
		Mind.remember(w, other, actor, "Drove me out", -60, 30)

class Guardian extends Command:
	var actor: int
	var child: int
	var guardian: int
	func _init(by: int, ward: int, who: int) -> void:
		actor = by
		child = ward
		guardian = who
	func validate(w: World) -> String:
		if not w.characters[actor].children.has(child) or not Rule._alive(w, child) or w.age(w.characters[child]) >= w.config.adult_age:
			return "only your young child"
		if not Court.candidates(w, actor).has(guardian) and guardian != actor:
			return "they are not at your court"
		return "already their guardian" if w.store.guardians.get(child, 0) == guardian else ""
	func execute(w: World) -> void:
		w.store.guardians[child] = guardian
		if guardian != actor:
			Mind.remember(w, guardian, actor, "Trusted me with a child", 12, 10)

class Disinherit extends Command:
	var actor: int
	var child: int
	func _init(by: int, who: int) -> void:
		actor = by
		child = who
	func validate(w: World) -> String:
		if not w.characters[actor].children.has(child) or not Rule._alive(w, child):
			return "not your child"
		if w.store.disinherited.has(child):
			return "already cut off"
		return "" if w.characters[actor].prestige >= 300 else "needs 30 prestige"
	func execute(w: World) -> void:
		w.characters[actor].prestige -= 300
		w.store.disinherited[child] = true
		Mind.remember(w, child, actor, "Disinherited me", -70, 40)
		Standing.shift(w, actor, -5)

class Bless extends Command:
	var actor: int
	var war: int
	func _init(by: int, war_id: int) -> void:
		actor = by
		war = war_id
	func validate(w: World) -> String:
		if not w.store.wars.has(war) or War.side(w.store.wars[war], actor) == "":
			return "not your war"
		if Estates.excommunicated(w, actor):
			return "the church will not hear you"
		if w.store.blessed.get(war, 0) == actor:
			return "already blessed"
		return "" if w.characters[actor].piety >= 100 else "needs 10 piety"
	func execute(w: World) -> void:
		w.characters[actor].piety -= 100
		w.store.blessed[war] = actor
		Standing.shift(w, actor, 5)

class SeekPardon extends Command:
	var actor: int
	func _init(by: int) -> void:
		actor = by
	func validate(w: World) -> String:
		if not Estates.excommunicated(w, actor):
			return "you need no pardon"
		return "" if w.characters[actor].piety >= 200 or w.characters[actor].gold >= 2000 else "needs 20 piety or 200 gold"
	func execute(w: World) -> void:
		var c: Character = w.characters[actor]
		if c.piety >= 200:
			c.piety -= 200
		else:
			c.gold -= 2000
		w.store.excommunicated.erase(actor)
		Estates.change(w, actor, "church", 20)
		w.note("%s is received back into the faith." % w.full_name(actor))

class Denounce extends Command:
	var actor: int
	var other: int
	func _init(by: int, who: int) -> void:
		actor = by
		other = who
	func validate(w: World) -> String:
		if not Rule._alive(w, other) or other == actor or Realm.primary(w, other) == null:
			return "they rule nothing"
		if w.characters[other].faith != w.characters[actor].faith:
			return "they share no church with you"
		if Estates.excommunicated(w, other):
			return "already cast out"
		if Estates.favour(w, actor, "church") < 60:
			return "the clergy do not favour you enough"
		return "" if w.characters[actor].piety >= 300 else "needs 30 piety"
	func execute(w: World) -> void:
		w.characters[actor].piety -= 300
		Mind.remember(w, other, actor, "Denounced me", -50, 20)
		if Estates.favour(w, other, "church") < 55:
			Estates.excommunicate(w, other, "the church, on your charge")
		else:
			Estates.change(w, actor, "church", -15)
			w.note("The church will not condemn %s." % w.full_name(other))

class Pact extends Command:
	var actor: int
	var other: int
	func _init(by: int, who: int) -> void:
		actor = by
		other = who
	func validate(w: World) -> String:
		if not Rule._alive(w, other) or other == actor or Realm.primary(w, other) == null:
			return "they rule nothing"
		if w.store.pacts.get(War.key(actor, other), 0) > w.today:
			return "already sworn"
		if not War.between(w, actor, other).is_empty():
			return "you are at war"
		return "" if Opinion.total(w, other, actor) >= 0 else "they do not trust you"
	func execute(w: World) -> void:
		w.store.pacts[War.key(actor, other)] = w.today + 1825
		Mind.remember(w, other, actor, "Sworn peace", 10, 5)

class DemandTribute extends Command:
	var actor: int
	var other: int
	func _init(by: int, who: int) -> void:
		actor = by
		other = who
	func validate(w: World) -> String:
		if not Rule._alive(w, other) or other == actor or Realm.primary(w, other) == null:
			return "they rule nothing"
		if Realm.top_liege(w, other) != other:
			return "deal with their liege"
		if w.store.tributes.has(other):
			return "they already pay"
		if not Realm.touches(w, actor, Realm.counties(w, other)):
			return "too far off to threaten"
		return ""
	func willing(w: World) -> bool:
		var brave := Mind.temper(w.characters[other], "boldness")
		return Economy.levies(w, actor).total * 100 > Economy.levies(w, other).total * (220 + brave * 40)
	func execute(w: World) -> void:
		Mind.remember(w, other, actor, "Demanded tribute", -35, 12)
		if willing(w):
			var monthly: int = maxi(10, Economy.report(w, other).net / 4)
			w.store.tributes[other] = {"to": actor, "monthly": monthly, "left": 36}
			w.characters[actor].prestige += 100
			w.note("%s agrees to pay tribute to %s." % [w.full_name(other), w.full_name(actor)])
		else:
			w.characters[actor].prestige -= 60
			w.note("%s sends back the envoys of %s." % [w.full_name(other), w.full_name(actor)])
