class_name Act
extends RefCounted
## Commands for money and war.

class Build extends Command:
	var actor: int
	var title: int
	var what: String
	func _init(by: int, county: int, building: String) -> void:
		actor = by
		title = county
		what = building
	func validate(w: World) -> String:
		if not w.titles.has(title) or w.titles[title].holder != actor or w.titles[title].province == 0:
			return "you can only build in your own county"
		if not w.config.economy.buildings.has(what):
			return "no such building"
		var t: Title = w.titles[title]
		var spec: Dictionary = w.config.economy.buildings[what]
		var province: Dictionary = w.provinces[t.province - 1]
		if spec.has("terrain") and not spec.terrain.has(province.terrain):
			return "the land here does not suit it"
		if spec.get("coast", false) and not province.coastal:
			return "needs a coast"
		if w.store.building.any(func(j: Dictionary) -> bool: return j.title == title and j.what == what):
			return "already being built"
		if spec.get("great", false) and t.development < 8:
			return "only a rich county can raise a great work"
		if Land.level(t, what) >= (1 if spec.get("great", false) else w.config.economy.building_levels):
			return "already as great as it can be"
		var queued: int = w.store.building.filter(func(j: Dictionary) -> bool: return j.title == title).size()
		if t.buildings.size() + queued >= Land.slots(t):
			return "no room for more in this county"
		if w.characters[actor].gold < _cost(w):
			return "not enough gold"
		return ""
	func execute(w: World) -> void:
		var spec: Dictionary = w.config.economy.buildings[what]
		w.characters[actor].gold -= _cost(w)
		w.store.building.append({"title": title, "what": what, "done": w.today + spec.days})
	func _cost(w: World) -> int:
		var t: Title = w.titles[title]
		var cost: int = w.config.economy.buildings[what].cost * (Land.level(t, what) + 1)
		cost -= cost * (Land.built(w, t, "cheaper") + Beliefs.bonus(w, w.characters[actor].culture, "build_percent")) / 100
		var price: int = cost * 3 / 4 if w.characters[actor].perks.has("stewardship_2") else cost
		return price * Market.building_percent(w, t.province) / 100

class Hire extends Command:
	var actor: int
	var kind: String
	func _init(by: int, unit: String) -> void:
		actor = by
		kind = unit
	func validate(w: World) -> String:
		if Realm.primary(w, actor) == null or not w.config.economy.units.has(kind):
			return "no such troops to hire"
		var unit: Dictionary = w.config.economy.units[kind]
		if unit.has("needs") and not w.characters[actor].perks.has(unit.needs):
			return "needs a war lifestyle perk"
		if w.characters[actor].gold < unit.cost:
			return "not enough gold"
		return ""
	func execute(w: World) -> void:
		w.characters[actor].gold -= w.config.economy.units[kind].cost
		if not w.store.arms.has(actor):
			w.store.arms[actor] = {}
		w.store.arms[actor][kind] = w.store.arms[actor].get(kind, 0) + 1

class DeclareWar extends Command:
	var actor: int
	var title: int
	var cb: String
	func _init(by: int, target: int, justification: String) -> void:
		actor = by
		title = target
		cb = justification
	func validate(w: World) -> String:
		if not w.titles.has(title) or not w.characters[actor].is_alive():
			return "no such target"
		return War.objection(w, actor, w.titles[title], cb)
	func execute(w: World) -> void:
		War.declare(w, actor, w.titles[title], cb)

class RaiseArmy extends Command:
	var actor: int
	func _init(by: int) -> void:
		actor = by
	func validate(w: World) -> String:
		if War.of(w, actor).is_empty():
			return "armies are only raised in war"
		if not War.army_of(w, actor).is_empty():
			return "your army is already in the field"
		if Realm.capital(w, actor) == null:
			return "you hold no land"
		return ""
	func execute(w: World) -> void:
		War.raise(w, actor)

class Disband extends Command:
	var actor: int
	func _init(by: int) -> void:
		actor = by
	func validate(w: World) -> String:
		if War.army_of(w, actor).is_empty():
			return "you have no army"
		if War.armies_of(w, actor).any(func(a: Dictionary) -> bool: return a.get("battle", 0) != 0):
			return "you cannot send men home from a battle"
		return ""
	func execute(w: World) -> void:
		for army: Dictionary in War.armies_of(w, actor):
			War.remove_army(w, army)

class MoveArmy extends Command:
	var actor: int
	var army: int
	var to: int
	func _init(by: int, army_id: int, province: int) -> void:
		actor = by
		army = army_id
		to = province
	func validate(w: World) -> String:
		if not w.store.armies.has(army) or w.store.armies[army].owner != actor:
			return "that is not your army"
		if w.store.armies[army].get("battle", 0) != 0:
			return "your army is locked in battle"
		if to < 1 or to > w.provinces.size():
			return "no such place"
		if to != w.store.armies[army].at and War.path(w, w.store.armies[army].at, to).is_empty():
			return "there is no way there"
		return ""
	func execute(w: World) -> void:
		var a: Dictionary = w.store.armies[army]
		a.path = War.path(w, a.at, to)
		a.left = 0
		if not a.path.is_empty():
			War._set_out(w, a)
		a.siege = 0

class OfferPeace extends Command:
	var actor: int
	var war: int
	func _init(by: int, war_id: int) -> void:
		actor = by
		war = war_id
	func validate(w: World) -> String:
		if not w.store.wars.has(war):
			return "that war is over"
		var x: Dictionary = w.store.wars[war]
		if actor != x.attacker and actor != x.defender:
			return "only the war leaders can make peace"
		var their_score: int = -x.score if actor == x.attacker else x.score
		if their_score > 15 and w.today - x.started < 720:
			return "they are winning and will not stop"
		return ""
	func execute(w: World) -> void:
		War.finish(w, w.store.wars[war], "")

class SetTax extends Command:
	var actor: int
	var level: String
	func _init(by: int, policy: String) -> void:
		actor = by
		level = policy
	func validate(w: World) -> String:
		if Realm.primary(w, actor) == null or not w.config.economy.tax_policy.has(level):
			return "no such policy"
		return "already so" if Land.policy(w, actor) == level else ""
	func execute(w: World) -> void:
		w.store.tax[actor] = level

class Relieve extends Command:
	## Bread bought for a hungry or angry county.
	var actor: int
	var title: int
	func _init(by: int, county: int) -> void:
		actor = by
		title = county
	func price(w: World) -> int:
		return maxi(200, w.titles[title].people / 60)
	func validate(w: World) -> String:
		if not w.titles.has(title) or w.titles[title].holder != actor:
			return "not your county"
		var t: Title = w.titles[title]
		if t.food >= 12 and t.order >= 60:
			return "they want for nothing"
		return "" if w.characters[actor].gold >= price(w) else "not enough gold"
	func execute(w: World) -> void:
		var t: Title = w.titles[title]
		w.characters[actor].gold -= price(w)
		t.food = mini(Land.MAX_FOOD, t.food + 6)
		t.order = mini(100, t.order + 15)
		Standing.shift(w, actor, 1)

class Repair extends Command:
	var actor: int
	var title: int
	func _init(by: int, county: int) -> void:
		actor = by
		title = county
	func price(w: World) -> int:
		return w.titles[title].damage * 12
	func validate(w: World) -> String:
		if not w.titles.has(title) or w.titles[title].holder != actor:
			return "not your county"
		if w.titles[title].damage < 5:
			return "nothing to mend"
		return "" if w.characters[actor].gold >= price(w) else "not enough gold"
	func execute(w: World) -> void:
		w.characters[actor].gold -= price(w)
		w.titles[title].damage = 0

class Borrow extends Command:
	const MONTHS := 24
	var actor: int
	var amount: int
	func _init(by: int, sum: int) -> void:
		actor = by
		amount = sum
	func validate(w: World) -> String:
		if Realm.primary(w, actor) == null or amount < 100 or amount > 5000:
			return "no lender will deal"
		if w.store.loans.has(actor):
			return "you already owe a lender"
		return ""
	func execute(w: World) -> void:
		w.characters[actor].gold += amount
		w.store.loans[actor] = {"monthly": amount * 13 / 10 / MONTHS, "left": MONTHS}

## Games, markets and free ale: a year's goodwill bought in one week.
class Fair extends Command:
	var actor: int
	var county: int
	func _init(by: int, title_id: int) -> void:
		actor = by
		county = title_id
	func price(w: World) -> int:
		return 200 + w.titles[county].development * 60
	func validate(w: World) -> String:
		if not w.titles.has(county) or w.titles[county].holder != actor:
			return "not your county"
		var t: Title = w.titles[county]
		if w.store.risings.has(t.id) or Land.in_enemy_hands(w, t):
			return "not while there is fighting here"
		if w.today - w.store.fairs.get(t.province, -365) < 365:
			return "they had a fair this year"
		return "" if w.characters[actor].gold >= price(w) else "not enough gold"
	func execute(w: World) -> void:
		var t: Title = w.titles[county]
		w.characters[actor].gold -= price(w)
		t.order = mini(100, t.order + 12)
		w.store.fairs[t.province] = w.today

## Brings your own people in; after five years the county follows your ways.
class Settle extends Command:
	var actor: int
	var county: int
	func _init(by: int, title_id: int) -> void:
		actor = by
		county = title_id
	func price(w: World) -> int:
		return 600 + w.titles[county].development * 150
	func validate(w: World) -> String:
		if not w.titles.has(county) or w.titles[county].holder != actor:
			return "not your county"
		var t: Title = w.titles[county]
		if Beliefs.county_culture(w, t.province) == w.characters[actor].culture:
			return "they are already your people"
		if w.store.settling.has(t.province):
			return "settlers are on their way"
		if w.store.risings.has(t.id) or Land.in_enemy_hands(w, t):
			return "not while there is fighting here"
		return "" if w.characters[actor].gold >= price(w) else "not enough gold"
	func execute(w: World) -> void:
		var t: Title = w.titles[county]
		w.characters[actor].gold -= price(w)
		w.store.settling[t.province] = {"by": actor, "culture": w.characters[actor].culture, "done": w.today + 1825}
