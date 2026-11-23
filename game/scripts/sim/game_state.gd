extends RefCounted
## Rush of Power v0.3.0 - the state of the world and the quarterly turn.
##
## Holds every country's state, every power's actions, budgets and Standing,
## and resolves a quarter (DESIGN 3): rival moves, relationships, economies,
## stability, insurgencies, coups, elections, and the news for the briefing.

const Rules = preload("res://scripts/sim/rules.gd")
const Ai = preload("res://scripts/sim/ai.gd")
const Standoffs = preload("res://scripts/sim/standoffs.gd")

const DATA_PATH := "res://data/countries_2026.json"
const LAST_TURN := 40
const BASE_GROWTH := {"high": 1.8, "upper_middle": 3.2, "lower_middle": 4.5, "low": 4.0}
const REBEL_BASE := [0.0, 0.5, 2.0, 3.5, 5.0]
## Foreign-backed groups whose kind matches one of these are breakaway regions
## (a frozen conflict that weakens the state) rather than rebels who can take the capital.
const BREAKAWAY_WORDS := ["breakaway", "separatist", "secession", "transnistria", "abkhazia", "ossetia", "srpska", "polisario", "sadr", "somaliland", "northern cyprus", "trnc", "donbas"]

var map                                  ## MapData (names, regions, shapes)
var player := 0
var turn := 0                            ## 0 = 2026 Q1
var countries: Array = []                ## same order as map.countries
var power_country := [-1, -1, -1]        ## map index of each power
var scored := PackedInt32Array()         ## countries that count towards Standing
var standing := [0.0, 0.0, 0.0]
var start_standing := [0.0, 0.0, 0.0]
var prestige := [0.0, 0.0, 0.0]          ## Standing won/lost outside alignments (exposures, scandals)
var budget := [0, 0, 0]
var assertive: Array = []
var actions := [{}, {}, {}]              ## power -> {country index: {action id: {level, streak, started}}}
var news: Array = []
var breakdown: Array = []                ## [[country index, change]] for the player's last quarter
var history: Array = []
var game_over := false
var ai_enabled := true                  ## tests can switch the rival AI off
var funds := [0, 0, 0]                   ## covert fund (v0.2.3), pays for grey-zone operations
var budget_hit := [0, 0, 0]              ## Influence lost this quarter to trade wars and hacking
var tension := {}                        ## "a|b" -> 0..100 between two smaller countries
var crypto_income := [0, 0, 0]
var rp := [0, 0, 0]                      ## research points banked (v0.2.8)
var researched := [{}, {}, {}]           ## power -> {node id: turn researched}
var research_target := ["", "", ""]      ## node a power is saving up for
var tech := [{}, {}, {}]                 ## power -> {action id: {cost_add, cost_mult, effect, expose}}
var ready_at := [{}, {}, {}]             ## power -> {action id: turn it can be used again} (v0.2.9 cooldowns)
var power_timed := [[], [], []]          ## power -> [{kind, amount, until}] lasting effects of signature moves
var stopped := [{}, {}, {}]              ## power -> {"i|aid": {streak, until}}: fatigue remembered after stopping
var suspicion := [{}, {}, {}]            ## power -> {country: 0..100} suspected disinformation against it (v0.2.12)
var grievances := [[], [], []]           ## power -> [{by, turn, i, answered}] exposed campaigns against it
var retaliations := [0, 0, 0]            ## times each power has retaliated (for testing and stats)
# v0.3.0: standoffs, credibility and World Tension (DESIGN 6)
var credibility := [Rules.CREDIBILITY_START, Rules.CREDIBILITY_START, Rules.CREDIBILITY_START]
var world_tension := Rules.WORLD_TENSION_START
var nuclear_war := false                 ## the game ended in war (nobody wins)
var standoff_count := 0
var standoff_results: Array = []         ## [{step, winner, loser, turn}]
var avg_weight := 5.0
var player_challenged := -1             ## the quarter you last challenged a rival's move
var carried_news: Array = []            ## standoff news from your turn, for the next briefing
var _turning := false
var rng := RandomNumberGenerator.new()
var sources: Array = []
var error := ""


# --- set-up ------------------------------------------------------------------------
func setup(map_data, player_power: int, seed_value: int = 0) -> bool:
	map = map_data
	player = player_power
	assertive = Rules.START_ASSERTIVENESS.duplicate()
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		error = "Could not read " + DATA_PATH
		return false
	sources = parsed.get("sources", [])
	var data: Dictionary = parsed["countries"]
	for p in 3:
		power_country[p] = map.index_of(Rules.POWERS[p])
	for m in map.countries:
		countries.append(_make_country(m, data.get(m["id"], {})))
	for i in countries.size():
		if not power_country.has(i):
			scored.append(i)
	for i in countries.size():
		var c: Dictionary = countries[i]
		for p in 3:
			var home: Rect2 = map.countries[power_country[p]]["home_bbox"]
			c.prox[p] = clampf(1.0 - _rect_gap(c.box, home) / 700.0, 0.0, 1.0)
			if (c.breakaway_patrons as Array).has(Rules.POWERS[p]):
				c.prox[p] = maxf(c.prox[p], 0.8)   # a foothold next door
	for i in countries.size():
		var c: Dictionary = countries[i]
		var others := []
		for j in countries.size():
			if j != i and not power_country.has(j):
				others.append([c.anchor.distance_squared_to(countries[j].anchor), j])
		others.sort_custom(func(a, b): return a[0] < b[0])
		c.near = others.slice(0, 6).map(func(x): return x[1])
	_recompute_weights()
	_update_patronage()
	# Calibrate: each relationship starts at rest at its 1 January 2026 value.
	for i in scored:
		var c: Dictionary = countries[i]
		for p in 3:
			var t := Rules.target(terms(c, p))
			c.residual[p] = clampf(c.align[p] - t, -80.0, 80.0)
	# Existing US-China tariffs carry over into 2026 (level 1 each way).
	actions[0][power_country[1]] = {"tariffs": {"level": 1, "streak": 0, "started": -1}}
	actions[1][power_country[0]] = {"tariffs": {"level": 1, "streak": 0, "started": -1}}
	funds = Rules.FUND_INCOME.duplicate()
	_initial_strengths()
	_recompute_standing_and_budget()
	start_standing = standing.duplicate()
	history.append(standing.duplicate())
	_opening_news()
	return true


func _make_country(m: Dictionary, d: Dictionary) -> Dictionary:
	var conflict := int(d.get("conflict", 0))
	var income := Rules.income_key(m.get("income", ""))
	var regime: String = d.get("regime", "hybrid")
	var c := {
		"i": m["index"], "id": m["id"], "name": m["name"], "name_long": m["name_long"],
		"region": m.get("region_name", ""), "region_index": m.get("region_index", -1), "box": m["home_bbox"],
		"gdp": float(d.get("gdp_usd", maxf(0.0, m["gdp_musd"]) * 1e6)), "pop": float(d.get("pop", maxf(0.0, m["pop"]))),
		"income": income, "regime": regime, "orientation": d.get("orientation", "none"),
		"memberships": d.get("memberships", []),
		"treaty": [int(d.get("treaty_us", 0)), int(d.get("treaty_cn", 0)), int(d.get("treaty_ru", 0))],
		"trade": [float(d.get("trade_us", 10)), float(d.get("trade_cn", 15)), float(d.get("trade_ru", 2))],
		"align": [float(d.get("align_us", 0)), float(d.get("align_cn", 0)), float(d.get("align_ru", 0))],
		"memory": [0.0, 0.0, 0.0], "residual": [0.0, 0.0, 0.0], "prox": [0.0, 0.0, 0.0],
		"patronage": [0, 0, 0], "static_patron": [0, 0, 0], "group_backers": [0, 0, 0],
		"other_gov_backing": 0.0, "other_group_backing": 0.0, "backing": d.get("foreign_backing", []), "reg_backers": [], "reg_gov": [],
		"forces": d.get("foreign_forces", []), "conflict": conflict, "nuclear": bool(d.get("nuclear", false)),
		"milex": float(d.get("milex_bn", 0.0)), "resources": d.get("resources", []),
		"chokepoint": d.get("chokepoint", null), "leaders": d.get("leaders", null),
		"growth": BASE_GROWTH[income], "weight": 0.0, "rebel_quarters": 0, "conflict_hold": 0,
		"gov_strength": 0.0, "rebel_strength": 0.0, "rebel_base": REBEL_BASE[conflict], "breakaway": false, "breakaway_patrons": [],
		"anchor": m["anchor"], "near": [], "cable_quarters": 0, "cable_hit": 0.0, "tariff_hit": 0.0, "cyber_theft": int(d.get("cyber_theft", 0)),
		"milex_start": float(d.get("milex_bn", 0.0)), "power_growth": 0.0,
		"cap_drones": int(d.get("drones", 0)), "cap_drones_max": int(d.get("drones_max", 0)),
		"cap_cyber": int(d.get("cyber", 0)), "cap_cyber_max": int(d.get("cyber_max", 0)),
		"timed": [],
		"election": _election_turn(d.get("next_election", null), regime),
	}
	c.stability = clampf(70.0 - 11.0 * conflict + {"high": 10.0, "upper_middle": 4.0, "lower_middle": 0.0, "low": -6.0}[income], 8.0, 95.0)
	for b in c.backing:
		var level := clampi(int(b.get("level", 1)), 1, 3)
		var kind := str(b.get("kind", ""))
		var is_group := kind.begins_with("group:")
		var pi := Rules.POWERS.find(str(b.get("patron", "")))
		if is_group and _is_breakaway(kind):
			c.breakaway = true
			c.breakaway_patrons.append(str(b.get("patron", "")))
			continue
		if pi >= 0:
			if is_group:
				c.group_backers[pi] = maxi(c.group_backers[pi], level)
			else:
				c.static_patron[pi] = maxi(c.static_patron[pi], level)
		elif is_group:
			c.other_group_backing += level
			c.reg_backers.append({"patron": str(b.get("patron", "")), "level": level, "start": level, "kind": kind.trim_prefix("group:").strip_edges()})
		else:
			c.other_gov_backing += level
			c.reg_gov.append({"patron": str(b.get("patron", "")), "level": level, "start": level})
	return c


static func _is_breakaway(kind: String) -> bool:
	var k := kind.to_lower()
	for word in BREAKAWAY_WORDS:
		if k.find(word) >= 0:
			return true
	return false


func _election_turn(value, regime: String) -> int:
	if regime == "autocracy":
		return -1
	var t := -1
	if value is String and value.length() >= 7:
		var y := int(value.substr(0, 4))
		var mth := int(value.substr(5, 2))
		t = (y - 2026) * 4 + (mth - 1) / 3
	if t < 1:
		t = rng.randi_range(2, 16)
	return t


static func _rect_gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return sqrt(dx * dx + dy * dy)


# --- queries used by the UI ------------------------------------------------------
func date_text(t: int = -1) -> String:
	if t < 0:
		t = turn
	return "%d Q%d" % [2026 + t / 4, t % 4 + 1]


func is_power(i: int) -> bool:
	return power_country.has(i)


func level_of(p: int, i: int, action_id: String) -> int:
	var acts: Dictionary = actions[p].get(i, {})
	return acts[action_id].level if acts.has(action_id) else 0


func running(p: int, aid: String) -> int:
	var n := 0
	for i in actions[p]:
		if actions[p][i].has(aid):
			n += 1
	return n


func committed(p: int, currency: String = "ip") -> int:
	var total := 0
	for i in actions[p]:
		for aid in actions[p][i]:
			var e: Dictionary = actions[p][i][aid]
			if Rules.currency(aid) != currency:
				continue
			if Rules.ACTIONS[aid].get("one_off", false) and e.started != turn:
				continue
			total += action_cost(p, aid, e.level)
	return total


func committed_funds(p: int) -> int:
	return committed(p, "funds")


## Names for an action's levels, where they mean something other than "more".
func level_names(p: int, i: int, aid: String) -> Array:
	var spec: Dictionary = Rules.ACTIONS[aid]
	if spec.has("level_names"):
		return spec.level_names
	if spec.get("false_flag", false):
		var rivals := range(3).filter(func(q): return q != p)
		var j := scapegoat(p, i)
		return ["No false flag", "False flag: blame " + Rules.POWER_SHORT[rivals[0]], "False flag: blame " + Rules.POWER_SHORT[rivals[1]],
			"False flag: blame " + (countries[j].name if j >= 0 else "a neighbour")]
	return []


## The neighbour a false flag would be pinned on: the nearby country least friendly to you.
func scapegoat(p: int, i: int) -> int:
	var best := -1
	for j in countries[i].near:
		if best < 0 or countries[j].align[p] < countries[best].align[p]:
			best = j
	return best


## Cyber defence protects country i. With `against`, only defence run by a power
## other than that one counts (v0.2.11 fix: your own cyber defence no longer
## weakens or exposes your own covert operations).
func defended(i: int, against: int = -1) -> bool:
	for q in 3:
		if q != against and (actions[q].get(i, {}) as Dictionary).has("cyber_defence"):
			return true
	return false


# --- research and the cost / effect of actions (v0.2.8) ----------------------------
## What action aid costs power p at a level: the base cost, 25% off for a strength,
## then research upgrades (cheaper by a share, or by whole IP). At least 1.
func action_cost(p: int, aid: String, level: int) -> int:
	var spec: Dictionary = Rules.ACTIONS[aid]
	var c: int = spec.cost[clampi(level, 1, spec.cost.size()) - 1]
	var m: float = Rules.STRENGTH_COST if Rules.STRENGTHS[p].has(aid) else 1.0
	var t: Dictionary = tech[p].get(aid, {})
	m *= float(t.get("cost_mult", 1.0))
	var out: int = c if m == 1.0 else int(round(c * m))
	return maxi(1, out + int(t.get("cost_add", 0)))


## How well power p performs aid: its profile (strength or weakness) times research.
func effect(p: int, aid: String) -> float:
	return Rules.effect(p, aid) * float((tech[p].get(aid, {}) as Dictionary).get("effect", 1.0))


## Exposure-chance multiplier for p's covert action aid: profile times research.
func expose_mult(p: int, aid: String) -> float:
	return Rules.expose_mult(p, aid) * float((tech[p].get(aid, {}) as Dictionary).get("expose", 1.0))


func has_tech(p: int, node: String) -> bool:
	return researched[p].has(node)


func research_income(p: int) -> int:
	return int(round(Rules.RESEARCH_BASE + sqrt(countries[power_country[p]].gdp / 1e12))) + Rules.RESEARCH_BONUS[p]


## A node linked to one of p's strengths, or in p's signature branch, costs 25% less.
func research_cost(p: int, node: String) -> int:
	var n: Dictionary = Rules.RESEARCH[node]
	if n.has("owner"):
		return int(round(n.cost * Rules.RESEARCH_DISCOUNT))
	for aid in n.actions:
		if Rules.STRENGTHS[p].has(aid):
			return int(round(n.cost * Rules.RESEARCH_DISCOUNT))
	return int(n.cost)


func can_research(p: int, node: String) -> String:
	if has_tech(p, node):
		return "Already researched."
	if Rules.RESEARCH[node].has("owner") and Rules.RESEARCH[node].owner != p:
		return "This is the %s signature branch." % Rules.POWER_SHORT[Rules.RESEARCH[node].owner]
	var req: String = Rules.RESEARCH[node].requires
	if req != "" and not has_tech(p, req):
		return "Needs %s first." % Rules.RESEARCH[req].name
	return ""


## Research a node: unlocked at once if p has the points, otherwise it becomes the
## target and unlocks automatically when enough points are banked. Returns "" when
## unlocked now, or a short status / reason.
func research(p: int, node: String) -> String:
	var why := can_research(p, node)
	if why != "":
		return why
	var cost := research_cost(p, node)
	if rp[p] >= cost:
		rp[p] -= cost
		_unlock(p, node)
		if research_target[p] == node:
			research_target[p] = ""
		return ""
	research_target[p] = node
	return "Saving up: %d more research points needed." % (cost - rp[p])


func _unlock(p: int, node: String) -> void:
	researched[p][node] = turn
	_recompute_tech(p)
	var n: Dictionary = Rules.RESEARCH[node]
	_news("%s completes research: %s" % [Rules.POWER_NAMES[p], n.name], n.desc,
		"good" if p == player else "rival", -1, 6.0 if p == player else 2.5, p)


func _recompute_tech(p: int) -> void:
	var t := {}
	for node in researched[p]:
		var mods: Dictionary = Rules.RESEARCH[node].mods
		for aid in mods:
			var m: Dictionary = mods[aid]
			var cur: Dictionary = t.get(aid, {"cost_add": 0, "cost_mult": 1.0, "effect": 1.0, "expose": 1.0})
			cur.cost_add += int(m.get("cost_add", 0))
			cur.cost_mult *= float(m.get("cost_mult", 1.0))
			cur.effect *= float(m.get("effect", 1.0))
			cur.expose *= float(m.get("expose", 1.0))
			t[aid] = cur
	tech[p] = t


func _gain_research() -> void:
	for p in 3:
		rp[p] += research_income(p)
		var target: String = research_target[p]
		if target != "" and can_research(p, target) == "" and rp[p] >= research_cost(p, target):
			research(p, target)


## v0.2.13: regional powers that arm rebels act for themselves. Once a year each
## backer may step up (more likely when its side is doing well, the government is
## weak, or it has its own drones) or scale back (when the fighting dies down or a
## great power sanctions it).
func _regional_backers() -> void:
	for i in scored:
		var c: Dictionary = countries[i]
		if (c.reg_backers as Array).is_empty() or c.breakaway:
			continue
		var changed := false
		for b in c.reg_backers:
			var pj := _index_of(b.patron)
			var drones: int = countries[pj].cap_drones if pj >= 0 else 0
			var sanctioned := false
			for q in 3:
				if pj >= 0 and level_of(q, pj, "sanctions") > 0:
					sanctioned = true
			var pname: String = countries[pj].name if pj >= 0 else b.patron
			var ratio: float = c.rebel_strength / maxf(c.gov_strength, 0.1)
			if b.level < mini(3, int(b.start) + 1) and c.conflict >= 2 and not sanctioned and ratio >= 0.5 and ratio < 0.9 \
					and rng.randf() < Rules.BACKER_STEP_UP + 0.05 * drones:
				b.level += 1
				changed = true
				_news("%s steps up support for %s in %s" % [pname, b.kind.split(" (")[0], c.name],
					"More weapons%s and money for the fighters." % (" and drones" if drones > 0 else ""), "neutral", i, 3.0 + c.weight * 0.2, -1)
				# the government's own regional backers may answer
				for gb in c.reg_gov:
					if gb.level < mini(3, int(gb.start) + 1) and rng.randf() < 0.5:
						gb.level += 1
						var gj := _index_of(gb.patron)
						_news("%s answers with more support for the government of %s" % [countries[gj].name if gj >= 0 else str(gb.patron), c.name],
							"A proxy war escalates.", "neutral", i, 2.5 + c.weight * 0.15, -1)
			elif b.level > 1 and (c.conflict <= 1 or sanctioned) and rng.randf() < Rules.BACKER_STEP_DOWN:
				b.level -= 1
				changed = true
				_news("%s scales back support for %s in %s" % [pname, b.kind.split(" (")[0], c.name],
					"Sanctions" if sanctioned else "The fighting has died down.", "neutral", i, 2.0 + c.weight * 0.1, -1)
		if changed:
			var total := 0
			for b in c.reg_backers:
				total += int(b.level)
			c.other_group_backing = float(total)
			var gtotal := 0
			for gb in c.reg_gov:
				gtotal += int(gb.level)
			c.other_gov_backing = float(gtotal)


## Regional backers with their own drone programmes pass drones to their fighters.
func _drone_supply(c: Dictionary) -> float:
	var s := 0.0
	for b in c.reg_backers:
		var pj := _index_of(b.patron)
		if pj >= 0:
			s += 0.0 * countries[pj].cap_drones   # tested at 0.5 and 0.25: far too many revolutions
	return s


var _id_index := {}
func _index_of(id: String) -> int:
	if _id_index.is_empty():
		for k in countries.size():
			_id_index[countries[k].id] = k
	return int(_id_index.get(id, -1))


## Regional powers improve their drones and cyber units by themselves, once a year.
func _advance_capabilities() -> void:
	for i in scored:
		var c: Dictionary = countries[i]
		for track in ["drones", "cyber"]:
			var lv: int = c["cap_" + track]
			if lv < c["cap_%s_max" % track] and rng.randf() < Rules.CAPABILITY_GROWTH:
				c["cap_" + track] = lv + 1
				var what := "unveils a new generation of armed drones" if track == "drones" else "builds up its cyber units"
				_news("%s %s" % [c.name, what], "%s now level %d of 3." % [Rules.CAPABILITY_NAMES[track], lv + 1], "neutral", i, 2.0 + c.weight * 0.15, -1)


## v0.2.5: a rival of p runs counter-disinformation in country i, so p's
## information and fake news campaigns there are blunted. v0.2.8: the share of
## effect left (0.5, or 0.35 if that rival has the Media freedom fund).
func counter_factor(p: int, i: int) -> float:
	var f := 1.0
	for q in 3:
		if q != p and (actions[q].get(i, {}) as Dictionary).has("counter_info"):
			f = minf(f, 0.35 if has_tech(q, "media_fund") else Rules.COUNTER_EFFECT)
	return f


## v0.2.5: a rival of p runs counter-disinformation in country i, so p's
## information and fake news campaigns there are blunted.
func countered(p: int, i: int) -> bool:
	for q in 3:
		if q != p and (actions[q].get(i, {}) as Dictionary).has("counter_info"):
			return true
	return false


## v0.2.5: p runs espionage (State hacking, level 1) in country i.
func spied(p: int, i: int) -> bool:
	return level_of(p, i, "hack") == 1


## Whether power p knows that power q runs action aid in country i. Shadow moves
## stay hidden unless they have been exposed, or p runs espionage there.
func knows(p: int, q: int, i: int, aid: String) -> bool:
	if p == q or Rules.ACTIONS[aid].group != "shadow" or spied(p, i):
		return true
	if has_tech(p, "attribution") and countries[i].align[p] >= 30.0:
		return true
	if _ptimed_active(p, "five_eyes"):
		return true
	var e: Dictionary = (actions[q].get(i, {}) as Dictionary).get(aid, {})
	return bool(e.get("known", false))


## Rivals' Shadow moves in country i that p knows about: [[q, aid, level], ...].
func known_ops(p: int, i: int) -> Array:
	var out := []
	for q in 3:
		if q == p:
			continue
		var acts: Dictionary = actions[q].get(i, {})
		for aid in acts:
			if Rules.ACTIONS[aid].group == "shadow" and knows(p, q, i, aid):
				out.append([q, aid, acts[aid].level])
	return out


## Espionage reveals rivals' plans: each rival's most likely next move in
## country i (what its AI rates highest there now): [[q, aid, level], ...].
## Empty unless p runs espionage there.
func rival_plans(p: int, i: int) -> Array:
	if not spied(p, i):
		return []
	var out := []
	for q in 3:
		if q != p:
			var m: Array = Ai.likely_move(self, q, i)
			if not m.is_empty():
				out.append([q, m[0], m[1]])
	return out


func terms(c: Dictionary, p: int) -> Dictionary:
	var trade_max := maxf(20.0, maxf(c.trade[0], maxf(c.trade[1], c.trade[2])))
	var sec: float = Rules.TREATY_SECURITY[c.treaty[p]]
	if c.patronage[p] >= 1:
		sec += 10.0
	if level_of(p, c.i, "arms_rebels") > 0 or c.group_backers[p] > 0:
		sec -= 80.0
	var num := 0.0
	var den := 0.0
	for q in 3:
		if q != p:
			num += Rules.RIVALRY[p][q] * c.align[q]
			den += Rules.RIVALRY[p][q]
	return {
		"values": Rules.values_fit(c.regime, Rules.POWER_REGIME[p]),
		"trade": 80.0 * c.trade[p] / trade_max - 25.0 * level_of(p, c.i, "sanctions"),
		"security": sec, "threat": c.prox[p] * assertive[p], "memory": c.memory[p],
		"camp": -Rules.CAMP_PULL * num / maxf(den, 0.001), "patronage": c.patronage[p], "residual": c.residual[p],
	}


func need(c: Dictionary, kind: String) -> float:
	if kind == "economic":
		return Rules.NEED_ECONOMIC[c.income]
	if kind == "security":
		return clampf(0.5 + 0.25 * c.conflict + (0.25 if c.stability < 40.0 else 0.0), 0.5, 1.5)
	return 1.0


## "" if the action is allowed, otherwise a plain-language reason.
func can_act(p: int, i: int, aid: String, level: int, free_budget: int = -99999) -> String:
	var spec: Dictionary = Rules.ACTIONS[aid]
	var c: Dictionary = countries[i]
	if i == power_country[p]:
		return "That is your own country."
	if level == 0:
		return ""
	if spec.has("owner") and spec.owner != p:
		return "This is a %s signature move." % Rules.POWER_SHORT[spec.owner]
	if spec.has("requires") and not has_tech(p, spec.requires):
		return "Needs research: %s." % Rules.RESEARCH[spec.requires].name
	var wait: int = ready_at[p].get(aid, 0) - turn
	if wait > 0 and level_of(p, i, aid) == 0:
		return "Recharging: ready again in %d quarter%s." % [wait, "" if wait == 1 else "s"]
	if spec.has("min_trade_owner") and c.trade[p] < spec.min_trade_owner:
		return "Needs %d%%+ of its trade to be with you." % spec.min_trade_owner
	if spec.has("min_treaty") and c.treaty[p] < spec.min_treaty:
		return "Needs a strategic partnership or defence pact with you."
	if spec.get("powers_only", false) and not is_power(i):
		return "Trade wars are fought between the great powers."
	if is_power(i) and not (spec.get("powers_only", false) or spec.get("allow_powers", false)):
		return "Great powers respond only to trade wars, state hacking and cyber theft."
	if spec.get("coastal", false) and Rules.LANDLOCKED.has(c.id):
		return "Landlocked: no undersea cables to cut."
	if spec.has("needs_conflict") and c.conflict < spec.needs_conflict:
		return "Only possible in a country at war or facing an insurgency."
	if aid == "treaty":
		if c.treaty[p] >= 3:
			return "You already have a defence pact."
		var need_align: int = Rules.TREATY_MIN_ALIGN[c.treaty[p] + 1]
		if c.align[p] < need_align:
			return "%s needs them %s or warmer (+%d)." % [Rules.TREATY_NAMES[c.treaty[p] + 1], Rules.band(need_align), need_align]
		if level_of(p, i, "treaty") > 0:
			return "Upgrade already under way this quarter."
	elif c.align[p] < spec.min_align:
		return "Their government won't accept it - needs %s or better." % Rules.band(spec.min_align)
	var cap: int = spec.get("max_running", 0) + (2 if aid == "visit" and has_tech(p, "summits") else 0)
	if spec.has("max_running") and level_of(p, i, aid) == 0 and running(p, aid) >= cap:
		return "%s: at most %d %ss at once." % ["Your diplomats are stretched" if aid == "visit" else "Your troll farms are stretched", cap,
			spec.name.to_lower().trim_suffix("s")]
	if spec.get("fragile_only", false) and c.conflict == 0 and c.stability >= 55.0:
		return "Only governments facing unrest or instability accept this."
	if spec.get("needs_resources", false) and (c.resources as Array).is_empty():
		return "No major resources to deal in."
	for other in Rules.CLASHES.get(aid, []):
		if level_of(p, i, other) > 0:
			return "Can't combine with %s here." % Rules.ACTIONS[other].name
	var current := level_of(p, i, aid)
	var extra := action_cost(p, aid, level) - (action_cost(p, aid, current) if current > 0 else 0)
	if Rules.currency(aid) == "funds":
		var spare: int = funds[p] - committed_funds(p)
		if extra > spare:
			return "Not enough in your covert fund: needs %d more." % (extra - spare)
		return ""
	var free: int = free_budget if free_budget > -99999 else budget[p] - committed(p)
	if extra > free:
		return "Not enough influence: needs %d more IP." % (extra - free)
	return ""


func set_action(p: int, i: int, aid: String, level: int) -> String:
	var why := can_act(p, i, aid, level)
	if why != "":
		return why
	var acts: Dictionary = actions[p].get(i, {})
	var key := "%d|%s" % [i, aid]
	if level <= 0:
		if acts.has(aid) and not Rules.ACTIONS[aid].get("one_off", false):
			# v0.2.9: fatigue is remembered for 4 quarters, so stopping and
			# restarting an action doesn't make it fresh again
			stopped[p][key] = {"streak": acts[aid].streak, "until": turn + 4}
		acts.erase(aid)
	elif acts.has(aid):
		acts[aid].level = level
	else:
		var streak := 0
		if stopped[p].has(key) and turn < stopped[p][key].until:
			streak = stopped[p][key].streak
		stopped[p].erase(key)
		acts[aid] = {"level": level, "streak": streak, "started": turn}
	if acts.is_empty():
		actions[p].erase(i)
	else:
		actions[p][i] = acts
	return ""


## Forecast for the action screen: change next quarter and quarters to the next band.
func forecast(p: int, i: int, aid: String, level: int) -> Dictionary:
	var c: Dictionary = countries[i]
	var spec: Dictionary = Rules.ACTIONS[aid]
	var base: float = spec.base[clampi(level, 1, spec.base.size()) - 1] if level > 0 else 0.0
	var n := need(c, spec.need)
	var t := terms(c, p)
	var a: float = c.align[p]
	var mem: float = c.memory[p]
	var start_band := Rules.band_index(a)
	var first := 0.0
	var eta := -1
	var next_band := ""
	var streak := 0
	if aid == "treaty":
		base = 6.0
	if base > 0.0:
		base *= effect(p, aid)   # v0.2.7 power profiles
	for q in 24:
		t.memory = mem
		var others := 0.0
		for r in 3:
			if r != p:
				others += maxf(0.0, c.align[r])
		var imp := Rules.impulse(base, n, streak, a, others) if (not spec.get("one_off", false) or q == 0) else 0.0
		var na := clampf(a + Rules.DRIFT * (Rules.target(t) - a) + imp, -100.0, 100.0)
		if q == 0:
			first = na - a
		mem = Rules.next_memory(mem, imp, c.patronage[p], c.regime == "autocracy")
		a = na
		streak += 1
		if eta < 0 and Rules.band_index(a) != start_band:
			eta = q + 1
			next_band = Rules.band(a)
	return {"change": first, "eta": eta, "next_band": next_band, "end_band": Rules.band(a), "end": a}


# --- the quarterly turn -------------------------------------------------------------
func end_turn() -> void:
	if game_over:
		return
	news.clear()
	news.append_array(carried_news)    # v0.3.0: your standoffs this quarter
	carried_news.clear()
	_turning = true
	_end_turn()
	_turning = false


func _end_turn() -> void:
	var before := []
	for i in countries.size():
		before.append(countries[i].align.duplicate())
	for q in 3:
		if q != player and ai_enabled:
			Ai.plan(self, q)
	_note_new_actions()
	_ai_standoffs()
	_pay_funds()
	_apply_treaties()
	_apply_heavy()
	_update_patronage()
	budget_hit = [0, 0, 0]
	crypto_income = [0, 0, 0]
	_update_powers()
	_update_relations()
	_update_suspicion()
	_update_domestic()
	_update_tensions()
	_state_cyber_theft()
	for p in 3:
		funds[p] = clampi(funds[p] + Rules.FUND_INCOME[p] + crypto_income[p], 0, Rules.FUND_CAP)
	_gain_research()
	if turn % 4 == 3:
		_advance_capabilities()
	if turn % 4 == 1:
		_regional_backers()
	for p in 3:
		assertive[p] += 0.05 * (Rules.START_ASSERTIVENESS[p] - assertive[p])
	for p in 3:
		for i in actions[p].keys():
			for aid in actions[p][i].keys():
				if Rules.ACTIONS[aid].get("one_off", false):
					if Rules.ACTIONS[aid].has("cooldown") and actions[p][i][aid].started == turn:
						ready_at[p][aid] = turn + int(Rules.ACTIONS[aid].cooldown)
					actions[p][i].erase(aid)
			if actions[p][i].is_empty():
				actions[p].erase(i)
	world_tension = maxf(minf(world_tension, Rules.WORLD_TENSION_FLOOR), world_tension - Rules.WORLD_TENSION_DECAY)
	turn += 1
	if turn % 4 == 0:
		_recompute_weights()
	_recompute_standing_and_budget()
	_trim_over_budget()
	_band_news(before)
	breakdown.clear()
	for i in scored:
		var w: float = countries[i].weight
		var d: float = w * (countries[i].align[player] - before[i][player]) / 100.0
		if absf(d) >= 0.05:
			breakdown.append([i, d])
	breakdown.sort_custom(func(x, y): return absf(x[1]) > absf(y[1]))
	history.append(standing.duplicate())
	_intel_reports()
	news.sort_custom(func(x, y): return x.rank > y.rank)
	if turn >= LAST_TURN:
		game_over = true


## v0.2.5: espionage reports rivals' likely next moves in the (up to 3 biggest)
## countries the player spies on.
func _intel_reports() -> void:
	var watched := []
	for i in actions[player]:
		if spied(player, i):
			watched.append(i)
	watched.sort_custom(func(a, b): return countries[a].weight > countries[b].weight)
	for i in watched.slice(0, 3):
		for plan in rival_plans(player, i):
			_news("Intelligence: %s is preparing %s in %s" % [Rules.POWER_NAMES[plan[0]], Rules.ACTIONS[plan[1]].name.to_lower(), countries[i].name],
				"Espionage there reveals %s's likely next move." % Rules.POWER_SHORT[plan[0]], "info", i, 4.0, plan[0])


func _alignment_standing(p: int, aligns: Array) -> float:
	var s := 0.0
	for i in scored:
		s += countries[i].weight * aligns[i][p] / 100.0
	return s


func _note_new_actions() -> void:
	for p in 3:
		var visible := []
		for i in actions[p]:
			for aid in actions[p][i]:
				var e: Dictionary = actions[p][i][aid]
				if e.started != turn:
					continue
				assertive[p] = minf(100.0, assertive[p] + Rules.ACTIONS[aid].get("assert", 0.0) * e.level)
				if aid == "troops":
					world_tension = minf(100.0, world_tension + 5.0)   # v0.3.0
				if p != player and Rules.ACTIONS[aid].group != "shadow":
					visible.append([countries[i].weight, i, aid, e.level])
				elif p != player and spied(player, i):
					_news("Intelligence: %s starts %s in %s" % [Rules.POWER_NAMES[p], Rules.ACTIONS[aid].name.to_lower(), countries[i].name],
						"Your espionage there picked it up.", "rival", i, 6.0, p)
		visible.sort_custom(func(x, y): return x[0] > y[0])
		for k in mini(visible.size(), 5):
			var v = visible[k]
			var c: Dictionary = countries[v[1]]
			var lvl := "" if Rules.levels(v[2]) == 1 else " (level %d)" % v[3]
			var why := "%s is pushing for influence in %s." % [Rules.POWER_SHORT[p], c.region]
			if Rules.PROVOCATIVE.has(v[2]):
				why += " If it still stands, you can challenge it this quarter from the dossier."
			_news("%s begins %s in %s%s" % [Rules.POWER_NAMES[p], Rules.ACTIONS[v[2]].name.to_lower(), c.name, lvl],
				why, "rival", v[1], 2.0 + c.weight * 0.1, p)
		if visible.size() > 5:
			_news("%s also made %d smaller moves" % [Rules.POWER_NAMES[p], visible.size() - 5], "See the Diplomacy screen for where rivals are active.", "rival", -1, 1.0, p)


# --- standoffs (v0.3.0, DESIGN 6) ------------------------------------------------------
## Computer powers challenge each other's new provocative moves; each power objects
## to at most one move a quarter. (The player's moves are challenged on the Standoff
## screen before the quarter ends; in AI-only test games they are handled here too.)
func _ai_standoffs() -> void:
	var auto_player := not ai_enabled
	var used := {}
	for p in 3:
		if p == player and not auto_player:
			continue
		for i in actions[p].keys():
			if not actions[p].has(i):
				continue
			for aid in (actions[p][i] as Dictionary).keys():
				if not (actions[p].has(i) and (actions[p][i] as Dictionary).has(aid)):
					continue
				var e: Dictionary = actions[p][i][aid]
				if e.started != turn or e.get("challenged", false) or not Rules.PROVOCATIVE.has(aid):
					continue
				var allowed := []
				for q in 3:
					if q != p and (q != player or auto_player) and not used.has(q):
						allowed.append(q)
				var q2: int = Standoffs.challenger_for(self, p, i, aid, allowed)
				if q2 < 0:
					continue
				used[q2] = true
				var sd: Dictionary = Standoffs.start(self, q2, p, i, aid)
				Standoffs.auto(self, sd)
				if game_over:
					return


## Standoffs the computer opens against the player's new moves this quarter (at
## most one per rival), to be played out on the Standoff screen before the turn ends.
func challenges_to_player() -> Array:
	var out := []
	var used := {}
	for i in actions[player].keys():
		for aid in (actions[player][i] as Dictionary).keys():
			var e: Dictionary = actions[player][i][aid]
			if e.started != turn or e.get("challenged", false) or not Rules.PROVOCATIVE.has(aid):
				continue
			var allowed := []
			for q in 3:
				if q != player and not used.has(q):
					allowed.append(q)
			var q2: int = Standoffs.challenger_for(self, player, i, aid, allowed)
			if q2 >= 0:
				used[q2] = true
				out.append(Standoffs.start(self, q2, player, i, aid))
	return out


## Rival moves in country i the player can challenge: provocative moves made last
## quarter that are still running and haven't been challenged. [[power, action], ...]
func challengeable(i: int) -> Array:
	var out := []
	if player_challenged == turn:
		return out           # like the computer powers, you object to one move a quarter
	for q in 3:
		if q == player:
			continue
		var acts: Dictionary = actions[q].get(i, {})
		for aid in acts:
			var e: Dictionary = acts[aid]
			if Rules.PROVOCATIVE.has(aid) and e.started == turn - 1 and not e.get("challenged", false) and knows(player, q, i, aid):
				out.append([q, aid])
	return out


func challenge(i: int, q: int, aid: String) -> Dictionary:
	player_challenged = turn
	return Standoffs.start(self, player, q, i, aid)


# --- warning signs of disinformation (v0.2.12) -------------------------------------
func suspects(q: int, i: int) -> bool:
	return float(suspicion[q].get(i, 0.0)) >= Rules.SUSPICION_THRESHOLD


func suspected_countries(q: int) -> Array:
	var out := []
	for i in suspicion[q]:
		if suspects(q, i):
			out.append(i)
	out.sort_custom(func(a, b): return countries[a].weight > countries[b].weight)
	return out


## Erosion a quarter that q suffers in country i from rival campaigns it hasn't
## identified (what it sees as an "unexplained" loss).
func hidden_erosion(q: int, i: int) -> float:
	var c: Dictionary = countries[i]
	if c.align[q] <= 0.0:
		return 0.0
	var s := 0.0
	for p in 3:
		if p == q:
			continue
		var acts: Dictionary = actions[p].get(i, {})
		for aid in ["info", "fake_news"]:
			if acts.has(aid) and not knows(q, p, i, aid):
				var cohesion := (0.25 if has_tech(q, "alliances") else 0.5) if c.treaty[q] >= 2 else 1.0
				s += Rules.ACTIONS[aid].erode_rivals * Rules.RIVALRY[p][q] * cohesion * counter_factor(p, i) * effect(p, aid)
	return s


func _update_suspicion() -> void:
	for q in 3:
		var hit := {}
		for i in scored:
			var c: Dictionary = countries[i]
			if c.align[q] <= 0.0:
				continue
			var rate := 0.0
			for p in 3:
				if p == q:
					continue
				var acts: Dictionary = actions[p].get(i, {})
				for aid in ["info", "fake_news"]:
					if acts.has(aid) and not knows(q, p, i, aid):
						rate += Rules.SUSPICION_RATE[aid]
			if rate <= 0.0:
				continue
			var mine: Dictionary = actions[q].get(i, {})
			if c.regime != "autocracy" and c.election >= 0 and c.election - turn <= 4:
				rate *= 1.5
			if mine.has("counter_info"):
				rate *= 1.5
			if mine.has("cyber_defence"):
				rate *= 1.5
			rate *= 1.0 + 0.1 * c.cap_cyber
			var before := float(suspicion[q].get(i, 0.0))
			var after := minf(100.0, before + rate)
			suspicion[q][i] = after
			hit[i] = true
			if before < Rules.SUSPICION_THRESHOLD and after >= Rules.SUSPICION_THRESHOLD and q == player:
				_news("Signs of a disinformation campaign in %s" % c.name,
					"Bot networks and cloned news sites are turning opinion against you there. Who is behind it is unknown - counter-disinformation or espionage can find out.",
					"bad", i, 7.0 + c.weight * 0.2, -1)
		for i in suspicion[q].keys():
			if not hit.has(i):
				var v: float = suspicion[q][i] - Rules.SUSPICION_DECAY
				if v <= 0.0:
					suspicion[q].erase(i)
				else:
					suspicion[q][i] = v
		var keep := []
		for gr in grievances[q]:
			if turn - int(gr.turn) <= Rules.GRIEVANCE_MEMORY:
				keep.append(gr)
		grievances[q] = keep


## For the AI: post a news item (the AI runs inside end_turn).
func report(text: String, why: String, tone: String, country: int, rank: float, power: int) -> void:
	_news(text, why, tone, country, rank, power)
	if not _turning:
		carried_news.append(news[-1])   # made during your turn: keep it for the next briefing


# --- signature moves (v0.2.9) ------------------------------------------------------
## Lasting effects: countries carry [{kind, amount, until}], powers too.
func _ctimed(c: Dictionary, kind: String) -> float:
	var s := 0.0
	for t in c.timed:
		if t.kind == kind and turn < t.until:
			s += t.amount
	return s


func _ptimed(p: int, kind: String) -> float:
	var s := 0.0
	for t in power_timed[p]:
		if t.kind == kind and turn < t.until:
			s += t.amount
	return s


func _ptimed_active(p: int, kind: String) -> bool:
	for t in power_timed[p]:
		if t.kind == kind and turn < t.until:
			return true
	return false


func signature_status(p: int) -> Array:
	## [[action id, quarters until ready (0 = ready)], ...] for p's researched signature moves.
	var out := []
	for aid in Rules.SIGNATURE_LAYOUT[p]:
		if has_tech(p, aid):
			out.append([aid, maxi(0, ready_at[p].get(aid, 0) - turn)])
	return out


## Fire the signature moves started this quarter. Their recharge starts when the
## one-off is cleared at the end of the turn.
func _apply_heavy() -> void:
	for p in 3:
		for i in actions[p].keys():
			for aid in (actions[p][i] as Dictionary).keys():
				var spec: Dictionary = Rules.ACTIONS[aid]
				if not spec.get("heavy", false) or actions[p][i][aid].started != turn:
					continue
				var c: Dictionary = countries[i]
				var who: String = Rules.POWER_NAMES[p]
				var tone := "good" if p == player else "rival"
				match aid:
					"swap_lines":
						c.timed.append({"kind": "growth", "amount": 1.0, "until": turn + 4})
						c.stability = minf(100.0, c.stability + 8.0)
						_news("%s opens dollar swap lines with %s" % [who, c.name], "A currency backstop steadies its economy.", tone, i, 6.0 + c.weight * 0.2, p)
					"cyber_strike":
						if is_power(i):
							var q: int = power_country.find(i)
							power_timed[q].append({"kind": "budget", "amount": -3.0, "until": turn + 2})
							power_timed[q].append({"kind": "growth", "amount": -0.5, "until": turn + 2})
						else:
							c.stability = maxf(0.0, c.stability - 10.0)
							c.timed.append({"kind": "gov", "amount": -2.0, "until": turn + 4})
						_news("Massive cyber attack cripples networks in %s" % c.name, "Who is behind it is not yet known.",
							"good" if p == player else ("bad" if i == power_country[player] else "neutral"), i, 7.0 + c.weight * 0.2, -1)
					"five_eyes":
						power_timed[p].append({"kind": "five_eyes", "amount": 1.0, "until": turn + 8})
						_news("%s and %s launch a Five Eyes intelligence surge" % [who, c.name], "Rival covert operations will be much harder to hide.", tone, i, 6.0, p)
					"rare_earth":
						var q2: int = power_country.find(i)
						var res := 0.5 if has_tech(q2, "payments") else 1.0
						power_timed[q2].append({"kind": "budget", "amount": -3.0 * res, "until": turn + 4})
						power_timed[q2].append({"kind": "growth", "amount": -1.0 * res, "until": turn + 4})
						power_timed[p].append({"kind": "growth", "amount": -0.3, "until": turn + 4})
						_news("%s bans rare-earth exports to %s" % [who, Rules.POWER_NAMES[q2]], "Factories scramble for magnets and critical minerals.",
							"good" if p == player else ("bad" if q2 == player else "rival"), i, 9.0, p)
					"port_deal":
						c.trade[p] = minf(90.0, c.trade[p] + 10.0)
						c.timed.append({"kind": "growth", "amount": 0.5, "until": turn + 6})
						_news("%s signs a Belt and Road port deal with %s" % [who, c.name], "A new port, rail links and loans.", tone, i, 6.0 + c.weight * 0.2, p)
					"digital_yuan":
						power_timed[p].append({"kind": "digital_yuan", "amount": 1.0, "until": turn + 8})
						power_timed[p].append({"kind": "budget", "amount": 2.0, "until": turn + 8})
						_news("%s and %s launch a digital yuan trade bloc" % [who, c.name], "Partners that trade heavily with %s are pulled its way." % Rules.POWER_SHORT[p], tone, i, 7.0, p)
					"energy_cutoff":
						c.timed.append({"kind": "growth", "amount": -1.5, "until": turn + 2})
						c.timed.append({"kind": "gov", "amount": -1.5, "until": turn + 2})
						c.stability = maxf(0.0, c.stability - 8.0)
						_news("%s cuts off oil and gas to %s" % [who, c.name], "Energy prices spike; the government is under pressure.",
							"good" if p == player else "neutral", i, 7.0 + c.weight * 0.2, p)
					"shadow_fleet":
						power_timed[p].append({"kind": "budget", "amount": 3.0, "until": turn + 6})
						power_timed[p].append({"kind": "shadow_fleet", "amount": 1.0, "until": turn + 6})
						if p == player:
							_news("Your shadow tanker fleet sails via %s" % c.name, "Extra Influence for 6 quarters - if the tankers aren't seized.", "good", i, 5.0, p)
					"expedition":
						c.timed.append({"kind": "gov", "amount": 5.0, "until": turn + 8})
						c["coup_safe_until"] = maxi(int(c.get("coup_safe_until", 0)), turn + 8)
						_news("%s deploys an expeditionary corps to %s" % [who, c.name], "Private forces now guard the regime.", tone, i, 6.0 + c.weight * 0.2, p)
						if rng.randf() < 0.15:
							prestige[p] -= 2.0
							_news("Abuse scandal hits %s's expeditionary corps in %s" % [Rules.POWER_SHORT[p], c.name], "Reports of abuses cause outrage.",
								"bad" if p == player else "rival", i, 5.0, p)


func _apply_treaties() -> void:
	for p in 3:
		for i in actions[p]:
			if actions[p][i].has("treaty"):
				var c: Dictionary = countries[i]
				c.treaty[p] = mini(3, c.treaty[p] + 1)
				if p == player or c.weight >= 4.0:
					_news("%s and %s sign a %s" % [Rules.POWER_NAMES[p], c.name, Rules.TREATY_NAMES[c.treaty[p]].to_lower()],
						"Closer security ties raise their natural level of friendship.", "good" if p == player else "rival", i, 5.0 + c.weight * 0.2, p)


func _update_patronage() -> void:
	for i in countries.size():
		if is_power(i):
			continue
		var c: Dictionary = countries[i]
		var cap := 1.0 + log(c.gdp / 1e9 + 1.0) / log(10.0)
		for p in 3:
			var pts := 0.0
			var acts: Dictionary = actions[p].get(i, {})
			for aid in acts:
				var lvl: int = acts[aid].level
				if Rules.ACTIONS[aid].has("gov"):
					pts += Rules.ACTIONS[aid].gov[lvl - 1]
				elif aid == "aid":
					pts += 0.3 * lvl
				elif aid == "loan":
					pts += 0.5 * lvl
			var share := pts / cap
			var lvl_dyn := 0 if share < 0.6 else (1 if share < 1.2 else (2 if share < 2.2 else 3))
			var new_level := maxi(lvl_dyn, c.static_patron[p])
			if new_level < c.patronage[p] and turn > 0:
				var drop: int = c.patronage[p] - new_level
				c.stability = maxf(0.0, c.stability - 10.0 * drop)
				if p == player or c.weight >= 3.0:
					_news("%s shaken as %s support falls away" % [c.name, Rules.POWER_SHORT[p]],
						"A government that leaned on foreign backing lost it: stability -%d." % (10 * drop), "bad", i, 4.0 + c.weight * 0.2, p)
			c.patronage[p] = new_level


func _update_relations() -> void:
	for i in scored:
		var c: Dictionary = countries[i]
		var autoc: bool = c.regime == "autocracy"
		var extra := _resolve_operations(i)
		var new_align := [0.0, 0.0, 0.0]
		for p in 3:
			var acts_p: Dictionary = actions[p].get(i, {})
			var f := counter_factor(p, i)
			for aid in ["info", "fake_news"]:
				if not acts_p.has(aid):
					continue
				var spec: Dictionary = Rules.ACTIONS[aid]
				for q in 3:
					if q != p and c.align[q] > 0.0:
						# treaty partners are harder to pry away (strategic partnership or defence pact)
						var cohesion := (0.25 if has_tech(q, "alliances") else 0.5) if c.treaty[q] >= 2 else 1.0
						extra[q] -= spec.erode_rivals * Rules.RIVALRY[p][q] * cohesion * f * effect(p, aid)
				# v0.2.5: an information campaign that stays hidden also wins some sympathy
				var e: Dictionary = acts_p[aid]
				if spec.has("nudge") and e.get("exposed_turn", -1) != turn:
					var others_p := 0.0
					for q in 3:
						if q != p:
							others_p += maxf(0.0, c.align[q])
					extra[p] += Rules.impulse(spec.nudge * f * effect(p, aid), 1.0, e.streak, c.align[p], others_p)
		for p in 3:
			if _ptimed_active(p, "digital_yuan") and c.trade[p] >= 25.0 and not is_power(i):
				var oth := 0.0
				for q in 3:
					if q != p:
						oth += maxf(0.0, c.align[q])
				extra[p] += Rules.impulse(1.5, 1.0, 0, c.align[p], oth)   # v0.2.9: trade gravity
		for p in 3:
			var total: float = extra[p]
			var others := 0.0
			for q in 3:
				if q != p:
					others += maxf(0.0, c.align[q])
			var acts: Dictionary = actions[p].get(i, {})
			for aid in acts:
				var spec: Dictionary = Rules.ACTIONS[aid]
				var e: Dictionary = acts[aid]
				var base: float = spec.base[e.level - 1]
				if base > 0.0:
					base *= effect(p, aid)   # v0.2.7 power profiles
				total += Rules.impulse(base, need(c, spec.need), e.streak, c.align[p], others)
				e.streak += 1
			var t := Rules.target(terms(c, p))
			new_align[p] = clampf(c.align[p] + Rules.DRIFT * (t - c.align[p]) + total, -100.0, 100.0)
			c.memory[p] = Rules.next_memory(c.memory[p], total, c.patronage[p], autoc)
		c.align = new_align


## Exposures, scandals, blame, sabotage, spying and stolen funds in country i.
## Returns extra alignment impulses per power (from being exposed or blamed).
func _resolve_operations(i: int) -> Array:
	var c: Dictionary = countries[i]
	var extra := [0.0, 0.0, 0.0]
	for p in 3:
		var guard := defended(i, p)   # only rivals' cyber defence counts against p
		var m := 0.5 if guard else 1.0
		var acts: Dictionary = actions[p].get(i, {})
		for aid in acts.keys():
			if not acts.has(aid):
				continue
			var spec: Dictionary = Rules.ACTIONS[aid]
			var e: Dictionary = acts[aid]
			if aid == "cables" and e.started == turn:
				_cut_cables(i, m * effect(p, aid))
			elif aid == "crypto":
				crypto_income[p] += int(round(clampf(1.0 + 3.0 * sqrt(c.gdp / 1e13), 1.0, 4.0) * m))
			elif aid == "hack" and e.level == 1 and rng.randf() < 0.30 * effect(p, aid):
				_counter_intelligence(p, i, extra)
			elif aid == "mediation" and c.conflict >= 2 and rng.randf() < 0.15 * effect(p, aid):
				c.conflict -= 1
				c.stability = minf(100.0, c.stability + 3.0)
				_news("%s: talks brokered by %s calm the fighting" % [c.name, Rules.POWER_SHORT[p]],
					"Mediation lowered the conflict to %s." % Rules.CONFLICT_NAMES[c.conflict].to_lower(),
					"good" if p == player else "neutral", i, 5.0 if p == player else 2.0 + c.weight * 0.1, p)
			if spec.has("unrest"):
				c.stability = maxf(0.0, c.stability - spec.unrest * counter_factor(p, i) * effect(p, aid))
			var check: bool = spec.has("expose") and (aid != "cables" or e.started == turn)
			var em := 1.5 if guard else 1.0
			if spec.get("campaign", false) and countered(p, i):
				em *= Rules.COUNTER_EXPOSE
			em *= 1.0 + 0.1 * c.cap_cyber   # v0.2.8: the country's own cyber units
			for r in 3:
				if r != p and has_tech(r, "attribution") and c.align[r] >= 30.0:
					em *= 1.25
					break
			for r in 3:
				if r != p and _ptimed_active(r, "five_eyes") and c.treaty[r] >= 2:
					em *= 1.5
					break
			if check and rng.randf() < spec.expose * em * expose_mult(p, aid):
				_expose(p, i, aid, e, extra, false)
			if spec.has("scandal") and rng.randf() < spec.scandal:
				extra[p] += Rules.impulse(-6.0, 1.0, 0, c.align[p])
				prestige[p] -= 1.0
				_news("Abuse scandal hits %s contractors in %s" % [Rules.POWER_SHORT[p], c.name],
					"Reports of abuses by private security forces cause outrage.", "bad" if p == player else "rival", i, 5.0 if p == player else 2.5, p)
	return extra


## A covert operation comes to light. Grey-zone operations may be blamed on
## someone else: a false flag (cables, levels 2-4) works 60% of the time, and
## otherwise 35% of exposures are pinned on the wrong party anyway.
func _expose(p: int, i: int, aid: String, e: Dictionary, extra: Array, force_truth: bool) -> void:
	var c: Dictionary = countries[i]
	var spec: Dictionary = Rules.ACTIONS[aid]
	var rivals := range(3).filter(func(q): return q != p)
	var blame_power := -1
	var blame_country := -1
	var false_flag_failed := false
	if spec.get("grey", false) and not force_truth:
		var ff: int = e.level - 1 if spec.get("false_flag", false) else 0
		if ff > 0:
			if rng.randf() < 0.6:
				if ff <= 2:
					blame_power = rivals[ff - 1]
				else:
					blame_country = scapegoat(p, i)
			else:
				false_flag_failed = true
		elif rng.randf() < 0.35:
			if rng.randf() < 0.5:
				blame_country = scapegoat(p, i)
			else:
				blame_power = rivals[rng.randi_range(0, 1)]
	var what: String = spec.name.to_lower()
	if blame_power >= 0:
		extra[blame_power] += Rules.impulse(spec.exposed_impulse, 1.0, 0, c.align[blame_power])
		_news("%s blames %s for %s" % [c.name, Rules.POWER_NAMES[blame_power], what],
			("Your operation was pinned on %s." % Rules.POWER_SHORT[blame_power]) if p == player else "Investigators point the finger, rightly or not.",
			"good" if p == player else ("bad" if blame_power == player else "rival"), i, 7.0 if (p == player or blame_power == player) else 3.0, blame_power)
	elif blame_country >= 0:
		_add_tension(i, blame_country, 25.0)
		_news("%s accuses %s of %s" % [c.name, countries[blame_country].name, what],
			("Your operation was pinned on %s - the two neighbours are now at odds." % countries[blame_country].name) if p == player
			else "Neighbours trade accusations; tensions rise between them.", "info", i, 5.0 if p == player else 3.0, -1)
	else:
		var mult := 2.0 if false_flag_failed else 1.0
		e["known"] = true
		if spec.get("campaign", false):
			# v0.2.12: every power this campaign was eroding now knows who did it
			for q in 3:
				if q != p and c.align[q] > 0.0:
					grievances[q].append({"by": p, "turn": turn, "i": i, "answered": false})
		extra[p] += Rules.impulse(spec.exposed_impulse * mult, 1.0, 0, c.align[p])
		prestige[p] += spec.exposed_standing * mult
		_news("%s exposed: %s %s in %s%s" % [Rules.POWER_NAMES[p], Rules.POWER_SHORT[p], what, c.name, " - false flag uncovered" if false_flag_failed else ""],
			("Covert action came to light. %s is furious; your standing suffers." % c.name) if p == player else "Covert action came to light.",
			"bad" if p == player else "rival", i, 8.0 if p == player else 3.0, p)
	e["exposed_turn"] = turn


func _counter_intelligence(p: int, i: int, extra: Array) -> void:
	var found := []
	for q in 3:
		if q == p:
			continue
		for aid in (actions[q].get(i, {}) as Dictionary):
			if Rules.ACTIONS[aid].group == "shadow":
				found.append([q, aid])
	if found.is_empty():
		return
	var pick = found[rng.randi_range(0, found.size() - 1)]
	if p == player:
		_news("Your intelligence uncovers %s's %s in %s" % [Rules.POWER_NAMES[pick[0]], Rules.ACTIONS[pick[1]].name.to_lower(), countries[i].name],
			"Espionage paid off: the operation is exposed.", "good", i, 7.0, p)
	_expose(pick[0], i, pick[1], actions[pick[0]][i][pick[1]], extra, true)


func _cut_cables(i: int, m: float) -> void:
	var c: Dictionary = countries[i]
	c.cable_quarters = 2
	c.cable_hit = maxf(c.cable_hit, 1.0 * m)
	c.stability = maxf(0.0, c.stability - 4.0 * m)
	var hit := []
	for j in (c.near as Array).slice(0, 3):
		var n: Dictionary = countries[j]
		if Rules.LANDLOCKED.has(n.id):
			continue
		n.cable_quarters = maxi(n.cable_quarters, 2)
		n.cable_hit = maxf(n.cable_hit, 0.5 * m)
		hit.append(n.name)
	_news("Undersea cables cut off %s" % c.name,
		"Internet and data links are disrupted%s. Who did it is not yet known." % ((" (also " + ", ".join(PackedStringArray(hit)) + ")") if not hit.is_empty() else ""),
		"neutral", i, 6.0 + c.weight * 0.2, -1)


func _add_tension(a: int, b: int, amount: float) -> void:
	var key := "%d|%d" % [mini(a, b), maxi(a, b)]
	var before: float = tension.get(key, 0.0)
	var after := minf(100.0, before + amount)
	tension[key] = after
	if before < 50.0 and after >= 50.0:
		_news("Relations sour between %s and %s" % [countries[a].name, countries[b].name],
			"Accusations and retaliation have pushed them apart.", "neutral", a, 4.0, -1)


func tensions_of(i: int) -> Array:
	var out := []
	for key in tension:
		var parts: PackedStringArray = key.split("|")
		var a := int(parts[0])
		var b := int(parts[1])
		if a == i or b == i:
			out.append([b if a == i else a, tension[key]])
	out.sort_custom(func(x, y): return x[1] > y[1])
	return out


func _update_tensions() -> void:
	for key in tension.keys():
		var parts: PackedStringArray = key.split("|")
		var a: Dictionary = countries[int(parts[0])]
		var b: Dictionary = countries[int(parts[1])]
		var t: float = tension[key]
		if t >= 50.0:
			a.stability = maxf(0.0, a.stability - 1.5)
			b.stability = maxf(0.0, b.stability - 1.5)
		if t >= 80.0 and not a.get("clash_" + key, false):
			a["clash_" + key] = true
			a.conflict = maxi(a.conflict, 2)
			b.conflict = maxi(b.conflict, 2)
			_news("Border clashes between %s and %s" % [a.name, b.name], "Months of accusations have turned violent.", "bad", a.i, 9.0, -1)
			world_tension = minf(100.0, world_tension + 8.0)
		t -= 3.0
		if t <= 0.0:
			tension.erase(key)
		else:
			tension[key] = t


## Smaller states with a state-linked cyber-theft capability (for example North
## Korea, whose hackers stole a reported ~$2 billion in crypto in 2025) steal from
## rich countries hostile to them. Sanctions and cyber defence reduce the take.
func _state_cyber_theft() -> void:
	for k in scored:
		var thief: Dictionary = countries[k]
		if thief.cyber_theft <= 0:
			continue
		var sanc := 0
		for q in 3:
			sanc += level_of(q, k, "sanctions")
		var eff: float = thief.cyber_theft * maxf(0.2, 1.0 - 0.15 * sanc)
		var pool := []
		for q in 3:
			if thief.align[q] <= -30.0:
				pool.append(power_country[q])
				for j in scored:
					if countries[j].align[q] >= 60.0 and j != k:
						pool.append(j)
		if pool.is_empty():
			continue
		var v: int = pool[rng.randi_range(0, pool.size() - 1)]
		var victim: Dictionary = countries[v]
		var m := 0.5 if defended(v) else 1.0
		if not is_power(v):
			victim.tariff_hit += 0.05 * eff * m   # applied to next quarter's growth
		thief.milex = minf(thief.milex_start * 3.0 + 1.0, thief.milex + 0.03 * eff * m)
		thief.stability = minf(100.0, thief.stability + 0.5)
		if rng.randf() < 0.05 * eff * m:
			var amount := snappedf((0.3 + rng.randf() * 1.2) * eff / 3.0, 0.1)
			_news("Crypto heist: $%.1f billion stolen from an exchange in %s" % [amount, victim.name],
				"Investigators blame state-linked hackers from %s; the money is thought to fund its weapons programmes." % thief.name,
				"bad" if (is_power(v) and power_country[player] == v) else "neutral", v, 5.0, -1)


## The great powers' own economies, hit by trade wars and hacking.
func _update_powers() -> void:
	var growth := Rules.POWER_GROWTH.duplicate()
	for p in 3:
		for q in 3:
			if q == p:
				continue
			var target_i: int = power_country[q]
			var acts: Dictionary = actions[p].get(target_i, {})
			if acts.has("tariffs"):
				var lv: int = acts.tariffs.level
				var tfx := effect(p, "tariffs") * (0.5 if has_tech(q, "payments") else 1.0)
				growth[q] -= [0.15, 0.3, 0.5][lv - 1] * tfx
				growth[p] -= [0.1, 0.2, 0.35][lv - 1]
				budget_hit[q] += mini(int(lv * tfx), lv + 1)   # strength: 1 / 3 / 4 IP, never more than 4
				budget_hit[p] += [0, 1, 1][lv - 1]
				for j in scored:
					if countries[j].trade[q] >= 25.0:
						countries[j].tariff_hit += 0.05 * lv
			if acts.has("export_controls"):
				var xfx := effect(p, "export_controls") * (0.5 if has_tech(q, "payments") else 1.0)
				growth[q] -= 0.25 * xfx
				growth[p] -= 0.05
				budget_hit[q] += int(xfx)
			if acts.has("hack") and acts.hack.level == 2:
				budget_hit[q] += 1
			if acts.has("crypto"):
				growth[q] -= 0.05
	for p in 3:
		growth[p] += _ptimed(p, "growth")
		budget_hit[p] -= int(round(_ptimed(p, "budget")))
		if _ptimed_active(p, "shadow_fleet") and rng.randf() < 0.15:
			prestige[p] -= 1.0
			_news("A %s shadow-fleet tanker is seized" % Rules.POWER_SHORT[p], "Sanctions enforcers caught one of its ships.",
				"bad" if p == player else "rival", -1, 5.0 if p == player else 2.5, p)
	for p in 3:
		var pc: Dictionary = countries[power_country[p]]
		pc.power_growth = growth[p]
		pc.growth = growth[p]
		pc.gdp *= 1.0 + growth[p] / 400.0


## Government and rebel strength on 1 January 2026, before any quarter is played
## (same baseline as _update_domestic, with no new actions yet). Without this the
## dossier showed 0.0 and the AI misread rebel prospects in the first quarter.
func _initial_strengths() -> void:
	for i in scored:
		var c: Dictionary = countries[i]
		var gov: float = 3.0 + 2.0 * log(c.milex + 1.0) / log(10.0) + 1.5 * log(c.gdp / 1e9 + 1.0) / log(10.0) + 1.5 * c.other_gov_backing
		gov += 0.75 * c.cap_drones
		var reb: float = c.rebel_base + 1.5 * c.other_group_backing + _drone_supply(c)
		for q in 3:
			gov += 1.5 * c.static_patron[q]
			reb += 1.5 * c.group_backers[q]
		gov += c.stability / 20.0
		if c.stability < 30.0:
			reb += (30.0 - c.stability) / 8.0
		c.gov_strength = gov
		c.rebel_strength = reb


func _update_domestic() -> void:
	for i in scored:
		var c: Dictionary = countries[i]
		var g: float = BASE_GROWTH[c.income] + rng.randf_range(-0.6, 0.6) - 1.2 * maxi(0, c.conflict - 1) + _ctimed(c, "growth")
		var home: float = 62.0 - 8.0 * c.conflict - (10.0 if c.breakaway else 0.0) + (6.0 if c.regime == "autocracy" else 0.0) \
			+ {"high": 8.0, "upper_middle": 3.0, "lower_middle": 0.0, "low": -5.0}[c.income] \
			+ 3.0 * c.other_gov_backing
		var gov: float = 3.0 + 2.0 * log(c.milex + 1.0) / log(10.0) + 1.5 * log(c.gdp / 1e9 + 1.0) / log(10.0) + 1.5 * c.other_gov_backing
		gov += 0.75 * c.cap_drones   # v0.2.8: its own drone programme
		gov += _ctimed(c, "gov")     # v0.2.9: signature moves (swap lines, cut-offs, expeditionary corps)
		if c.stability < 30.0:
			c.rebel_base = minf(6.0, c.rebel_base + 0.15)
		elif c.stability > 60.0:
			c.rebel_base = maxf(0.0, c.rebel_base - 0.15)
		var reb: float = c.rebel_base + 1.5 * c.other_group_backing + _drone_supply(c)
		var coup_push := 0.0
		for p in 3:
			home += 10.0 * c.patronage[p]
			gov += 1.5 * c.static_patron[p]
			reb += 1.5 * c.group_backers[p]
			var acts: Dictionary = actions[p].get(i, {})
			for aid in acts:
				var lvl: int = acts[aid].level
				var spec: Dictionary = Rules.ACTIONS[aid]
				match aid:
					"aid":
						g += [0.3, 0.6, 1.0][lvl - 1]
						home += 2.0 * lvl
					"loan":
						g += 0.3 * lvl
					"sanctions":
						g -= [0.5, 1.0, 2.0][lvl - 1] * effect(p, aid)
						home -= 4.0 * lvl * effect(p, aid)
						c.trade[p] = maxf(0.0, c.trade[p] - 0.5 * lvl)
					"trade":
						c.trade[p] = minf(90.0, c.trade[p] + 1.25)
					"cyber":
						g -= 0.3 * effect(p, aid)
						home -= 6.0 * effect(p, aid)
					"crypto":
						g -= 0.3 * (0.5 if defended(i, p) else 1.0)
					"hack":
						if lvl == 2:
							home -= 6.0 * (0.5 if defended(i, p) else 1.0) * effect(p, aid)
							gov -= 1.0 * (0.5 if defended(i, p) else 1.0) * effect(p, aid)
					"jamming":
						if lvl == 1:
							reb -= 2.0 * (0.5 if defended(i, p) else 1.0) * effect(p, aid)
						else:
							var shield := 1.0
							for r in 3:
								if r != p and has_tech(r, "satellites") and (c.patronage[r] >= 1 or c.static_patron[r] >= 1):
									shield = 0.5   # v0.2.8: the backer's satellite network
							gov -= 2.0 * (0.5 if defended(i, p) else 1.0) * effect(p, aid) * shield
							home -= 2.0 * effect(p, aid) * shield
					"coup":
						coup_push += 0.05
				if spec.has("gov"):
					gov += spec.gov[lvl - 1] * effect(p, aid)
				if spec.has("reb"):
					reb += spec.reb[lvl - 1] * effect(p, aid)
		if c.cable_quarters > 0:
			g -= c.cable_hit
			c.cable_quarters -= 1
			if c.cable_quarters == 0:
				c.cable_hit = 0.0
		g -= c.tariff_hit
		c.tariff_hit = 0.0
		c.growth = g
		c.gdp *= 1.0 + g / 400.0
		c.stability = clampf(c.stability + 0.10 * (home - c.stability) + 0.4 * (g - 2.5) + rng.randf_range(-1.5, 1.5), 0.0, 100.0)
		gov += c.stability / 20.0
		if c.stability < 30.0:
			reb += (30.0 - c.stability) / 8.0
		c.gov_strength = gov
		c.rebel_strength = reb
		_update_conflict(i, reb / maxf(gov, 0.1))
		_maybe_coup(i, coup_push)
		if c.election == turn:
			_election(i)


func _update_conflict(i: int, ratio: float) -> void:
	var c: Dictionary = countries[i]
	var want := 0 if ratio < 0.12 else (1 if ratio < 0.3 else (2 if ratio < 0.5 else (3 if ratio < 0.8 else 4)))
	if want > c.conflict and rng.randf() < 0.5:
		c.conflict += 1
		if c.weight >= 2.0:
			_news("%s: fighting escalates (%s)" % [c.name, Rules.CONFLICT_NAMES[c.conflict]],
				"Armed opponents are gaining on the government.", "bad", i, 3.0 + c.weight * 0.2, -1)
	elif want < c.conflict and rng.randf() < 0.15:
		c.conflict -= 1
	c.rebel_quarters = c.rebel_quarters + 1 if (ratio >= 1.0 and c.conflict >= 3) else 0
	# 45% a quarter once rebels have had the upper hand for a year (v0.2.5: 25%,
	# v0.2.6: 35%; v0.2.7 keeps about one revolution to two coups a decade)
	if c.rebel_quarters >= 4 and rng.randf() < 0.45:
		_revolution(i)


func _backers(i: int) -> Array:
	## [government backers, rebel backers] among the three powers.
	var gov := []
	var reb := []
	var c: Dictionary = countries[i]
	for p in 3:
		var acts: Dictionary = actions[p].get(i, {})
		if c.static_patron[p] > 0 or acts.has("arms_govt") or acts.has("advisers") or acts.has("troops") or acts.has("contractors"):
			gov.append(p)
		if c.group_backers[p] > 0 or acts.has("arms_rebels"):
			reb.append(p)
	return [gov, reb]


func _revolution(i: int) -> void:
	var c: Dictionary = countries[i]
	var b := _backers(i)
	for p in 3:
		if b[1].has(p):
			c.align[p] = clampf(c.align[p] + 40.0, -100.0, 100.0)
			c.memory[p] = clampf(c.memory[p] + 30.0, -100.0, 100.0)
		elif b[0].has(p):
			c.align[p] = clampf(c.align[p] - 40.0, -100.0, 100.0)
			c.memory[p] = clampf(c.memory[p] - 40.0, -100.0, 100.0)
		else:
			c.align[p] *= 0.5
		c.residual[p] *= 0.3
		c.static_patron[p] = 0
		c.group_backers[p] = 0
		c.treaty[p] = mini(c.treaty[p], 1)
		var acts: Dictionary = actions[p].get(i, {})
		for aid in ["arms_govt", "advisers", "troops", "contractors", "arms_rebels", "coup"]:
			acts.erase(aid)
	# v0.2.13: the rebels' regional backers now back the new government
	var reg_names := []
	var reg_total := 0
	var new_gov := []
	for rb in c.reg_backers:
		var pj := _index_of(rb.patron)
		reg_names.append(countries[pj].name if pj >= 0 else str(rb.patron))
		reg_total += int(rb.level)
		new_gov.append({"patron": rb.patron, "level": rb.level, "start": rb.level})
	c.reg_backers = []
	c.reg_gov = new_gov
	c.other_gov_backing = float(reg_total)
	c.other_group_backing = 0.0
	c.regime = ["democracy", "hybrid", "autocracy"][rng.randi_range(0, 2)]
	c.orientation = ["left", "centre", "right"][rng.randi_range(0, 2)]
	c.stability = 45.0
	c.conflict = 1
	c.rebel_quarters = 0
	c.rebel_base = REBEL_BASE[1]
	c.election = _election_turn(null, c.regime) + turn if c.regime != "autocracy" else -1
	var backers_all: Array = b[1].map(func(p): return Rules.POWER_SHORT[p]) + reg_names
	var winners := ", ".join(PackedStringArray(backers_all)) if not backers_all.is_empty() else "no foreign power"
	world_tension = minf(100.0, world_tension + 4.0)   # v0.3.0
	_news("Revolution in %s: the government falls" % c.name,
		"Rebels backed by %s took power. Their backers gain; the old regime's patrons lose." % winners,
		"good" if b[1].has(player) else ("bad" if b[0].has(player) else "neutral"), i, 20.0 + c.weight, -1)


func _maybe_coup(i: int, push: float) -> void:
	var c: Dictionary = countries[i]
	if (c.stability >= 40.0 and push == 0.0) or turn < c.get("coup_safe_until", 0):
		return
	# Calibrated to roughly a dozen coups a decade worldwide (2016-2025 saw about that many).
	# v0.2.6: x0.005 (was x0.006); v0.2.7: x0.0045, so coups don't crowd out revolutions.
	var p_coup := (maxf(0.0, (40.0 - c.stability) * 0.0045) + push) * (1.0 + world_tension / 200.0)
	if c.regime == "democracy":
		p_coup = 0.0 if c.stability >= 25.0 else p_coup * 0.1
	# Strong foreign backing of the government "coup-proofs" it.
	for q in 3:
		if (actions[q].get(i, {}) as Dictionary).has("regime_security"):
			p_coup *= 0.5   # v0.2.8: regime protection
			break
	var backing: float = c.other_gov_backing
	for q in 3:
		backing += c.static_patron[q] + c.patronage[q]
	if backing >= 2.0:
		p_coup *= 0.3
	if rng.randf() >= p_coup:
		return
	var b := _backers(i)
	for p in 3:
		var acts: Dictionary = actions[p].get(i, {})
		if acts.has("coup"):
			c.align[p] = clampf(c.align[p] + 25.0, -100.0, 100.0)
			acts.erase("coup")
		elif b[0].has(p):
			c.align[p] = clampf(c.align[p] - 20.0, -100.0, 100.0)
		c.residual[p] *= 0.6
	c.regime = "autocracy"
	c.orientation = "none"
	c.stability = 45.0
	c.coup_safe_until = turn + 8   # a new junta gets about two years to consolidate
	c.election = -1
	world_tension = minf(100.0, world_tension + 2.0)   # v0.3.0
	_news("Coup in %s: the army seizes power" % c.name, "Months of instability ended with a military takeover.",
		"neutral", i, 12.0 + c.weight, -1)


func _election(i: int) -> void:
	var c: Dictionary = countries[i]
	var p_lose: float = (0.40 if c.regime == "democracy" else 0.12) + (2.5 - c.growth) * 0.04 + (55.0 - c.stability) * 0.004
	p_lose = clampf(p_lose, 0.05, 0.85)
	var swing_note := ""
	if rng.randf() < p_lose:
		for p in 3:
			var shift := rng.randf_range(-9.0, 9.0)
			var acts: Dictionary = actions[p].get(i, {})
			for aid in ["info", "fake_news"]:
				if acts.has(aid) and acts[aid].get("exposed_turn", -1) != turn:
					shift += Rules.ACTIONS[aid].election_tilt * counter_factor(p, i) * effect(p, aid)
					if p == player:
						swing_note = " Your %s helped tilt it." % Rules.ACTIONS[aid].name.to_lower()
			c.align[p] = clampf(c.align[p] + shift, -100.0, 100.0)
		c.orientation = {"left": "right", "right": "left"}.get(c.orientation, ["left", "centre", "right"][rng.randi_range(0, 2)])
		_news("%s election: the opposition wins" % c.name, "A change of government reshuffles its foreign ties." + swing_note,
			"neutral", i, 6.0 + c.weight * 0.5, -1)
	elif c.weight >= 4.0:
		_news("%s election: the government is returned" % c.name, "Continuity in foreign policy.", "neutral", i, 2.0 + c.weight * 0.2, -1)
	c.election = turn + (16 if c.regime == "democracy" else 20)


func _recompute_weights() -> void:
	var gmax := 1.0
	var pmax := 1.0
	var mmax := 1.0
	for i in scored:
		gmax = maxf(gmax, countries[i].gdp)
		pmax = maxf(pmax, countries[i].pop)
		mmax = maxf(mmax, countries[i].milex)
	var raw := []
	var total := 0.0
	for i in scored:
		var c: Dictionary = countries[i]
		var strategic := minf(1.0, 0.2 * minf(3.0, (c.resources as Array).size()) + (0.4 if c.chokepoint != null else 0.0) + (0.2 if c.nuclear else 0.0))
		var r := 0.45 * sqrt(c.gdp / gmax) + 0.20 * sqrt(c.pop / pmax) + 0.20 * sqrt(maxf(0.0, c.milex) / mmax) + 0.15 * strategic
		raw.append(r)
		total += r
	for k in scored.size():
		countries[scored[k]].weight = 1000.0 * raw[k] / total
	avg_weight = 1000.0 / maxf(1.0, float(scored.size()))


func _recompute_standing_and_budget() -> void:
	var gdp_total := 0.0
	for p in 3:
		gdp_total += countries[power_country[p]].gdp
	for p in 3:
		standing[p] = prestige[p]
		for i in scored:
			standing[p] += countries[i].weight * countries[i].align[p] / 100.0
		var share: float = countries[power_country[p]].gdp / gdp_total
		var gained: float = standing[p] - start_standing[p] if turn > 0 else 0.0
		budget[p] = maxi(5, int(round(10.0 + 20.0 * pow(share, 0.6) + 0.05 * maxf(0.0, gained))) - budget_hit[p])


func _pay_funds() -> void:
	for p in 3:
		while committed_funds(p) > funds[p]:
			var newest := []
			for i in actions[p]:
				for aid in actions[p][i]:
					if Rules.currency(aid) == "funds" and (newest.is_empty() or actions[p][i][aid].started > newest[2]):
						newest = [i, aid, actions[p][i][aid].started]
			if newest.is_empty():
				break
			actions[p][newest[0]].erase(newest[1])
			if actions[p][newest[0]].is_empty():
				actions[p].erase(newest[0])
			if p == player:
				_news("Covert fund exhausted: %s in %s stopped" % [Rules.ACTIONS[newest[1]].name, countries[newest[0]].name],
					"Grey-zone operations are paid from your covert fund.", "bad", newest[0], 8.0, p)
		funds[p] -= committed_funds(p)


func _trim_over_budget() -> void:
	for p in 3:
		while committed(p) > budget[p]:
			var newest := []
			for i in actions[p]:
				for aid in actions[p][i]:
					if newest.is_empty() or actions[p][i][aid].started > newest[2]:
						newest = [i, aid, actions[p][i][aid].started]
			if newest.is_empty():
				break
			actions[p][newest[0]].erase(newest[1])
			if actions[p][newest[0]].is_empty():
				actions[p].erase(newest[0])
			if p == player:
				_news("Budget squeeze: %s in %s cancelled" % [Rules.ACTIONS[newest[1]].name, countries[newest[0]].name],
					"Your Influence budget fell below your commitments.", "bad", newest[0], 9.0, p)


func _band_news(before: Array) -> void:
	for i in scored:
		var c: Dictionary = countries[i]
		if c.weight < 2.0:
			continue
		var was := Rules.band_index(before[i][player])
		var now := Rules.band_index(c.align[player])
		if was != now:
			var up := now > was
			_news("%s is now %s towards you" % [c.name, Rules.band(c.align[player])],
				"%s %+d this quarter (%s before)." % ["Alignment", int(round(c.align[player] - before[i][player])), Rules.BANDS[was][1]],
				"good" if up else "bad", i, 4.0 + c.weight * 0.3, player)


func _opening_news() -> void:
	_news("1 January 2026: you take charge of %s" % Rules.POWER_NAMES[player],
		"Win influence over the world's countries by %s without a war. Standing is your score." % date_text(LAST_TURN - 1),
		"info", -1, 100.0, player)
	var wars := []
	for i in scored:
		if countries[i].conflict >= 3:
			wars.append(countries[i])
	wars.sort_custom(func(a, b): return a.weight > b.weight)
	if not wars.is_empty():
		_news("Hotspots: " + ", ".join(PackedStringArray(wars.slice(0, 5).map(func(c): return c.name))),
			"Countries at war or facing major insurgencies on 1 January 2026.", "info", wars[0].i, 50.0, -1)
	var allies := []
	for i in scored:
		if countries[i].align[player] >= 60.0:
			allies.append(countries[i])
	allies.sort_custom(func(a, b): return a.weight > b.weight)
	if not allies.is_empty():
		_news("Your closest partners: " + ", ".join(PackedStringArray(allies.slice(0, 5).map(func(c): return c.name))),
			"%d countries are Close allies of %s." % [allies.size(), Rules.POWER_SHORT[player]], "good", allies[0].i, 40.0, player)
	_news("Your Influence budget: %d IP a quarter" % budget[player],
		"Open a country (A) and choose Act here to spend it. Start > End Quarter when you're done.", "info", -1, 30.0, player)


func _news(text: String, why: String, tone: String, country: int, rank: float, power: int) -> void:
	news.append({"text": text, "why": why, "tone": tone, "country": country, "rank": rank, "power": power,
		"region": countries[country].region if country >= 0 else ""})


## Final ranking: Standing gained since 1 January 2026, measured against each
## power's par (Rules.PAR), so every power has an equal chance.
func ranking() -> Array:
	var r := []
	for p in 3:
		var gain: float = standing[p] - start_standing[p]
		r.append({"power": p, "gain": gain, "par": Rules.PAR[p], "score": gain - Rules.PAR[p], "standing": standing[p]})
	r.sort_custom(func(a, b): return a.score > b.score)
	return r
