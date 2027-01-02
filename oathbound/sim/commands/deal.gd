class_name Deal
extends RefCounted
## Commands between people: time together, favours, votes, persuasion and markets.

class Spend extends Command:
	var actor: int
	var other: int
	var kind: String
	func _init(by: int, with: int, what: String) -> void:
		actor = by
		other = with
		kind = what
	func validate(w: World) -> String:
		if actor == other or not Rule._alive(w, other) or not Rule._alive(w, actor):
			return "no such person"
		var a: Character = w.characters[actor]
		var b: Character = w.characters[other]
		if w.age(a) < w.config.adult_age or (w.age(b) < w.config.adult_age and kind != "flatter"):
			return "not with a child"
		if w.store.cooldowns.get("tie:%d:%d" % [actor, other], 0) > w.today:
			return "you saw enough of each other lately"
		if a.gold < Ties.KINDS[kind].gold:
			return "not enough gold"
		if kind == "court" and (a.sex == b.sex or a.children.has(other) or b.children.has(actor)
				or (a.dynasty != 0 and a.dynasty == b.dynasty) or a.spouse == other):
			return "not a match"
		if kind == "mentor" and Ties.lesson(w, actor, other) == "":
			return "they have nothing to teach you"
		return ""
	func execute(w: World) -> void:
		w.store.cooldowns["tie:%d:%d" % [actor, other]] = w.today + Ties.WAIT
		var well := Ties.spend(w, actor, other, kind)
		if w.player == actor and kind != "insult":
			w.note("%s with %s %s." % [Ties.KINDS[kind].name.replace("them", "").strip_edges(), w.full_name(other),
				"goes well" if well else "falls flat"])

## Ask for the good turn someone owes: gold, men to your side, or a claim on their loyalty.
class CallFavour extends Command:
	var actor: int
	var other: int
	var what: String
	func _init(by: int, from: int, kind: String) -> void:
		actor = by
		other = from
		what = kind
	func validate(w: World) -> String:
		if not Rule._alive(w, other) or Ties.owed(w, other, actor) == 0:
			return "they owe you nothing"
		if what == "silver" and w.characters[other].gold < 300:
			return "they have no silver to give"
		if what == "arms":
			var ours := War.of(w, actor)
			if ours.is_empty():
				return "you are at peace"
			if Realm.primary(w, other) == null or ours[0].att.has(other) or ours[0].def.has(other):
				return "they cannot join"
		return ""
	func execute(w: World) -> void:
		Ties.owe(w, other, actor, -1)
		match what:
			"silver":
				var sum: int = mini(2000, w.characters[other].gold / 2)
				w.characters[other].gold -= sum
				w.characters[actor].gold += sum
				w.note("%s sends silver to %s." % [w.full_name(other), w.full_name(actor)])
			"arms":
				var war: Dictionary = War.of(w, actor)[0]
				(war.att if war.att.has(actor) else war.def).append(other)
				w.note("%s takes up arms beside %s." % [w.full_name(other), w.full_name(actor)])
			"peace":
				Mind.remember(w, other, actor, "Swore to stand by me", 30, 8)

## Work on one member of your realm before a vote, or to draw them out of a faction.
class Lobby extends Command:
	const METHODS := {"silver": "Give silver, 15 gold", "promise": "Promise a favour", "threaten": "Lean on them", "favour": "Call in their favour"}
	var actor: int
	var other: int
	var method: String
	func _init(by: int, who: int, how: String) -> void:
		actor = by
		other = who
		method = how
	func validate(w: World) -> String:
		if not Rule._alive(w, other) or not (Assembly.voters(w, actor).has(other) or Realm.vassals(w, actor).has(other)):
			return "not of your realm"
		if w.store.sway.get(actor, {}).has(other):
			return "already spoken to"
		match method:
			"silver":
				return "" if w.characters[actor].gold >= 150 else "not enough gold"
			"favour":
				return "" if Ties.owed(w, other, actor) > 0 else "they owe you nothing"
			"promise":
				return "" if Ties.owed(w, actor, other) < 2 else "you have promised them enough"
		return ""
	func execute(w: World) -> void:
		var c: Character = w.characters[other]
		var sway := 0
		match method:
			"silver":
				w.characters[actor].gold -= 150
				c.gold += 150
				sway = 18 + Mind.temper(c, "greed") * 6 - Mind.temper(c, "honour") * 4
				Mind.remember(w, other, actor, "A purse of silver", maxi(4, sway / 2), 3)
			"promise":
				Ties.owe(w, actor, other)
				sway = 26
				Mind.remember(w, other, actor, "Gave me their promise", 14, 4)
			"threaten":
				var strong: bool = Economy.levies(w, actor).total > Economy.levies(w, other).total * 2
				sway = 24 if strong and Mind.temper(c, "boldness") <= 0 else -14
				Mind.remember(w, other, actor, "Threatened me", -18, 8)
				Repute.change(w, actor, "honour", -4)
			"favour":
				Ties.owe(w, other, actor, -1)
				sway = 45
		if not w.store.sway.has(actor):
			w.store.sway[actor] = {}
		w.store.sway[actor][other] = sway

class Propose extends Command:
	var actor: int
	var motion: String
	func _init(by: int, what: String) -> void:
		actor = by
		motion = what
	func validate(w: World) -> String:
		if not Assembly.motions(w, actor).has(motion):
			return "nothing to decide"
		if not Assembly.sits(w, actor):
			return "you have too few great subjects to call an assembly"
		var kind := motion.get_slice(":", 0)
		if kind == "harsh" and Land.policy(w, actor) == "harsh":
			return "the taxes are harsh already"
		return "put to them within the year" if w.store.cooldowns.get("motion:%d:%s" % [actor, kind], 0) > w.today else ""
	func execute(w: World) -> void:
		w.store.cooldowns["motion:%d:%s" % [actor, motion.get_slice(":", 0)]] = w.today + 365
		Assembly.enact(w, actor, motion)

class Embargo extends Command:
	var actor: int
	var other: int
	func _init(by: int, against: int) -> void:
		actor = by
		other = against
	func validate(w: World) -> String:
		if actor == other or not Rule._alive(w, other) or Realm.primary(w, other) == null or Realm.primary(w, actor) == null:
			return "no such ruler"
		return ""
	func execute(w: World) -> void:
		var key := War.key(actor, other)
		if w.store.embargoes.has(key):
			w.store.embargoes.erase(key)
			Mind.remember(w, other, actor, "Opened the markets again", 10, 4)
		else:
			w.store.embargoes[key] = actor
			Mind.remember(w, other, actor, "Closed their markets to me", -30, 8)

## Tear up a sworn peace. Everyone hears of it.
class BreakPact extends Command:
	var actor: int
	var other: int
	func _init(by: int, with: int) -> void:
		actor = by
		other = with
	func validate(w: World) -> String:
		return "" if w.store.pacts.get(War.key(actor, other), 0) > w.today else "no peace is sworn between you"
	func execute(w: World) -> void:
		w.store.pacts.erase(War.key(actor, other))
		Repute.change(w, actor, "honour", -35)
		Standing.shift(w, actor, -6)
		Mind.remember(w, other, actor, "Broke an oath to me", -50, 20)
		w.note("%s breaks their oath to %s." % [w.full_name(actor), w.full_name(other)])
