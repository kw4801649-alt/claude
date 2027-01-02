class_name History
extends RefCounted
## Things that really happened, on their dates, as far as this world still allows.
## It never starts a war in the player's name: the player only hears of it and keeps the claim.

static func day(w: World) -> void:
	var entries: Array = w.config.history
	var next: int = w.store.get("history_next", 0)
	while next < entries.size():
		var entry: Dictionary = entries[next]
		var date := Calendar.day(entry.date[0], entry.date[1], entry.date[2])
		if date > w.today:
			break
		next += 1
		if w.today - date < 31:
			_happen(w, entry)
	w.store.history_next = next

static func _find(w: World, title_name: String) -> Title:
	var best: Title = null
	# A realm and its chief county can share a name: the realm is meant.
	for t: Title in w.titles.values():
		if t.name == title_name and (best == null or t.tier > best.tier):
			best = t
	return best

static func _happen(w: World, entry: Dictionary) -> void:
	if entry.has("attacker"):
		var from := _find(w, entry.attacker)
		var target := _find(w, entry.target)
		if from == null or target == null or from.holder == 0 or not w.characters[from.holder].is_alive():
			return
		var who := from.holder
		if target.holder == who:
			return
		if not w.characters[who].claims.has(target.id):
			w.characters[who].claims.append(target.id)
		if who != w.player:
			var war := Act.DeclareWar.new(who, target.id, "claim")
			if war.validate(w) != "":
				return
			w.apply(war)
	if not w.store.has("news"):
		w.store.news = []
	w.store.news.append({"date": w.today, "title": entry.title, "text": entry.text})
	w.note("%s: %s" % [entry.title, entry.text])

## A yearly note of the player's standing, for the graph.
static func record(w: World) -> void:
	if w.player == 0:
		return
	w.store.record.append([Calendar.ymd(w.today)[0], Realm.counties(w, w.player).size(),
		Economy.levies(w, w.player).total, Economy.report(w, w.player).net])
	if w.store.record.size() > 400:
		w.store.record.pop_front()
