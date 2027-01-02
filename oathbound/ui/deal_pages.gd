class_name DealPages
extends RefCounted
## Markets, the assembly, reputation, favours and time spent with people.

static func market(game: Control) -> void:
	var w: World = game.world
	var t := RulePages.county_shown(game)
	if t == null:
		Pages._text(game, "You hold no county of your own.", "#a9a08a")
		return
	var season := Market.season(w, t.province)
	Pages._text(game, "Around %s: %s." % [t.name.trim_prefix("County of "), Market.SEASONS[season][0]],
		"#d08070" if season in ["drought", "wet", "frost"] else "#cdbf98")
	Pages._text(game, "%s makes: %s" % [t.name.trim_prefix("County of "),
		", ".join(Market.goods_of(w, t).map(func(g: String) -> String: return Market.GOODS[g].to_lower()))])
	Pages._text(game, "Worth %+.1f gold a month with its trade." % (Land.trade(w, t) / 10.0))
	Pages._sub(game, "Prices here, as a share of the usual")
	var matters := {"grain": "dear bread lowers order", "salt": "dear salt spoils stores", "timber": "sets the cost of building"}
	for good: String in Market.GOODS:
		var price := Market.price(w, t.province, good)
		Pages._text(game, "%s %d%%%s" % [Market.GOODS[good], price, "  · " + matters[good] if matters.has(good) else ""],
			"#d08070" if price > 130 else "#90c080" if price < 85 else "#eadfc4")
	Pages._text(game, "War, plague, ruin and closed markets make goods dear. Markets and roads earn more from what a county makes.", "#a99a78")

static func assembly(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	if not Assembly.sits(w, me):
		Pages._text(game, "With nobody of weight to consult, you decide alone.", "#a9a08a")
		return
	Pages._sub(game, "Put a motion")
	var motions := Assembly.motions(w, me)
	for key: String in motions:
		var count := Assembly.tally(w, me, key)
		Pages._act(game, "%s: %d for, %d against" % [motions[key], count.yes, count.no], Deal.Propose.new(me, key))
	Pages._sub(game, "Who sits, and how they lean on a war aid")
	for v: int in Assembly.voters(w, me):
		var lean := Assembly.lean(w, v, me, "aid")
		Pages._person(game, v, "  · %s" % ("for" if lean >= 0 else "against"))
		game.explain(Pages._text(game, "Leaning %+d  (hold to see why)" % lean, "#90c080" if lean >= 0 else "#d08070"),
			w.full_name(v), "\n".join(Assembly.lines(w, v, me, "aid").map(func(l: Array) -> String: return "%s: %+d" % [l[0], l[1]])))
		if not w.store.sway.get(me, {}).has(v):
			for method: String in Deal.Lobby.METHODS:
				var ask := Deal.Lobby.new(me, v, method)
				if ask.validate(w) == "":
					Pages._act(game, Deal.Lobby.METHODS[method], ask)

static func reputation(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var by := Repute.epithet(w, me)
	Pages._text(game, "Men call you %s." % by if by != "" else "No by-name has stuck to you yet.", "#d9b96c")
	for axis: String in Repute.AXES:
		var at := Repute.of(w, me, axis)
		Pages._text(game, "%s %+d" % [Repute.NAMES[axis], at], "#d08070" if at < 0 else "#eadfc4")
		RulePages._meter(game, at + 100, 200, "#d06050" if at < 0 else "#90c080")
	Pages._text(game, "Your deeds set these and time wears them down. Everyone's opinion of you counts them; the cruel mind cruelty less.\n\nOathbreaking, arrests without cause, raids and harsh taxes harm your name. Mercy, gifts, relief and great works help it.", "#a99a78")

static func favours(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var owed := false
	for key: String in w.store.favours:
		var pair := key.split(":")
		var debtor := int(pair[0])
		var creditor := int(pair[1])
		if creditor == me:
			owed = true
			Pages._person(game, debtor, "  · owes you %d" % w.store.favours[key])
			Pages._act(game, "Ask for silver", Deal.CallFavour.new(me, debtor, "silver"))
			Pages._act(game, "Call them to your war", Deal.CallFavour.new(me, debtor, "arms"))
			Pages._act(game, "Have them swear to stand by you", Deal.CallFavour.new(me, debtor, "peace"))
		elif debtor == me:
			owed = true
			Pages._person(game, creditor, "  · you owe %d" % w.store.favours[key])
	if not owed:
		Pages._text(game, "Nobody owes you, and you owe nobody. Friendships and promises made before a vote create favours.", "#a9a08a")

## On the page of whoever was last opened.
static func together(game: Control, who: int) -> void:
	var w: World = game.world
	var me := w.player
	var tie := Mind.bond(w, me, who)
	Pages._sub(game, "Time together")
	Pages._text(game, "Closeness %+d%s%s" % [Ties.affinity(w, me, who), " · %s" % tie if tie != "" else "",
		" · they owe you %d" % Ties.owed(w, who, me) if Ties.owed(w, who, me) > 0 else ""])
	for kind: String in Ties.KINDS:
		var spec: Dictionary = Ties.KINDS[kind]
		var ask := Deal.Spend.new(me, who, kind)
		if ask.validate(w) != "":
			continue
		Pages._act(game, spec.name if kind == "insult" else "%s (%d in 100)" % [spec.name, Ties.chance(w, me, who, kind)], ask)
		Pages._text(game, spec.does, "#a99a78")
	var wait: int = w.store.cooldowns.get("tie:%d:%d" % [me, who], 0) - w.today
	if wait > 0:
		Pages._text(game, "You may seek them out again in %d days." % wait, "#a9a08a")
	Pages._sub(game, "Trade and oaths")
	Pages._act(game, "Open your markets to them again" if Market.embargoed(w, me, who) else "Close your markets to them", Deal.Embargo.new(me, who))
	if w.store.pacts.get(War.key(me, who), 0) > w.today:
		Pages._act(game, "Break your sworn peace", Deal.BreakPact.new(me, who))
