extends SceneTree
## Rush of Power v0.3.0 - headless checks for the simulation.
## Run:  godot --headless --path game --script res://tests/sim_checks.gd

const MapData = preload("res://scripts/map_data.gd")
const GameState = preload("res://scripts/sim/game_state.gd")
const Rules = preload("res://scripts/sim/rules.gd")
const Ai = preload("res://scripts/sim/ai.gd")
const Standoffs = preload("res://scripts/sim/standoffs.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		failures += 1


func _initialize() -> void:
	print("Rush of Power simulation checks")
	_formula_port()
	var map := MapData.new()
	map.load_file()

	var gs := GameState.new()
	check(gs.setup(map, 0, 42), "game state loads (%s)" % gs.error)
	print("    start standing US %.1f  China %.1f  Russia %.1f" % gs.standing)
	print("    budgets US %d  China %d  Russia %d IP" % gs.budget)
	check(gs.budget[0] >= 18 and gs.budget[0] <= 30 and gs.budget[2] >= 9 and gs.budget[2] <= 18, "budgets in the designed range")

	gs.ai_enabled = false
	var start := []
	for c in gs.countries:
		start.append(c.align.duplicate())
	for k in 8:
		gs.end_turn()
	var drift := 0.0
	var n := 0
	for i in gs.scored:
		for p in 3:
			drift += absf(gs.countries[i].align[p] - start[i][p])
			n += 1
	check(drift / n < 4.0, "a world left alone stays near its start (mean drift %.2f over 2 years)" % (drift / n))
	var start_conflict := {}
	for c in gs.countries:
		start_conflict[c.name] = c.conflict
	var revs := []
	while not gs.game_over:
		gs.end_turn()
		for item in gs.news:
			if item.text.begins_with("Revolution in "):
				revs.append(item.text.substr(14).split(":")[0])
	var odd := revs.filter(func(nm): return start_conflict.get(nm, 0) < 3)
	check(revs.size() <= 4 and odd.is_empty(), "quiet 10-year world: %d revolutions %s, none in peaceful countries %s" % [revs.size(), str(revs), str(odd)])

	var gs2 := GameState.new()
	gs2.setup(map, 0, 7)
	gs2.ai_enabled = false
	var t0 := Time.get_ticks_msec()
	var events := {"Revolution": 0, "Coup": 0, "election": 0, "exposed": 0}
	var shadow := [0, 0, 0]
	var info_war := {"fake_news": 0, "counter_info": 0}
	var max_tariffs := [0, 0]   # China on the US, the US on China
	var capability_news := 0
	var sig_news := [0, 0, 0]
	const SIG_KEYS := [["opens dollar swap lines", "Massive cyber attack", "Five Eyes"], ["bans rare-earth exports", "Belt and Road port deal", "digital yuan"],
		["cuts off oil and gas", "shadow-fleet", "expeditionary corps to"]]
	var max_visits := [0, 0, 0]
	var funds_ok := true
	var budget_hits := 0
	var illegal := []
	var grey_events := {"cables cut": 0, "blames": 0, "accuses": 0, "Crypto heist": 0}
	var both_close_start := _both_close(gs2)
	var adv: Array = Ai.advise(gs2, 0)
	check(adv.size() == 3 and adv.all(func(a): return not (a.picks as Array).is_empty()),
		"advisory board: 3 advisors, each with a recommendation (%s)" % ", ".join(PackedStringArray(adv.map(func(a): return "%s %d" % [a.advisor.role, a.picks.size()]))))
	while not gs2.game_over:
		var before := _keys(gs2)
		for q in 3:
			Ai.plan(gs2, q)
		var after := _keys(gs2)
		for q in 3:
			for k in after[q]:
				if not before[q].has(k) and Rules.ACTIONS[k.split("|")[1]].group == "shadow":
					shadow[q] += 1
				if not before[q].has(k) and info_war.has(k.split("|")[1]):
					info_war[k.split("|")[1]] += 1
			max_visits[q] = maxi(max_visits[q], gs2.running(q, "visit"))
		gs2.end_turn()
		max_tariffs[0] = maxi(max_tariffs[0], gs2.level_of(1, gs2.power_country[0], "tariffs"))
		max_tariffs[1] = maxi(max_tariffs[1], gs2.level_of(0, gs2.power_country[1], "tariffs"))
		for item in gs2.news:
			if item.text.find("unveils a new generation") >= 0 or item.text.find("builds up its cyber units") >= 0:
				capability_news += 1
			for k in 3:
				for key in SIG_KEYS[k]:
					if item.text.find(key) >= 0:
						sig_news[k] += 1
			for key in events:
				if item.text.find(key) >= 0:
					events[key] += 1
			for key in grey_events:
				if item.text.find(key) >= 0:
					grey_events[key] += 1
		for q in 3:
			if gs2.funds[q] < 0 or gs2.funds[q] > Rules.FUND_CAP:
				funds_ok = false
			budget_hits += gs2.budget_hit[q]
			for i in gs2.actions[q]:
				if gs2.is_power(i):
					for aid in gs2.actions[q][i]:
						if not (Rules.ACTIONS[aid].get("powers_only", false) or Rules.ACTIONS[aid].get("allow_powers", false)):
							illegal.append(aid)
	var ms := Time.get_ticks_msec() - t0
	var bad := 0
	for c in gs2.countries:
		for p in 3:
			if is_nan(c.align[p]) or c.align[p] < -100.0 or c.align[p] > 100.0:
				bad += 1
	check(bad == 0, "40 quarters with three AI powers: all alignments valid")
	check(gs2.turn == 40 and gs2.game_over, "game ends after 2035 Q4")
	check(ms / 40.0 < 400.0, "turn speed %.0f ms per quarter" % (ms / 40.0))
	var acts := [0, 0, 0]
	for p in 3:
		for i in gs2.actions[p]:
			acts[p] += gs2.actions[p][i].size()
	print("    end standing US %.1f  China %.1f  Russia %.1f" % gs2.standing)
	print("    active actions at the end: US %d  China %d  Russia %d" % acts)
	print("    events over 10 years: %s" % str(events))
	check(acts[0] > 0 and acts[1] > 0 and acts[2] > 0, "every AI power is active")
	var visit_ok := true
	for q in 3:
		if max_visits[q] > (6 if gs2.has_tech(q, "summits") else 4):
			visit_ok = false
	check(visit_ok, "no power runs more visit programmes than its cap (4, or 6 with Summit diplomacy) (max %s)" % str(max_visits))
	var done := [gs2.researched[0].size(), gs2.researched[1].size(), gs2.researched[2].size()]
	check(done[0] >= 6 and done[1] >= 6 and done[2] >= 3, "the AI powers research along their plans (nodes by 2035: US %d, China %d, Russia %d)" % done)
	check(capability_news > 0, "regional powers improve their drones and cyber units (%d upgrades in 10 years)" % capability_news)
	check(sig_news[0] >= 1 and sig_news[1] >= 1 and sig_news[2] >= 1, "each AI power fires its signature moves (US %d, China %d, Russia %d over 10 years)" % sig_news)
	check(shadow[0] >= 1 and shadow[2] >= 1 and shadow[0] + shadow[1] + shadow[2] >= 3, "the AIs use Shadow moves, the US included (US %d, China %d, Russia %d)" % shadow)
	print("    revolutions with three active powers: %d" % events["Revolution"])
	check(funds_ok, "covert funds always stay between 0 and %d" % Rules.FUND_CAP)
	check(budget_hits > 0, "the trade war and hacking cost the powers Influence (%d IP over 10 years)" % budget_hits)
	check(illegal.is_empty(), "great powers only face trade wars, hacking and cyber theft %s" % str(illegal))
	check(grey_events.values().reduce(func(a, b): return a + b, 0) > 0, "grey-zone events happen: %s" % str(grey_events))
	var both_close_end := _both_close(gs2)
	check(both_close_end <= both_close_start + 3, "few countries become close allies of rival powers at once (%d at start, %d at end)" % [both_close_start, both_close_end])
	check(info_war.fake_news >= 1 and info_war.counter_info >= 1, "the AIs use fake news and counter-disinformation %s" % str(info_war))
	check(max_tariffs[0] == 3 and max_tariffs[1] <= 2, "China (strong at trade wars) escalates to level 3, the US matches up to 2 (China %d, US %d)" % max_tariffs)
	_profiles()
	_research(map)
	_signature(map)
	_exposed_ops(map)
	_cyber_defence(map)
	_warning_signs(map)
	_regional_backers(map)
	_information_war(map)
	_standoffs(map)
	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


## v0.2.7 power profiles: strengths are cheaper and stronger, weaknesses weaker.
func _profiles() -> void:
	var cheap: bool = Rules.action_cost(1, "loan", 1) < Rules.action_cost(0, "loan", 1) and Rules.action_cost(0, "treaty", 1) < Rules.action_cost(1, "treaty", 1)
	var strong: bool = Rules.effect(2, "fake_news") == 1.5 and Rules.effect(0, "fake_news") == 0.75 and Rules.effect(1, "tariffs") == 1.5 \
		and Rules.effect(0, "arms_rebels") == 1.5 and Rules.effect(1, "arms_rebels") == 0.75 and Rules.effect(2, "aid") == 0.75 and Rules.effect(0, "aid") == 1.0
	var covert: bool = Rules.expose_mult(2, "info") < 1.0 and Rules.expose_mult(0, "fake_news") > 1.0
	check(cheap and strong and covert, "power profiles: strengths cheaper and 50% stronger, weaknesses 25% weaker, covert strengths harder to expose")


## v0.2.8 research: points, targets, prerequisites, discounts and unlocked actions.
func _research(map) -> void:
	var g = _fresh(map, 5)
	var income: int = g.research_income(0)
	g.end_turn()
	var accrues: bool = g.rp[0] == income and income >= 6 and g.research_income(2) <= 4
	var locked_req: bool = g.can_research(0, "export_controls") != ""
	g.rp[0] = 0
	var saving: String = g.research(0, "supply_chains")
	var targeted: bool = g.research_target[0] == "supply_chains" and not g.has_tech(0, "supply_chains")
	g.rp[0] = 100
	g.end_turn()   # the target unlocks automatically once affordable
	var auto: bool = g.has_tech(0, "supply_chains") and g.research_target[0] == ""
	var discount: bool = g.research_cost(1, "supply_chains") < g.research_cost(0, "supply_chains")
	check(accrues and locked_req and saving.begins_with("Saving up") and targeted and auto and discount,
		"research: points each quarter (US %d, Russia %d), prerequisites, saving-up targets, cheaper nodes for strengths" % [income, g.research_income(2)])
	var x := -1
	for c in g.countries:
		if c.id == "MEX":
			x = c.i
	var before: String = g.can_act(0, g.power_country[1], "export_controls", 1)
	g.research(0, "export_controls")
	var after: String = g.can_act(0, g.power_country[1], "export_controls", 1)
	var visit_cost: int = g.action_cost(0, "visit", 1)
	g.rp[0] = 100
	g.research(0, "dev_bank")
	g.research(0, "bot_farms")
	var cheaper: bool = g.action_cost(0, "aid", 2) == Rules.ACTIONS.aid.cost[1] - 1
	var stronger: bool = is_equal_approx(g.effect(0, "info"), 1.25)
	check(before.begins_with("Needs research") and after == "" and cheaper and stronger and visit_cost == 1,
		"researched nodes unlock new actions (export controls) and upgrade others (aid 1 IP cheaper, campaigns 25% stronger)")


## v0.2.9 signature moves: exclusive, researched, recharging heavy hitters.
func _signature(map) -> void:
	var g = _fresh(map, 9)
	var x := -1
	for c in g.countries:
		if c.id == "MEX":
			x = c.i
	var not_china: String = g.can_act(1, x, "swap_lines", 1)
	var unresearched: String = g.can_act(0, x, "swap_lines", 1)
	g.rp[0] = 100
	g.research(0, "swap_lines")
	var fired: String = g.set_action(0, x, "swap_lines", 1)
	g.end_turn()
	var cooling: String = g.can_act(0, x, "swap_lines", 1)
	while g.turn < 6:
		g.end_turn()
	var ready: String = g.can_act(0, x, "swap_lines", 1)
	check(not_china == "This is a US signature move." and unresearched.begins_with("Needs research") and fired == "" \
		and cooling.begins_with("Recharging: ready again in 5") and ready == "" and g.research_cost(0, "swap_lines") == 15,
		"signature moves: one power's own, need research, recharge for 6 quarters (\"%s\")" % cooling)
	var a = _fresh(map, 9)
	var b = _fresh(map, 9)
	a.rp[1] = 100
	a.research(1, "rare_earth")
	var ban: String = a.set_action(1, a.power_country[0], "rare_earth", 1)
	a.end_turn()
	b.end_turn()
	check(ban == "" and a.budget[0] <= b.budget[0] - 2, "China's rare-earth ban cuts the US budget (US %d IP vs %d without)" % [a.budget[0], b.budget[0]])


## v0.2.10: the AI shuts down an exposed operation and leaves it alone for a year.
func _exposed_ops(map) -> void:
	var g = _fresh(map, 13)
	var x := -1
	for c in g.countries:
		if c.id == "DEU":
			x = c.i
	g.set_action(2, x, "fake_news", 1)
	g.actions[2][x].fake_news["known"] = true   # as if exposed and pinned on Russia
	Ai._drop_exposed(g, 2)
	var dropped: bool = g.level_of(2, x, "fake_news") == 0
	var burned: bool = Ai._burned(g, 2, x, "fake_news")
	g.turn += 4
	var cleared: bool = not Ai._burned(g, 2, x, "fake_news")
	check(dropped and burned and cleared and g.research_income(2) == 4,
		"the AI shuts down an exposed operation and leaves it for a year; Russia researches %d a quarter (+1 bonus)" % g.research_income(2))


## v0.2.11 fix: your own cyber defence protects against the other powers only.
func _cyber_defence(map) -> void:
	var g = _fresh(map, 17)
	var x := -1
	for c in g.countries:
		if c.id == "MEX":
			x = c.i
	var set_ok: String = g.set_action(0, x, "cyber_defence", 1)
	check(set_ok == "" and not g.defended(x, 0) and g.defended(x, 1) and g.defended(x, 2) and g.defended(x),
		"cyber defence protects against the other powers, never against its own sponsor")


## v0.2.12: warning signs of disinformation, the AI's defence and its retaliation.
func _warning_signs(map) -> void:
	var g = _fresh(map, 19)
	var x := -1
	var pk := -1
	for c in g.countries:
		if c.id == "MEX":
			x = c.i
		if c.id == "PAK":
			pk = c.i
	g.set_action(2, x, "fake_news", 1)   # Russia targets Mexico, where the US is liked
	var noticed := false
	var told := false
	for k in 4:
		g.end_turn()
		for item in g.news:
			if item.text.begins_with("Signs of a disinformation campaign in Mexico"):
				told = true
		if g.suspects(0, x) or g.knows(0, 2, x, "fake_news"):
			noticed = true
			break
	check(noticed and (told or g.knows(0, 2, x, "fake_news")), "warning signs: a hidden fake news campaign is noticed within a year (suspicion %d)" % int(g.suspicion[0].get(x, 0.0)))
	var h = _fresh(map, 19)
	h.set_action(2, pk, "fake_news", 1)
	h.suspicion[1][pk] = 40.0             # China sees signs in Pakistan
	h.funds[1] = 10
	Ai._defend(h, 1)
	check(h.level_of(1, pk, "counter_info") > 0 or h.spied(1, pk), "the AI defends against warning signs (China in Pakistan: counter-disinformation or espionage)")
	var t0: int = h.level_of(1, h.power_country[0], "tariffs")
	h.grievances[1].append({"by": 0, "turn": h.turn, "i": pk, "answered": false})
	Ai._answer(h, 1)
	var t1: int = h.level_of(1, h.power_country[0], "tariffs")
	h.grievances[1].append({"by": 0, "turn": h.turn, "i": pk, "answered": false})
	Ai._answer(h, 1)
	var t2: int = h.level_of(1, h.power_country[0], "tariffs")
	var china_hack: int = h.level_of(1, h.power_country[0], "hack")
	h.grievances[0].append({"by": 1, "turn": h.turn, "i": pk, "answered": false})
	Ai._answer(h, 0)
	var us_hack: int = h.level_of(0, h.power_country[1], "hack")
	check(t1 == t0 + 1 and t2 == t1 + 1 and china_hack == 2 and us_hack == 2,
		"the AI retaliates for exposed disinformation with its strength: China tariffs %d -> %d -> %d plus a hacking strike on a repeat; the US a hacking strike" % [t0, t1, t2])


## v0.2.13: regional rebel backers step up when their side is in the fight, the
## government's backers answer, and a revolution hands the backers to the new government.
func _regional_backers(map) -> void:
	var g = _fresh(map, 23)
	var cod := -1
	for c in g.countries:
		if c.id == "COD":
			cod = c.i
	var c: Dictionary = g.countries[cod]
	var has_rwanda: bool = (c.reg_backers as Array).any(func(b): return b.patron == "RWA")
	var has_gov: bool = not (c.reg_gov as Array).is_empty()
	c.rebel_strength = 0.7 * c.gov_strength   # rebels in the fight but not winning
	var stepped := false
	for k in 40:
		g._regional_backers()
		if (c.reg_backers as Array).any(func(b): return b.patron == "RWA" and b.level > b.start):
			stepped = true
			break
	var capped: bool = (c.reg_backers as Array).all(func(b): return b.level <= mini(3, b.start + 1))
	g._revolution(cod)
	var switched: bool = (c.reg_backers as Array).is_empty() and (c.reg_gov as Array).any(func(b): return b.patron == "RWA") and c.other_group_backing == 0.0
	check(has_rwanda and has_gov and stepped and capped and switched,
		"regional backers: Rwanda steps up for M23 in DR Congo (at most one level), and after a revolution backs the new government")


## v0.3.0: standoffs, credibility, mediation, war and World Tension.
func _standoffs(map) -> void:
	var g = _fresh(map, 21)
	# the non-power country each power cares most about, and one nobody cares about
	var best := [-1, -1, -1]
	var quiet := -1
	for i in g.scored:
		if g.is_power(i):
			continue
		var cs := [Standoffs.care(g, 0, i), Standoffs.care(g, 1, i), Standoffs.care(g, 2, i)]
		for q in 3:
			if best[q] < 0 or cs[q] - cs[(q + 1) % 3] - cs[(q + 2) % 3] > Standoffs.care(g, q, best[q]) - Standoffs.care(g, (q + 1) % 3, best[q]) - Standoffs.care(g, (q + 2) % 3, best[q]):
				best[q] = i
		if cs.max() < Rules.MIN_CARE and (quiet < 0 or g.countries[i].weight > g.countries[quiet].weight):
			quiet = i
	var us_land: int = best[0]
	var us_name: String = g.countries[us_land].name
	check(Standoffs.challenger_for(g, 1, us_land, "troops") == 0 and Standoffs.challenger_for(g, 1, us_land, "aid") == -1
		and Standoffs.challenger_for(g, 1, g.power_country[0], "rare_earth") == -1 and (quiet < 0 or Standoffs.challenger_for(g, 1, quiet, "troops") == -1),
		"who objects: the US to Chinese troops in %s; nobody to aid, to moves on a power's own soil, or in %s" % [us_name, g.countries[quiet].name if quiet >= 0 else "-"])

	# the computer backs down where it cares little and never chooses war
	g.actions[1][us_land] = {"troops": {"level": 1, "streak": 0, "started": g.turn}}
	var sd: Dictionary = Standoffs.start(g, 0, 1, us_land, "troops")
	var weak: String = Standoffs.ai_choice(g, sd, 1)
	sd.step = 5
	var at5: String = Standoffs.ai_choice(g, sd, 1)
	check(weak == "back" and at5 == "back", "China backs down over %s at the quiet word (%s) and at Strategic alert (%s)" % [us_name, weak, at5])

	# backing down after Sanctions threat: prestige, credibility, the world tilts, the move is called off
	sd.step = 3
	sd.turn_of = 1
	var k: int = best[2]
	var before := [g.prestige[1], g.countries[k].align[0], g.countries[k].align[1], g.credibility[0]]
	Standoffs.respond(g, sd, "back")
	var bonus := 5.0 if g.countries[us_land].treaty[0] >= 2 else 0.0
	check(sd.over and sd.winner == 0 and is_equal_approx(g.prestige[1], before[0] - sd.at_risk * 0.5) and g.credibility[1] == 50.0
		and is_equal_approx(g.credibility[0], minf(100.0, before[3] + 3.0 + bonus)) and absf(g.countries[k].align[0] - before[1] - 1.5) < 0.01
		and absf(g.countries[k].align[1] - before[2] + 0.75) < 0.01 and g.level_of(1, us_land, "troops") == 0,
		"China backs down at Sanctions threat: -%.1f Standing, credibility 60 -> %d, %s tilts 1.5 towards the US, troops called off" % [sd.at_risk * 0.5, int(g.credibility[1]), g.countries[k].name])

	# mediation scales the move back and both pay 30%
	var m = _fresh(map, 22)
	m.actions[1][us_land] = {"troops": {"level": 1, "streak": 0, "started": m.turn}}
	var sm: Dictionary = Standoffs.start(m, 0, 1, us_land, "troops")
	sm.step = 3
	sm.mediation = true
	sm.mediator = "the UN"
	var wt0: float = m.world_tension
	var p0 := [m.prestige[0], m.prestige[1]]
	Standoffs.respond(m, sm, "mediate")
	var share: float = 0.3 * sm.at_risk * 0.5
	check(sm.over and sm.winner == -1 and m.level_of(1, us_land, "troops") == 0 and is_equal_approx(m.prestige[0], p0[0] - share)
		and is_equal_approx(m.prestige[1], p0[1] - share) and is_equal_approx(m.world_tension, wt0 - 10.0),
		"mediation: the move is scaled back, both pay %.1f, World Tension %d -> %d" % [share, int(wt0), int(m.world_tension)])

	# you ask for mediation: a determined computer refuses and you still have to choose
	var h = _fresh(map, 23)
	h.ai_enabled = true
	h.actions[1][us_land] = {"troops": {"level": 1, "streak": 0, "started": h.turn}}
	h.credibility[0] = 1.0
	var sh: Dictionary = Standoffs.start(h, 0, 1, us_land, "troops")
	sh.step = 3
	sh.turn_of = 0
	sh.mediation = true
	sh.mediator = "the UN"
	Standoffs.respond(h, sh, "mediate")
	check(not sh.over and not sh.mediation and sh.turn_of == 0 and sh.get("refused_by", -1) == 1,
		"China, seeing a bluff (your credibility 1), refuses mediation and you must still choose")

	# war: standing firm at Strategic alert; accidents only when a person is involved
	var w = _fresh(map, 24)
	w.actions[1][us_land] = {"troops": {"level": 1, "streak": 0, "started": w.turn}}
	var sw: Dictionary = Standoffs.start(w, 0, 1, us_land, "troops")
	sw.step = 5
	Standoffs.respond(w, sw, "firm")
	check(w.nuclear_war and w.game_over and sw.step == 6, "standing firm at Strategic alert means war and the game ends")
	var wars := [0, 0]
	for mode in 2:
		for n in 300:
			var a = _fresh(map, 300 + n)
			a.ai_enabled = mode == 1
			a.world_tension = 100.0
			a.actions[1][us_land] = {"troops": {"level": 1, "streak": 0, "started": a.turn}}
			var sa: Dictionary = Standoffs.start(a, 0, 1, us_land, "troops")
			sa.step = 4
			sa.turn_of = 0
			Standoffs.respond(a, sa, "firm")
			if a.nuclear_war:
				wars[mode] += 1
	check(wars[0] == 0 and wars[1] >= 15 and wars[1] <= 60, "accidents at Strategic alert (World Tension 100, 12%%): %d of 300 between computers, %d of 300 with you" % wars)

	# World Tension: troops add 5, it decays by 4 a quarter but not below 10
	var t1 = _fresh(map, 25)
	var t2 = _fresh(map, 25)
	t1.world_tension = 40.0
	t2.world_tension = 40.0
	t1.actions[0][quiet if quiet >= 0 else us_land] = {"troops": {"level": 1, "streak": 0, "started": t1.turn}}
	t1.end_turn()
	t2.end_turn()
	var t3 = _fresh(map, 26)
	t3.world_tension = 11.0
	for n in 4:
		t3.end_turn()
	check(t1.world_tension - t2.world_tension >= 5.0 and t2.world_tension <= 36.0 + 10.0 and t3.world_tension >= 10.0,
		"World Tension: troops +%d, a quiet quarter 40 -> %d, never decays below 10 (%d)" % [int(t1.world_tension - t2.world_tension), int(t2.world_tension), int(t3.world_tension)])

	# the computer objects to your troops where it cares; you may challenge one rival move a quarter
	var y = _fresh(map, 27)
	y.ai_enabled = true
	var cn_land: int = best[1]
	y.actions[0][cn_land] = {"troops": {"level": 1, "streak": 0, "started": y.turn}}
	var against: Array = y.challenges_to_player()
	y.actions[1][us_land] = {"troops": {"level": 1, "streak": 0, "started": y.turn - 1}}
	var can: int = y.challengeable(us_land).size()
	y.challenge(us_land, 1, "troops")
	check(not against.is_empty() and against[0].mover == 0 and can == 1 and y.challengeable(us_land).is_empty(),
		"%s objects to your troops in %s; you may challenge one rival move a quarter" % [Rules.POWER_NAMES[against[0].challenger] if not against.is_empty() else "nobody", y.countries[cn_land].name])


func _fresh(map, seed_value: int):
	var g := GameState.new()
	g.setup(map, 0, seed_value)
	g.ai_enabled = false
	return g


## v0.2.5: information campaigns, counter-disinformation and espionage, in Mexico.
func _information_war(map) -> void:
	var x := -1
	var probe = _fresh(map, 11)
	for c in probe.countries:
		if c.id == "MEX":
			x = c.i
	# 1. a hidden information campaign nudges the country towards its sponsor
	var a = _fresh(map, 11)
	var b = _fresh(map, 11)
	var why: String = a.set_action(0, x, "info", 1)
	a.end_turn()
	b.end_turn()
	var exposed: bool = a.actions[0][x].info.get("exposed_turn", -99) == 0
	var da: float = a.countries[x].align[0]
	var db: float = b.countries[x].align[0]
	check(why == "" and ((not exposed and da > db + 0.3) or (exposed and da < db)),
		"a hidden information campaign nudges the country towards you (Mexico: US %+.2f vs %+.2f without%s)" % [da, db, ", but it was exposed" if exposed else ""])
	# 2. counter-disinformation halves a rival campaign's erosion
	var r := []
	for k in 4:
		r.append(_fresh(map, 11))
	r[0].set_action(2, x, "info", 1)
	r[0].set_action(0, x, "counter_info", 1)
	r[1].set_action(2, x, "info", 1)
	r[2].set_action(0, x, "counter_info", 1)
	for g in r:
		g.end_turn()
	var saved: float = (r[0].countries[x].align[0] - r[1].countries[x].align[0]) - (r[2].countries[x].align[0] - r[3].countries[x].align[0])
	check(saved > 0.4, "counter-disinformation halves a rival campaign's damage (US alignment in Mexico saved %.2f a quarter)" % saved)
	# 3. rival covert moves stay hidden until espionage (or exposure) reveals them
	var k2 = _fresh(map, 11)
	k2.set_action(2, x, "info", 1)
	var c2: Dictionary = k2.countries[x]
	var hidden: bool = not k2.knows(0, 2, x, "info") and k2.known_ops(0, x).is_empty() \
		and Ai._campaign_pressure(k2, 0, c2, true) == 0.0 and Ai._campaign_pressure(k2, 0, c2, false) > 0.0 and k2.rival_plans(0, x).is_empty()
	var spy: String = k2.set_action(0, x, "hack", 1)
	var seen: bool = spy == "" and k2.knows(0, 2, x, "info") and k2.known_ops(0, x).size() == 1 and Ai._campaign_pressure(k2, 0, c2, true) > 0.0
	check(hidden and seen, "rival covert moves stay hidden from you and your advisors until espionage reveals them")
	var plans: Array = k2.rival_plans(0, x)
	check(plans.size() >= 1, "espionage reveals rivals' likely next moves (Mexico: %s)" % ", ".join(PackedStringArray(plans.map(func(pl): return "%s %s" % [Rules.POWER_SHORT[pl[0]], pl[1]]))))
	var adv: Array = Ai.advise(k2, 0, x)
	var counters: bool = adv.any(func(e): return (e.picks as Array).any(func(pk): return pk.aid == "counter_info"))
	check(counters, "with espionage the advisors recommend countering a known rival campaign")


func _both_close(gs) -> int:
	var n := 0
	for i in gs.scored:
		var a: Array = gs.countries[i].align
		if (a[0] >= 60.0 and a[1] >= 60.0) or (a[0] >= 60.0 and a[2] >= 60.0):
			n += 1
	return n


func _keys(gs) -> Array:
	var out := [{}, {}, {}]
	for q in 3:
		for i in gs.actions[q]:
			for aid in gs.actions[q][i]:
				out[q]["%d|%s" % [i, aid]] = gs.actions[q][i][aid].level
	return out


## Same inputs as tools/mechanics_sim.py scenarios 1 and 2 must give the same answers.
func _formula_port() -> void:
	var q1 := _quarters_until(-20.0, -10.0, 25.0, 10.0, [["sanctions", 2], ["pressure", 1]], "lower_middle", func(a): return a <= -60.0)
	check(q1 == 4, "scenario 1 (Cool to Hostile) = %d quarters (Python test bench: 4)" % q1)
	var q2 := _quarters_until(-70.0, -50.0, 10.0, 25.0, [["aid", 2], ["trade", 1], ["visit", 1]], "lower_middle", func(a): return a > -30.0)
	check(q2 == 9, "scenario 2 (Hostile to Cool) = %d quarters (Python test bench: 9)" % q2)


func _quarters_until(a: float, mem: float, trade: float, threat: float, acts: Array, income: String, done: Callable) -> int:
	var streak := 0
	for q in range(1, 41):
		var sanc := 0
		for x in acts:
			if x[0] == "sanctions":
				sanc = x[1]
		var t := {"values": 0.0, "trade": trade - 25.0 * sanc, "security": 0.0, "threat": threat, "memory": mem,
			"camp": 0.0, "patronage": 0, "residual": 0.0}
		var total := 0.0
		for x in acts:
			var spec: Dictionary = Rules.ACTIONS[x[0]]
			var need: float = Rules.NEED_ECONOMIC[income] if spec.need == "economic" else 1.0
			total += Rules.impulse(float(spec.base[x[1] - 1]), need, streak, a)
		var na := clampf(a + Rules.DRIFT * (Rules.target(t) - a) + total, -100.0, 100.0)
		mem = Rules.next_memory(mem, total, 0, false)
		a = na
		streak += 1
		if done.call(a):
			return q
	return -1
