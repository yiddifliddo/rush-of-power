extends RefCounted
## Rush of Power v0.3.0 - rival AI and the advisory board.
##
## Each quarter a computer-run power looks at every country and action it could
## take, values each one by the Standing it should win per Influence point,
## weighted by the power's own style, and buys the best few within its budget.
## Every fourth quarter it also drops its least useful commitments.

const Rules = preload("res://scripts/sim/rules.gd")
const Standoffs = preload("res://scripts/sim/standoffs.gd")

## How much each power likes each tool (DESIGN 2): US alliances and aid,
## China trade, investment and resources, Russia security and covert tools.
## v0.2.7: raised for each power's strengths and lowered for its weaknesses
## (see Rules.STRENGTHS / WEAKNESSES).
const STYLE := [
	{"aid": 1.2, "trade": 1.0, "resource_deal": 0.6, "loan": 0.5, "sanctions": 1.1, "arms_govt": 1.1, "advisers": 1.0,
	 "contractors": 0.2, "troops": 0.5, "arms_rebels": 0.8, "visit": 1.0, "treaty": 1.5, "pressure": 0.5, "info": 0.4, "cyber": 1.0, "coup": 0.15, "tariffs": 1.0, "cyber_defence": 0.9, "fake_news": 0.1, "counter_info": 1.0, "regime_security": 0.6, "mediation": 0.8},
	{"aid": 1.1, "trade": 1.3, "resource_deal": 1.2, "loan": 1.1, "sanctions": 0.3, "arms_govt": 0.5, "advisers": 0.4,
	 "contractors": 0.2, "troops": 0.1, "arms_rebels": 0.05, "visit": 1.0, "treaty": 0.6, "pressure": 0.4, "info": 0.6, "cyber": 0.9, "coup": 0.05, "tariffs": 1.0, "cyber_defence": 0.3, "fake_news": 0.3, "counter_info": 0.6, "regime_security": 0.4, "mediation": 0.7},
	{"aid": 0.3, "trade": 0.5, "resource_deal": 0.9, "loan": 0.4, "sanctions": 0.2, "arms_govt": 1.3, "advisers": 1.2,
	 "contractors": 1.2, "troops": 0.7, "arms_rebels": 0.8, "visit": 1.0, "treaty": 0.9, "pressure": 0.7, "info": 1.2, "cyber": 1.0, "coup": 0.5, "tariffs": 0.1, "cyber_defence": 0.2, "fake_news": 1.3, "counter_info": 0.4, "regime_security": 1.2, "mediation": 0.3},
]
const MAX_NEW_PER_QUARTER := 3
## Research order for each power (v0.2.8): its profile's branches first.
const RESEARCH_PLAN := [
	["zero_days", "swap_lines", "summits", "drones", "cyber_strike", "attribution", "media_fund", "five_eyes", "mediation", "alliances",
		"regime_security", "supply_chains", "logistics", "dev_bank", "export_controls", "satellites", "bot_farms", "ai_influence", "payments"],
	["supply_chains", "rare_earth", "dev_bank", "export_controls", "port_deal", "zero_days", "attribution", "digital_yuan", "payments",
		"summits", "mediation", "media_fund", "drones", "regime_security", "logistics", "alliances", "bot_farms", "satellites", "ai_influence"],
	["bot_farms", "drones", "ai_influence", "energy_cutoff", "shadow_fleet", "expedition", "regime_security", "satellites", "zero_days",
		"attribution", "logistics", "summits", "media_fund", "mediation", "supply_chains", "export_controls", "dev_bank", "alliances", "payments"],
]
## Share of each power's budget kept for shadow and hostile moves (its "intelligence
## budget"): the US and China 15%, Russia 25%.
const DOCTRINE := [0.15, 0.15, 0.25]
## Moves paid from the intelligence budget. Sanctions are no longer among them
## (v0.2.4): they had filled the US budget for good, so it never ran Shadow moves,
## and they cost the US more Standing than they cost its rivals. Sanctions now
## compete with ordinary moves.
const HOSTILE := ["info", "fake_news", "cyber", "coup", "arms_rebels"]
## Grey-zone operations, paid from the covert fund (v0.2.3): Russia favours cable
## sabotage and jamming, China hacking and crypto theft, the US espionage and jamming.
const GREY_STYLE := [
	{"cables": 0.1, "jamming": 0.6, "crypto": 0.0, "hack": 1.0},
	{"cables": 0.2, "jamming": 0.2, "crypto": 0.5, "hack": 1.2},
	{"cables": 1.0, "jamming": 1.0, "crypto": 0.6, "hack": 0.8},
]
const GREY := ["cables", "jamming", "crypto", "hack"]
const GREY_MAX_RUNNING := [2, 3, 3]


static func plan(gs, q: int) -> void:
	_drop_exposed(gs, q)
	_research(gs, q)
	_signature(gs, q)
	_defend(gs, q)
	_answer(gs, q)
	if gs.turn % 4 == 0 and gs.turn > 0:
		_prune(gs, q)
	_retaliate(gs, q)
	_grey(gs, q)
	var hostile_spent := 0
	for i in gs.actions[q]:
		for aid in gs.actions[q][i]:
			if HOSTILE.has(aid):
				hostile_spent += gs.action_cost(q, aid, gs.actions[q][i][aid].level)
	var reserve_left: int = maxi(0, int(round(gs.budget[q] * DOCTRINE[q])) - hostile_spent)
	var free: int = gs.budget[q] - gs.committed(q)
	var used := {}
	# 1. at most one shadow/hostile move a quarter, paid from the intelligence budget
	if reserve_left > 0 and free > 0:
		var pick := _best(gs, q, mini(reserve_left, free), used, true)
		if not pick.is_empty() and pick[4] >= 0.08:
			gs.set_action(q, pick[0], pick[1], pick[2])
			used[pick[0]] = true
			free -= pick[3]
			reserve_left -= pick[3]
	# 2. ordinary moves with the rest, leaving the unspent intelligence budget alone
	var picks := 0
	while picks < MAX_NEW_PER_QUARTER and free - reserve_left > 0:
		var pick := _best(gs, q, free - reserve_left, used, false)
		if pick.is_empty() or pick[4] < 0.06:
			break
		gs.set_action(q, pick[0], pick[1], pick[2])
		used[pick[0]] = true
		free -= pick[3]
		picks += 1


## The best affordable move as [country, action, level, extra cost, value per IP].
static func _best(gs, q: int, money: int, used: Dictionary, hostile: bool) -> Array:
	var best := []
	var best_value := 0.0
	for i in gs.scored:
		if used.has(i):
			continue
		var c: Dictionary = gs.countries[i]
		var crowd := 1.0 / (1.0 + 0.6 * (gs.actions[q].get(i, {}) as Dictionary).size())
		for aid in STYLE[q]:
			if HOSTILE.has(aid) != hostile:
				continue
			var style: float = STYLE[q][aid]
			if style < 0.05 or _burned(gs, q, i, aid):
				continue
			var current: int = gs.level_of(q, i, aid)
			if current == 0 and Rules.PROVOCATIVE.has(aid) and Standoffs.deterred(gs, q, i, aid):
				continue   # v0.3.0: a rival would object and we would have to back down
			for level in range(current + 1, Rules.levels(aid) + 1):
				if gs.can_act(q, i, aid, level, money) != "":
					continue
				var cost: int = gs.action_cost(q, aid, level) - (gs.action_cost(q, aid, current) if current > 0 else 0)
				var v := _value(gs, q, c, aid, level) * style * crowd / maxf(1.0, cost)
				if v > best_value:
					best_value = v
					best = [i, aid, level, cost, v]
	return best


## Standing this action is expected to win over about a year.
static func _others(c: Dictionary, q: int) -> float:
	var s := 0.0
	for r in 3:
		if r != q:
			s += maxf(0.0, c.align[r])
	return s


## Rivals' information and fake news campaigns in c that power q is up against
## (erosion per quarter). With `know`, only campaigns q knows about count (the
## advisory board uses only what your intelligence knows).
static func _campaign_pressure(gs, q: int, c: Dictionary, know: bool) -> float:
	if c.align[q] <= 0.0:
		return 0.0
	var s := 0.0
	for r in 3:
		if r == q:
			continue
		var acts: Dictionary = gs.actions[r].get(c.i, {})
		for aid in ["info", "fake_news"]:
			if acts.has(aid) and (not know or gs.knows(q, r, c.i, aid) or gs.suspects(q, c.i)):
				s += Rules.ACTIONS[aid].erode_rivals * Rules.RIVALRY[r][q]
	return s


static func _value(gs, q: int, c: Dictionary, aid: String, level: int, know: bool = false) -> float:
	var spec: Dictionary = Rules.ACTIONS[aid]
	var w: float = c.weight
	if aid == "tariffs":
		var tp: int = gs.power_country.find(c.i)
		if tp < 0 or Rules.RIVALRY[q][tp] < 0.5:
			return 0.0
		return (0.6 * level * gs.effect(q, "tariffs") - [0.0, 1.0, 1.0][level - 1]) * 1.2
	var own: float = c.align[q]
	var rival_best := -100.0
	for r in 3:
		if r != q:
			rival_best = maxf(rival_best, c.align[r] * Rules.RIVALRY[q][r])
	if spec.base[level - 1] > 0 or aid == "treaty":
		var imp: float = Rules.impulse((6.0 if aid == "treaty" else float(spec.base[level - 1])) * gs.effect(q, aid), gs.need(c, spec.need), 0, own, _others(c, q))
		var v := w * imp * 3.0 / 100.0
		if aid == "treaty":
			v += w * 0.06
		if aid == "counter_info":
			# protection: rivals' campaigns here lose half their bite (more with the Media freedom fund)
			v += w * (1.0 - (0.35 if gs.has_tech(q, "media_fund") else Rules.COUNTER_EFFECT)) * _campaign_pressure(gs, q, c, know) * 3.0 / 100.0
		if aid == "regime_security" and c.stability < 40.0 and c.regime != "democracy":
			v += w * 0.04   # v0.2.8: a coup-prone friend is worth protecting
		if aid == "mediation":
			v += w * 0.01 * c.conflict
		if rival_best >= own - 10.0:
			v *= 1.3
		if own >= 70.0:
			v *= 0.3
		return v
	# Hostile and shadow tools: worth using where a rival leads and you are not liked.
	# Valued by their expected payoff over a year (rival losses count at 60%, since the
	# score is a race) minus the expected cost of being exposed.
	if own >= 30.0 or rival_best <= own + 10.0:
		return 0.0
	var rivals_here := 0.0
	for r in 3:
		if r != q and c.align[r] > 10.0:
			rivals_here += Rules.RIVALRY[q][r]
	var hurt := Rules.hurt_down(own)
	match aid:
		"info", "fake_news":
			var f: float = gs.counter_factor(q, c.i) * gs.effect(q, aid)
			var ex: float = spec.expose * (Rules.COUNTER_EXPOSE if gs.countered(q, c.i) else 1.0) * gs.expose_mult(q, aid)
			var gain: float = 0.6 * 4.0 * spec.erode_rivals * rivals_here * f
			if c.regime != "autocracy" and c.election >= 0 and c.election - gs.turn <= 4:
				gain += 0.4 * spec.election_tilt * f
			if spec.has("nudge"):
				# v0.2.5: while hidden it also nudges the country towards you
				gain += 3.0 * Rules.impulse(spec.nudge * f, 1.0, 0, own, _others(c, q)) * (1.0 - ex)
			return w * gain / 100.0 - 4.0 * ex * (-spec.exposed_standing + w * -spec.exposed_impulse * hurt / 100.0)
		"cyber":
			if rivals_here <= 0.0 or not (c.stability < 45.0 or c.conflict >= 2):
				return 0.0
			var p_change: float = (0.10 + (0.10 if c.stability < 30.0 else 0.0)) * gs.effect(q, aid)
			return w * p_change * 0.6 * 40.0 * rivals_here / 100.0 - 4.0 * spec.expose * gs.expose_mult(q, aid) * (w * -spec.exposed_impulse * hurt / 100.0)
		"coup":
			if c.regime == "democracy" or c.stability >= 40.0:
				return 0.0
			var p_coup := minf(0.9, 4.0 * clampf((30.0 - c.stability) * 0.012 + 0.05, 0.05, 0.4))
			return w * p_coup * (25.0 + 0.6 * 20.0 * rivals_here) / 100.0 \
				- 4.0 * spec.expose * (-spec.exposed_standing + w * -spec.exposed_impulse * hurt / 100.0)
		"arms_rebels":
			if c.conflict < 3:
				return 0.0
			var ratio: float = c.rebel_strength / maxf(c.gov_strength, 0.1)
			var p_rev: float = clampf(ratio - 0.6, 0.0, 0.6) * 0.5 * (0.6 + 0.2 * level) * gs.effect(q, aid)
			return w * p_rev * (40.0 + 0.6 * 40.0 * rivals_here) / 100.0
		"sanctions":
			return w * 0.006 * level * rivals_here
	return 0.0


## Espionage intel (v0.2.5): the move power q's AI rates highest in country i
## right now, as [action, level], or [] if nothing there is worth doing.
static func likely_move(gs, q: int, i: int) -> Array:
	var c: Dictionary = gs.countries[i]
	var best := []
	var best_v := 0.0
	for aid in Rules.ACTIONS:
		var grey: bool = Rules.currency(aid) == "funds"
		var style: float = GREY_STYLE[q].get(aid, 0.0) if grey else STYLE[q].get(aid, 0.0)
		if style < 0.05:
			continue
		var current: int = gs.level_of(q, i, aid)
		for level in range(current + 1, Rules.levels(aid) + 1):
			if gs.can_act(q, i, aid, level, 999) != "":
				continue
			var cost: int = gs.action_cost(q, aid, level)
			var raw: float = _grey_value(gs, q, c, aid, level) if grey else _value(gs, q, c, aid, level)
			var v := raw * style / maxf(1.0, cost)
			if v > (0.3 if grey else 0.06) and v > best_v:
				best_v = v
				best = [aid, level]
	return best


static func _prune(gs, q: int) -> void:
	## Once a year: stop hostile moves that no longer pay, and up to two ordinary
	## moves whose effect has worn off (fatigue) to free budget for better ones.
	var worn := []
	for i in gs.actions[q].keys():
		var c: Dictionary = gs.countries[i]
		for aid in gs.actions[q][i].keys():
			var e: Dictionary = gs.actions[q][i][aid]
			var spec: Dictionary = Rules.ACTIONS[aid]
			if Rules.currency(aid) == "funds":
				if e.streak >= 6 or _grey_value(gs, q, c, aid, e.level) <= 0.0:
					gs.set_action(q, i, aid, 0)
				continue
			if aid == "tariffs":
				continue
			if aid == "sanctions":
				if _value(gs, q, c, aid, e.level) <= 0.0:
					gs.set_action(q, i, aid, 0)
				continue
			if HOSTILE.has(aid):
				# covert work is rotated: an operation runs about six quarters, then stops
				if _value(gs, q, c, aid, e.level) <= 0.0 or (spec.group == "shadow" and e.streak >= 6):
					gs.set_action(q, i, aid, 0)
				continue
			if aid == "treaty" or e.streak < 4:
				continue
			var imp := Rules.impulse(float(spec.base[e.level - 1]), gs.need(c, spec.need), e.streak, c.align[q])
			var per_ip: float = c.weight * imp * 3.0 / 100.0 / maxf(1.0, gs.action_cost(q, aid, e.level))
			if c.align[q] >= 70.0:
				per_ip *= 0.3
			worn.append([per_ip, i, aid])
	worn.sort_custom(func(a, b): return a[0] < b[0])
	for k in mini(2, worn.size()):
		if worn[k][0] < 0.3:
			gs.set_action(q, worn[k][1], worn[k][2], 0)


## v0.2.10: a covert operation that has been exposed and pinned on us is shut
## down at once - it is known, and left running it can be caught again and again.
## The AI then leaves that operation alone in that country for a year.
const BURN_QUARTERS := 4


static func _drop_exposed(gs, q: int) -> void:
	for i in gs.actions[q].keys():
		for aid in (gs.actions[q][i] as Dictionary).keys():
			var e: Dictionary = gs.actions[q][i][aid]
			if e.get("known", false) and Rules.ACTIONS[aid].has("expose") and not Rules.ACTIONS[aid].get("one_off", false):
				gs.set_action(q, i, aid, 0)
				var key := "%d|%s" % [i, aid]
				var mem: Dictionary = gs.stopped[q].get(key, {"streak": 0, "until": gs.turn + BURN_QUARTERS})
				mem["burned_until"] = gs.turn + BURN_QUARTERS
				gs.stopped[q][key] = mem


static func _burned(gs, q: int, i: int, aid: String) -> bool:
	var mem: Dictionary = gs.stopped[q].get("%d|%s" % [i, aid], {})
	return int(mem.get("burned_until", -1)) > gs.turn


## Research (v0.2.8): work down the power's plan; the next node it can research
## is unlocked now if affordable, or becomes its target.
static func _research(gs, q: int) -> void:
	if gs.research_target[q] != "":
		return
	for node in RESEARCH_PLAN[q]:
		if gs.can_research(q, node) == "":
			gs.research(q, node)
			return


## Signature moves (v0.2.9): fire each one when it is researched, recharged and has
## a worthwhile target. Rules of thumb per move, not the full valuation.
static func _signature(gs, q: int) -> void:
	for aid in Rules.SIGNATURE_LAYOUT[q]:
		if not gs.has_tech(q, aid) or gs.turn < gs.ready_at[q].get(aid, 0):
			continue
		var target := _signature_target(gs, q, aid)
		if target < 0 or (Rules.PROVOCATIVE.has(aid) and Standoffs.deterred(gs, q, target, aid)):
			continue
		# heavy hitters take priority: free up Influence if needed
		_make_room(gs, q, gs.action_cost(q, aid, 1))
		if gs.can_act(q, target, aid, 1) == "":
			gs.set_action(q, target, aid, 1)


static func _signature_target(gs, q: int, aid: String) -> int:
	if aid == "rare_earth" or aid == "cyber_strike":
		# the rival power doing best against its par (rare earths: only in a trade war)
		var best := -1
		var best_score := -1e9
		for r in 3:
			if r == q or Rules.RIVALRY[q][r] < 0.5:
				continue
			if aid == "rare_earth" and gs.level_of(r, gs.power_country[q], "tariffs") == 0:
				continue
			var score: float = gs.standing[r] - gs.start_standing[r] - Rules.PAR[r]
			if score > best_score:
				best_score = score
				best = gs.power_country[r]
		return best
	var pick := -1
	var pick_v := 0.0
	for i in gs.scored:
		var c: Dictionary = gs.countries[i]
		var own: float = c.align[q]
		var rival := -100.0
		for r in 3:
			if r != q:
				rival = maxf(rival, c.align[r])
		var v := 0.0
		match aid:
			"swap_lines":
				if own >= 20.0 and (c.growth < 1.5 or c.stability < 50.0 or rival >= own - 10.0):
					v = c.weight
			"five_eyes":
				if c.treaty[q] >= 2:
					v = c.weight
			"port_deal":
				if own >= 0.0 and (rival > own or own < 40.0):
					v = c.weight
			"digital_yuan":
				if c.trade[q] >= 25.0 and own >= 20.0:
					v = c.weight
			"energy_cutoff":
				# only to tip a shaky, rival-leaning customer: it costs Russia goodwill too
				if c.trade[q] >= 3.0 and own < 0.0 and rival >= 30.0 and c.stability < 50.0:
					v = c.weight
			"shadow_fleet":
				if own >= 0.0:
					v = c.weight
			"expedition":
				if own >= 10.0 and (c.conflict >= 1 or c.stability < 55.0) and c.regime != "democracy":
					v = c.weight
		if v > pick_v and gs.can_act(q, i, aid, 1, 999) == "":   # affordability is sorted out by the caller
			pick_v = v
			pick = i
	return pick


## End the most worn-out ordinary commitments (streak 4+) until `cost` IP is free.
static func _make_room(gs, q: int, cost: int) -> void:
	var need: int = cost - (gs.budget[q] - gs.committed(q))
	if need <= 0:
		return
	var worn := []
	for i in gs.actions[q]:
		for a2 in gs.actions[q][i]:
			var sp: Dictionary = Rules.ACTIONS[a2]
			if HOSTILE.has(a2) or a2 == "tariffs" or a2 == "treaty" or a2 == "counter_info" or sp.get("heavy", false) or Rules.currency(a2) == "funds":
				continue
			worn.append([gs.actions[q][i][a2].streak, i, a2, gs.action_cost(q, a2, gs.actions[q][i][a2].level)])
	worn.sort_custom(func(x, y): return x[0] > y[0])
	for w in worn:
		if need <= 0 or w[0] < 4:
			break   # never cut fresh commitments
		gs.set_action(q, w[1], w[2], 0)
		need -= w[3]


## v0.2.12 threat response: answer warning signs of disinformation in the most
## important country first - counter-disinformation if its government accepts it,
## otherwise espionage to find out who is behind it. One response a quarter.
static func _defend(gs, q: int) -> void:
	for i in gs.suspected_countries(q):
		if gs.level_of(q, i, "counter_info") > 0 or gs.spied(q, i):
			continue
		if gs.can_act(q, i, "counter_info", 1, 999) == "":
			_make_room(gs, q, gs.action_cost(q, "counter_info", 1))
			if gs.can_act(q, i, "counter_info", 1) == "":
				gs.set_action(q, i, "counter_info", 1)
				return
		if gs.can_act(q, i, "hack", 1) == "":
			gs.set_action(q, i, "hack", 1)
			return


## v0.2.12: retaliate once a rival's campaign against us is exposed, with our own
## strength first (US: a hacking strike, China: tariffs, Russia: a counter-campaign).
## A repeat offence (2+ in two years) adds a second tool. Each power only uses tools
## that suit it; when they are all in use, its existing retaliation carries on.
const RETALIATION := [["hack", "tariffs"], ["tariffs", "hack"], ["info", "hack"]]


static func _answer(gs, q: int) -> void:
	for p in 3:
		if p == q:
			continue
		var recent := 0
		var fresh := []
		for gr in gs.grievances[q]:
			if int(gr.by) == p:
				recent += 1
				if not gr.answered:
					fresh.append(gr)
		if fresh.is_empty():
			continue
		for gr in fresh:
			gr.answered = true
		var used := []
		for tool in RETALIATION[q]:
			if used.size() >= (2 if recent >= 2 else 1):
				break
			var how := _retaliate_with(gs, q, p, tool)
			if how != "":
				used.append(how)
		if used.is_empty():
			continue
		gs.retaliations[q] += 1
		if p == gs.player or q == gs.player:
			var where: String = gs.countries[fresh[0].i].name
			gs.report("%s retaliates against %s disinformation" % [Rules.POWER_NAMES[q], Rules.POWER_SHORT[p]],
				"After exposing a %s campaign against it in %s, %s answers with %s." % [Rules.POWER_SHORT[p], where, Rules.POWER_SHORT[q], " and ".join(PackedStringArray(used))],
				"bad" if p == gs.player else "info", fresh[0].i, 7.0, q)


static func _retaliate_with(gs, q: int, p: int, tool: String) -> String:
	var pc: int = gs.power_country[p]
	match tool:
		"hack":
			if gs.level_of(q, pc, "hack") == 0 and gs.can_act(q, pc, "hack", 2) == "":
				gs.set_action(q, pc, "hack", 2)
				return "a hacking strike"
		"tariffs":
			var lv: int = gs.level_of(q, pc, "tariffs")
			var cap := 3 if Rules.STRENGTHS[q].has("tariffs") else 2   # the trade-war caps still apply
			if STYLE[q].get("tariffs", 0.0) >= 0.3 and Rules.RIVALRY[q][p] >= 0.5 and lv < cap and gs.can_act(q, pc, "tariffs", lv + 1) == "":
				gs.set_action(q, pc, "tariffs", lv + 1)
				return "higher tariffs"
		"info":
			var k := -1
			var k_v := 0.0
			for i in gs.scored:
				var c: Dictionary = gs.countries[i]
				var v: float = c.weight * c.align[p]
				if c.align[p] >= 30.0 and v > k_v and gs.level_of(q, i, "info") == 0 and not _burned(gs, q, i, "info") \
						and gs.can_act(q, i, "info", 1, 999) == "":
					k_v = v
					k = i
			if k >= 0:
				_make_room(gs, q, gs.action_cost(q, "info", 1))
				if gs.can_act(q, k, "info", 1) == "":
					gs.set_action(q, k, "info", 1)
					return "a counter-campaign"
	return ""


## Trade wars (v0.2.7). A power that uses tariffs answers a rival's tariffs tit
## for tat (up to level 2). A power for which trade wars are a strength (China)
## matches up to level 3 and escalates one step above the rival, at most once a
## year. If the rival drops its tariffs, it eases off one step a year.
static func _retaliate(gs, q: int) -> void:
	if STYLE[q].get("tariffs", 0.0) < 0.3:
		return
	var strong: bool = Rules.STRENGTHS[q].has("tariffs")
	var cap := 3 if strong else 2
	var yearly: bool = gs.turn % 4 == 1
	for r in 3:
		if r == q or Rules.RIVALRY[q][r] < 0.5:
			continue
		var target: int = gs.power_country[r]
		var theirs: int = gs.level_of(r, gs.power_country[q], "tariffs")
		var mine: int = gs.level_of(q, target, "tariffs")
		var want := mine
		if theirs == 0:
			if mine > 0 and yearly:
				want = mine - 1
		elif mine < mini(theirs, cap):
			want = mini(theirs, cap)
		elif strong and yearly and mine <= theirs and mine < cap:
			want = mine + 1
		if want != mine and gs.can_act(q, target, "tariffs", want) == "":
			gs.set_action(q, target, "tariffs", want)
		# v0.2.8: with Export controls researched, add them once the trade war is at level 2+
		if gs.has_tech(q, "export_controls"):
			var running: bool = gs.level_of(q, target, "export_controls") > 0
			if not running and theirs >= 2 and gs.can_act(q, target, "export_controls", 1) == "":
				gs.set_action(q, target, "export_controls", 1)
			elif running and theirs == 0 and yearly:
				gs.set_action(q, target, "export_controls", 0)


## One grey-zone operation a quarter at most, paid from the covert fund.
static func _grey(gs, q: int) -> void:
	if gs.funds[q] - gs.committed_funds(q) <= 0 or (gs.turn + q) % 2 == 1:
		return
	var running := 0
	for i in gs.actions[q]:
		for aid in gs.actions[q][i]:
			if GREY.has(aid):
				running += 1
	if running >= GREY_MAX_RUNNING[q]:
		return
	# Sabotage doctrine: now and then, cut the cables of a rival's close ally nearby.
	if GREY_STYLE[q].cables >= 0.5 and gs.rng.randf() < 0.10 * GREY_STYLE[q].cables:
		var best := -1
		for i in gs.scored:
			var c: Dictionary = gs.countries[i]
			if Rules.LANDLOCKED.has(c.id) or c.prox[q] < 0.2:
				continue
			var ally_of_rival := false
			for r in 3:
				if r != q and Rules.RIVALRY[q][r] >= 0.5 and c.align[r] >= 60.0:
					ally_of_rival = true
			if ally_of_rival and (best < 0 or c.weight > gs.countries[best].weight):
				best = i
		if best >= 0:
			var lv: int = 1 if gs.rng.randf() < 0.6 else gs.rng.randi_range(2, 4)
			if gs.can_act(q, best, "cables", lv) == "":
				gs.set_action(q, best, "cables", lv)
				return
	var pick := []
	var pick_v := 0.3
	for i in gs.countries.size():
		if i == gs.power_country[q] or (gs.actions[q].get(i, {}) as Dictionary).size() > 0 and not gs.is_power(i):
			continue
		var c: Dictionary = gs.countries[i]
		for aid in ["crypto", "hack", "jamming"]:
			var style: float = GREY_STYLE[q][aid]
			if style <= 0.0 or gs.level_of(q, i, aid) > 0 or _burned(gs, q, i, aid):
				continue
			for lv in range(1, Rules.levels(aid) + 1):
				if gs.can_act(q, i, aid, lv) != "":
					continue
				var v: float = _grey_value(gs, q, c, aid, lv) * style / maxf(1.0, gs.action_cost(q, aid, lv))
				if v > pick_v:
					pick_v = v
					pick = [i, aid, lv]
	if not pick.is_empty():
		gs.set_action(q, pick[0], pick[1], pick[2])


static func _grey_value(gs, q: int, c: Dictionary, aid: String, level: int, know: bool = false) -> float:
	var w: float = c.weight
	var tp: int = gs.power_country.find(c.i)
	match aid:
		"crypto":
			if tp >= 0:
				return 2.0 if Rules.RIVALRY[q][tp] >= 0.5 else 0.0
			if c.align[q] > -20.0:
				return 0.0
			return clampf(1.0 + 3.0 * sqrt(c.gdp / 1e13), 1.0, 4.0) * 0.5 - 0.15 * 4.0 * w * 8.0 / 100.0
		"hack":
			if tp >= 0:
				return 0.7 * gs.effect(q, aid) if (level == 2 and Rules.RIVALRY[q][tp] >= 0.5) else 0.0
			if level != 1:
				return 0.0
			var ops := 0
			for r in 3:
				if r != q:
					for a in (gs.actions[r].get(c.i, {}) as Dictionary):
						if Rules.ACTIONS[a].group == "shadow" and (not know or gs.knows(q, r, c.i, a)):
							ops += 1
			if know and not gs.spied(q, c.i):
				# The advisory board can't see hidden operations. It suspects them
				# where a rival leads you, and espionage there would also reveal
				# rivals' plans (v0.2.5).
				var suspect := 0.0
				for r in 3:
					if r != q and c.align[r] > 20.0 and c.align[r] > c.align[q] + 10.0:
						suspect += 0.25 * Rules.RIVALRY[q][r]
				return (0.6 * ops + suspect) * gs.effect(q, aid) + (w * 0.01 if ops > 0 or suspect > 0.0 else 0.0)
			return 0.6 * ops * gs.effect(q, aid) + (w * 0.01 if ops > 0 else 0.0)
		"jamming":
			if c.conflict < 2:
				return 0.0
			var rival_gov := false
			var rival_reb := false
			for r in 3:
				if r == q:
					continue
				var acts: Dictionary = gs.actions[r].get(c.i, {})
				if c.static_patron[r] > 0 or acts.has("arms_govt") or acts.has("troops") or acts.has("advisers") or acts.has("contractors"):
					rival_gov = true
				if c.group_backers[r] > 0 or acts.has("arms_rebels"):
					rival_reb = true
			if level == 2 and rival_gov and c.align[q] < 0.0:
				return w * 0.04 * gs.effect(q, aid)
			if level == 1 and rival_reb:
				return w * 0.04 * gs.effect(q, aid)
			return 0.0
		"cables":
			var ally_of_rival := false
			for r in 3:
				if r != q and Rules.RIVALRY[q][r] >= 0.5 and c.align[r] >= 60.0:
					ally_of_rival = true
			return w * 0.02 * gs.effect(q, aid) if ally_of_rival else 0.0
	return 0.0


## The advisory board: each advisor recommends up to two moves in their field,
## using the same evaluation as the rival AI. `only` limits it to one country.
## The advisors only use what your intelligence knows: rivals' Shadow moves count
## only where they were exposed or where you run espionage (v0.2.5). Espionage
## also tells them rivals' likely next moves, so they can advise you to get in
## first there.
static func advise(gs, p: int, only: int = -1) -> Array:
	var out := []
	var pool: Array = range(gs.countries.size()) if only < 0 else [only]
	var intel := {}
	for i in gs.actions[p]:
		if gs.spied(p, i):
			intel[i] = gs.rival_plans(p, i)
	for a in Rules.ADVISORS:
		var cands := []
		for i in pool:
			if i == gs.power_country[p]:
				continue
			var c: Dictionary = gs.countries[i]
			for aid in Rules.ACTIONS:
				var spec: Dictionary = Rules.ACTIONS[aid]
				if not (a.groups as Array).has(spec.group) or gs.level_of(p, i, aid) > 0 or spec.get("heavy", false):
					continue
				for lv in range(1, Rules.levels(aid) + 1):
					if gs.can_act(p, i, aid, lv) != "":
						continue
					var cost: int = gs.action_cost(p, aid, lv)
					var v: float = _grey_value(gs, p, c, aid, lv, true) if Rules.currency(aid) == "funds" else _value(gs, p, c, aid, lv, true)
					if not _rival_positive_plans(intel, i).is_empty() and (spec.base[lv - 1] > 0 or aid == "treaty"):
						v *= 1.25   # a rival is about to move in here: get in first
					v /= maxf(1.0, cost)
					if v > 0.02:
						cands.append([v, i, aid, lv, cost])
		cands.sort_custom(func(x, y): return x[0] > y[0])
		var picks := []
		var seen := {}
		for cand in cands:
			if seen.has(cand[1]) and only < 0:
				continue
			seen[cand[1]] = true
			picks.append({"i": cand[1], "aid": cand[2], "level": cand[3], "cost": cand[4], "value": cand[0],
				"currency": Rules.currency(cand[2]), "reason": reason(gs, p, cand[1], cand[2], cand[3]) + _intel_line(gs, intel, cand[1], cand[2])})
			if picks.size() >= 2:
				break
		out.append({"advisor": a, "picks": picks, "note": _note(gs, p, a.role)})
	return out


## Rivals' planned moves in country i (from espionage) that win them goodwill.
static func _rival_positive_plans(intel: Dictionary, i: int) -> Array:
	return (intel.get(i, []) as Array).filter(func(pl): return (Rules.ACTIONS[pl[1]].base[pl[2] - 1] as float) > 0.0 or pl[1] == "treaty")


static func _intel_line(gs, intel: Dictionary, i: int, aid: String) -> String:
	if not intel.has(i):
		return ""
	var plans: Array = intel[i]
	if plans.is_empty():
		return " Intel: no rival moves expected here."
	var bits := []
	for pl in plans:
		bits.append("%s plans %s" % [Rules.POWER_SHORT[pl[0]], Rules.ACTIONS[pl[1]].name.to_lower()])
	return " Intel: %s." % ", ".join(PackedStringArray(bits))


static func reason(gs, p: int, i: int, aid: String, level: int) -> String:
	return _reason(gs, p, i, aid, level) + (" One of your strengths." if Rules.STRENGTHS[p].has(aid) else "")


static func _reason(gs, p: int, i: int, aid: String, level: int) -> String:
	var c: Dictionary = gs.countries[i]
	var spec: Dictionary = Rules.ACTIONS[aid]
	if aid == "tariffs":
		return "Costs %s about %d IP a quarter; at this level it costs you %d IP and some growth too." % [c.name, level, [0, 1, 1][level - 1]]
	var lead := -1
	for r in 3:
		if r != p and (lead < 0 or c.align[r] > c.align[lead]):
			lead = r
	if spec.group == "shadow" or HOSTILE.has(aid):
		var txt := "%s leans to %s (%+d) more than to you (%+d)." % [c.name, Rules.POWER_SHORT[lead], int(c.align[lead]), int(c.align[p])]
		if gs.is_power(i):
			txt = "%s is your rival." % c.name
		if spec.has("nudge"):
			txt += " While hidden it also wins you some sympathy."
		if spec.has("expose"):
			var ex: float = spec.expose * (Rules.COUNTER_EXPOSE if spec.get("campaign", false) and gs.countered(p, i) else 1.0)
			txt += " %d%% chance of exposure a quarter." % int(round(ex * 100.0))
		return txt
	var f: Dictionary = gs.forecast(p, i, aid, level)
	var txt2 := "%s counts %.1f and is %s (%+d) towards you" % [c.name, c.weight, Rules.band(c.align[p]), int(c.align[p])]
	if c.align[lead] > c.align[p]:
		txt2 += "; %s is ahead there (%+d)" % [Rules.POWER_SHORT[lead], int(c.align[lead])]
	txt2 += ". "
	if f.eta > 0 and f.eta <= 12:
		txt2 += "Expect %s in about %d quarter%s." % [f.next_band, f.eta, "" if f.eta == 1 else "s"]
	else:
		txt2 += "Expect %+.1f next quarter." % f.change
	if aid == "counter_info":
		var known := []
		for k in gs.known_ops(p, i):
			if Rules.ACTIONS[k[1]].get("campaign", false):
				known.append("%s's %s" % [Rules.POWER_SHORT[k[0]], Rules.ACTIONS[k[1]].name.to_lower()])
		if not known.is_empty():
			txt2 += " It would blunt %s." % ", ".join(PackedStringArray(known))
	return txt2


static func _note(gs, p: int, role: String) -> String:
	match role:
		"Diplomacy":
			var unspent: int = gs.budget[p] - gs.committed(p)
			var txt0: String = "You have %d IP unspent this quarter." % unspent if unspent > 0 else "Your Influence is fully committed."
			var ready := 0
			for node in Rules.RESEARCH:
				if gs.can_research(p, node) == "" and gs.rp[p] >= gs.research_cost(p, node):
					ready += 1
			if ready > 0:
				txt0 += " %d research points banked: %d node%s ready (Start > Research)." % [gs.rp[p], ready, "" if ready == 1 else "s"]
			var warn: Array = gs.suspected_countries(p)
			if not warn.is_empty():
				txt0 += " Signs of disinformation against you in %s." % ", ".join(PackedStringArray(warn.slice(0, 3).map(func(x): return gs.countries[x].name)))
			var sig := []
			for st in gs.signature_status(p):
				sig.append("%s %s" % [Rules.ACTIONS[st[0]].name, "ready" if st[1] == 0 else "in %d" % st[1]])
			if not sig.is_empty():
				txt0 += " Signature moves: %s." % ", ".join(PackedStringArray(sig))
			return txt0
		"Economy":
			var parts := []
			for q in 3:
				if q != p:
					parts.append("you > %s level %d, %s > you level %d" % [Rules.POWER_SHORT[q], gs.level_of(p, gs.power_country[q], "tariffs"),
						Rules.POWER_SHORT[q], gs.level_of(q, gs.power_country[p], "tariffs")])
			return "Tariffs: " + "; ".join(PackedStringArray(parts))
	var txt := "Covert fund: %d (income %d a quarter, %d committed)." % [gs.funds[p], Rules.FUND_INCOME[p], gs.committed_funds(p)]
	var watched := []
	for i in gs.actions[p]:
		if gs.spied(p, i):
			watched.append(i)
	if watched.is_empty():
		return txt + " No espionage running, so rivals' covert operations are hidden from us."
	var lines := []
	for i in watched:
		for k in gs.known_ops(p, i):
			lines.append("%s %s in %s" % [Rules.POWER_SHORT[k[0]], Rules.ACTIONS[k[1]].name.to_lower(), gs.countries[i].name])
	for i in watched:
		for pl in gs.rival_plans(p, i):
			lines.append("%s likely to start %s in %s" % [Rules.POWER_SHORT[pl[0]], Rules.ACTIONS[pl[1]].name.to_lower(), gs.countries[i].name])
	if lines.is_empty():
		return txt + " Espionage in %d countr%s: nothing suspicious." % [watched.size(), "y" if watched.size() == 1 else "ies"]
	return txt + " Intel: %s." % "; ".join(PackedStringArray(lines.slice(0, 3)))
