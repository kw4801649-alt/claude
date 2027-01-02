class_name Campaign
extends RefCounted
## Commands for leading armies and ending wars.

class OnArmy extends Command:
	var actor: int
	var army: int
	func _init(by: int, army_id: int) -> void:
		actor = by
		army = army_id
	func mine(w: World) -> String:
		return "" if w.store.armies.has(army) and w.store.armies[army].owner == actor else "that is not your army"
	## The war in which this army stands in an enemy county, or {}.
	func hostile(w: World) -> Dictionary:
		var a: Dictionary = w.store.armies[army]
		var county := Realm.county(w, a.at)
		if county == null:
			return {}
		for war: Dictionary in War.of(w, actor):
			var theirs := War.side_of_county(w, war, county)
			if theirs != "" and w.store.occupied.get(a.at, {}).get(war.id, theirs) != War.side(war, actor):
				return war
		return {}

class Split extends OnArmy:
	func validate(w: World) -> String:
		var why := mine(w)
		if why != "":
			return why
		var a: Dictionary = w.store.armies[army]
		if a.get("battle", 0) != 0:
			return "not in the middle of a battle"
		if a.men < 400:
			return "too few to divide"
		return "three hosts are all you can lead" if War.armies_of(w, actor).size() >= 3 else ""
	func execute(w: World) -> void:
		var a: Dictionary = w.store.armies[army]
		var b: Dictionary = a.duplicate(true)
		b.id = w.new_id()
		b.men = a.men / 2
		a.men -= b.men
		b.coming = 0
		b.mercs = 0
		b.dead = 0
		for kind: String in a.arms:
			b.arms[kind] = a.arms[kind] / 2
			a.arms[kind] -= b.arms[kind]
		b.commander = War.best_commander(w, actor, [a.commander])
		w.store.armies[b.id] = b

class Merge extends OnArmy:
	func others(w: World) -> Array:
		var a: Dictionary = w.store.armies[army]
		return War.armies_of(w, actor).filter(func(b: Dictionary) -> bool:
			return b.id != a.id and b.at == a.at and b.get("battle", 0) == 0)
	func validate(w: World) -> String:
		var why := mine(w)
		return why if why != "" else "" if not others(w).is_empty() else "no other host of yours is here"
	func execute(w: World) -> void:
		var a: Dictionary = w.store.armies[army]
		for b: Dictionary in others(w):
			a.men += b.men
			a.coming += b.coming
			a.mercs += b.mercs
			a.dead += b.dead
			for kind: String in b.arms:
				a.arms[kind] = a.arms.get(kind, 0) + b.arms[kind]
			w.store.armies.erase(b.id)

class Lead extends OnArmy:
	var person: int
	func _init(by: int, army_id: int, who: int) -> void:
		super(by, army_id)
		person = who
	func validate(w: World) -> String:
		var why := mine(w)
		if why != "":
			return why
		if person != actor and not Court.candidates(w, actor).has(person):
			return "they are not yours to command"
		return "they already lead it" if w.store.armies[army].commander == person else ""
	func execute(w: World) -> void:
		for other: Dictionary in War.armies_of(w, actor):
			if other.commander == person:
				other.commander = actor
		w.store.armies[army].commander = person

## Take the walls by force, and pay for it in men.
class Storm extends OnArmy:
	func price(w: World) -> int:
		var county := Realm.county(w, w.store.armies[army].at)
		return War.garrison(w, county) * (100 + Land.built(w, county, "defence")) / 100
	func validate(w: World) -> String:
		var why := mine(w)
		if why != "":
			return why
		var a: Dictionary = w.store.armies[army]
		if a.get("battle", 0) != 0 or not a.path.is_empty() or hostile(w).is_empty():
			return "there are no enemy walls here"
		return "" if a.men > price(w) * 2 else "not enough men to storm"
	func execute(w: World) -> void:
		var a: Dictionary = w.store.armies[army]
		var county := Realm.county(w, a.at)
		var war := hostile(w)
		var cost := price(w)
		a.men -= cost
		Land.lose_men(w, actor, cost)
		county.damage = mini(60, county.damage + 15)
		War.capture(w, war, a, county)

class Raid extends OnArmy:
	func validate(w: World) -> String:
		var why := mine(w)
		if why != "":
			return why
		var a: Dictionary = w.store.armies[army]
		if a.get("battle", 0) != 0 or not a.path.is_empty() or hostile(w).is_empty():
			return "raid in enemy land"
		return "nothing is left to take" if Realm.county(w, a.at).damage >= 30 else ""
	func execute(w: World) -> void:
		var a: Dictionary = w.store.armies[army]
		var county := Realm.county(w, a.at)
		w.characters[actor].gold += county.development * 120
		county.damage = mini(60, county.damage + 35)
		county.order = maxi(0, county.order - 15)
		county.food = maxi(0, county.food - 4)
		a.supply = War.most_supply(w, county)
		Opinion.modify(w, county.holder, actor, "Burned my land", -30, 3650)
		w.note("%s plunders %s." % [w.full_name(actor), county.name])

class Retreat extends OnArmy:
	func validate(w: World) -> String:
		var why := mine(w)
		if why != "":
			return why
		if w.store.armies[army].get("battle", 0) == 0:
			return "no battle to flee"
		return "" if not w.provinces[w.store.armies[army].at - 1].neighbours.is_empty() else "nowhere to go"
	func execute(w: World) -> void:
		var a: Dictionary = w.store.armies[army]
		var battle: Dictionary = w.store.battles[a.battle]
		var lost: int = a.men / 8
		a.men -= lost
		Land.lose_men(w, actor, lost + a.dead)
		a.dead = 0
		War._part(w, battle)
		var away: Array = w.provinces[a.at - 1].neighbours
		a.at = away[w.rng.below("war", away.size())]
		a.morale = maxi(30, a.morale - 10)
		w.characters[actor].prestige -= 50

class HireCompany extends Command:
	const NAMES: Array[String] = ["the Free Lances", "the White Company", "the Varangian guard", "the Brabançons", "the Iron Band"]
	var actor: int
	func _init(by: int) -> void:
		actor = by
	func validate(w: World) -> String:
		if Realm.primary(w, actor) == null:
			return "no company will serve you"
		if w.store.companies.has(actor):
			return "a company already serves you"
		return "" if w.characters[actor].gold >= 1500 else "not enough gold"
	func execute(w: World) -> void:
		w.characters[actor].gold -= 1500
		var name: String = NAMES[(actor + w.today / 360) % NAMES.size()]
		var company := {"name": name, "men": 600, "wage": 60}
		w.store.companies[actor] = company
		var army := War.army_of(w, actor)
		if not army.is_empty():
			army.men += company.men
			army.mercs += company.men

class DismissCompany extends Command:
	var actor: int
	func _init(by: int) -> void:
		actor = by
	func validate(w: World) -> String:
		return "" if w.store.companies.has(actor) else "you employ none"
	func execute(w: World) -> void:
		for army: Dictionary in War.armies_of(w, actor):
			army.men = maxi(0, army.men - army.mercs)
			army.mercs = 0
		w.store.companies.erase(actor)

class Ransom extends Command:
	var actor: int
	var person: int
	func _init(by: int, prisoner: int) -> void:
		actor = by
		person = prisoner
	func price(w: World) -> int:
		var t := Realm.primary(w, person)
		return 500 + (t.tier * 800 if t != null else 0)
	func validate(w: World) -> String:
		if not w.store.captives.has(person):
			return "they are not held"
		var c: Character = w.characters[actor]
		if person != actor and not Court.courtiers(w, actor).has(person) and not c.children.has(person) \
				and c.spouse != person and Realm.liege_of(w, person) != actor:
			return "not yours to buy back"
		return "" if c.gold >= price(w) else "not enough gold"
	func execute(w: World) -> void:
		var sum := price(w)
		w.characters[actor].gold -= sum
		w.characters[w.store.captives[person].by].gold += sum
		w.store.captives.erase(person)
		if person != actor:
			Opinion.modify(w, person, actor, "Ransomed me", 30, 3650)

## Peace with a price on it. How much may be asked depends on how the war goes.
class Terms extends Command:
	const NEEDS := {"gold": 25, "reparations": 45, "hostage": 35, "renounce": 35, "county": 60}
	const NAMES := {"gold": "Take a war payment", "reparations": "Make them pay for five years", "hostage": "Take a hostage", "renounce": "Make them give up claims", "county": "Take an occupied county"}
	var actor: int
	var war: int
	var term: String
	func _init(by: int, war_id: int, what: String) -> void:
		actor = by
		war = war_id
		term = what
	func enemy(w: World) -> int:
		var x: Dictionary = w.store.wars[war]
		return x.defender if actor == x.attacker else x.attacker
	func county(w: World) -> Title:
		for t: Title in Realm.counties(w, enemy(w)):
			if w.store.occupied.get(t.province, {}).get(war, "") == War.side(w.store.wars[war], actor):
				return t
		return null
	func hostage(w: World) -> int:
		for child: int in w.characters[enemy(w)].children:
			if w.characters[child].is_alive() and not w.store.hostages.has(child):
				return child
		return 0
	func validate(w: World) -> String:
		if not w.store.wars.has(war) or not NEEDS.has(term):
			return "that war is over"
		var x: Dictionary = w.store.wars[war]
		if actor != x.attacker and actor != x.defender:
			return "only the war leaders can make peace"
		var score: int = x.score if actor == x.attacker else -x.score
		if score < NEEDS[term]:
			return "needs a war score of %d" % NEEDS[term]
		if term == "reparations" and w.store.tributes.has(enemy(w)):
			return "they already pay tribute"
		if term == "county" and county(w) == null:
			return "you occupy none of their counties"
		if term == "hostage" and hostage(w) == 0:
			return "they have no child to give"
		return ""
	func execute(w: World) -> void:
		var other := enemy(w)
		match term:
			"gold":
				var paid := maxi(200, w.characters[other].gold / 2)
				w.characters[other].gold -= paid
				w.characters[actor].gold += paid
			"hostage":
				w.store.hostages[hostage(w)] = actor
				w.store.hostages[other] = actor
			"renounce":
				for t: Title in w.titles_of(actor):
					w.characters[other].claims.erase(t.id)
				w.characters[other].claims.erase(w.store.wars[war].title)
			"reparations":
				var monthly: int = maxi(20, Economy.report(w, other).net / 3)
				w.store.tributes[other] = {"to": actor, "monthly": monthly, "left": 60}
			"county":
				var t := county(w)
				Land.conquered(w, t)
				w.set_holder(t, actor)
				var seat := Realm.primary(w, actor)
				t.liege = seat.id if seat.tier > Title.COUNTY and seat.id != t.id else 0
				w.touch()
		Standing.shift(w, actor, 6)
		Standing.shift(w, other, -6)
		w.note("%s dictates terms to %s." % [w.full_name(actor), w.full_name(other)])
		War.finish(w, w.store.wars[war], "")
