class_name Intrigue
extends RefCounted
## Schemes with agents, the secrets they leave, and the hooks secrets give.

static func scheme_of(w: World, owner: int) -> Dictionary:
	return w.store.schemes.get(owner, {})

static func has_hook(w: World, holder: int, target: int) -> bool:
	return w.store.hooks.get("%d:%d" % [holder, target], 0) > w.today

static func add_hook(w: World, holder: int, target: int, days: int = 3650) -> void:
	w.store.hooks["%d:%d" % [holder, target]] = w.today + days

static func add_secret(w: World, owner: int, kind: String, about: int = 0) -> Dictionary:
	var secret := {"id": w.new_id(), "owner": owner, "kind": kind, "about": about, "known": [], "exposed": false}
	w.store.secrets[secret.id] = secret
	return secret

static func known_by(w: World, who: int) -> Array:
	return w.store.secrets.values().filter(func(s: Dictionary) -> bool:
		return s.known.has(who) and not s.exposed and w.characters[s.owner].is_alive())

static func expose(w: World, secret: Dictionary) -> void:
	var spec: Dictionary = w.config.intrigue.secrets[secret.kind]
	var c: Character = w.characters[secret.owner]
	secret.exposed = true
	c.prestige -= spec.shame * 10
	for id in Realm.rulers(w):
		if id != secret.owner:
			Opinion.modify(w, id, secret.owner, spec.name, spec.opinion, 3650)
	Standing.shift(w, secret.owner, -12)
	# The family of a murdered person does not forget.
	if secret.kind == "murderer" and secret.about != 0:
		var victim: Character = w.characters[secret.about]
		for kin: int in victim.children + [victim.spouse, victim.father, victim.mother]:
			if kin != 0 and w.characters[kin].is_alive() and kin != secret.owner:
				Mind.remember(w, kin, secret.owner, "Killed my kin", -70, 30)
				w.store.bonds[War.key(kin, secret.owner)] = "nemesis"
	w.note("It is known that %s is %s." % [w.full_name(secret.owner), "a " + spec.name.to_lower()])

## Monthly progress and the chance of being found out, in percent.
static func odds(w: World, s: Dictionary) -> Dictionary:
	var spec: Dictionary = w.config.intrigue.schemes[s.kind]
	var c: Character = w.characters[s.owner]
	var speed: int = 4 + c.skills[spec.skill]
	for agent: int in s.agents:
		speed += w.characters[agent].skills.intrigue / 2
	if c.perks.has("intrigue_1"):
		speed += 4
	var guard: int = w.characters[s.target].skills.intrigue
	var seat := Court.seat(w, s.target, "spymaster")
	if seat != 0:
		guard += w.characters[seat].skills.intrigue
	var risk := 0
	if spec.secret:
		risk = clampi(3 + guard / 3 + s.agents.size() * 2 - c.skills.intrigue / 3, 1, 30)
		if c.perks.has("intrigue_2"):
			risk /= 2
	return {"speed": speed, "risk": risk, "need": spec.need + guard * 4}

static func monthly(w: World) -> void:
	for owner: int in w.store.schemes.keys():
		if not w.store.schemes.has(owner):
			continue  # ended earlier this month, by a death
		var s: Dictionary = w.store.schemes[owner]
		if not w.characters[owner].is_alive() or not w.characters[s.target].is_alive():
			w.store.schemes.erase(owner)
			continue
		s.agents = s.agents.filter(func(a: int) -> bool: return w.characters[a].is_alive())
		var chance := odds(w, s)
		if w.rng.chance("scheme", chance.risk, 100):
			w.store.schemes.erase(owner)
			Opinion.modify(w, s.target, owner, "Plotted against me", -50, 3650)
			w.characters[owner].prestige -= 100
			w.note("A plot by %s against %s comes to light." % [w.full_name(owner), w.full_name(s.target)])
			continue
		s.progress += chance.speed
		if s.progress >= chance.need:
			w.store.schemes.erase(owner)
			_succeed(w, s)

static func _succeed(w: World, s: Dictionary) -> void:
	var c: Character = w.characters[s.owner]
	var target: Character = w.characters[s.target]
	match s.kind:
		"sway":
			Opinion.modify(w, s.target, s.owner, "Won over", 30, 3650)
			w.note("%s wins the favour of %s." % [w.full_name(c.id), w.full_name(target.id)])
		"seduce":
			Opinion.modify(w, s.target, s.owner, "Lover", 45, 1800)
			add_secret(w, s.owner, "adulterer", s.target).known.append(s.target)
			c.stress = maxi(0, c.stress - 40)
		"fabricate":
			if not c.claims.has(s.title):
				c.claims.append(s.title)
			w.note("%s now claims %s." % [w.full_name(c.id), w.titles[s.title].name])
		"uncover":
			var hidden: Array = w.store.secrets.values().filter(func(x: Dictionary) -> bool:
				return x.owner == s.target and not x.exposed and not x.known.has(s.owner))
			if hidden.is_empty() and w.rng.chance("scheme", 1, 3):
				hidden = [add_secret(w, s.target, ["adulterer", "embezzler", "heretic"][w.rng.below("scheme", 3)])]
			if not hidden.is_empty():
				hidden[0].known.append(s.owner)
				w.note("%s learns a secret of %s." % [w.full_name(c.id), w.full_name(target.id)])
		"steal":
			for a: Dictionary in w.store.artifacts.values():
				if a.owner == s.target:
					a.owner = s.owner
					w.note("%s goes missing from the treasury of %s." % [a.name, w.full_name(target.id)])
					break
		"murder":
			w.note("%s is found dead in the night." % w.full_name(target.id))
			add_secret(w, s.owner, "murderer", s.target)
			w.kill(s.target, "a blade in the dark")
