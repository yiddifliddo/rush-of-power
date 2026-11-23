extends RefCounted
## Rush of Power v0.3.0 - standoffs (crises), DESIGN section 6: who objects to a
## move, the escalation ladder, how the AI decides (bluff and credibility),
## mediation, accidents and the outcome. All functions are static and work on a
## GameState. A standoff is a Dictionary:
##   challenger, mover   powers (the mover made the move; the challenger objects)
##   i, aid              the country and the action at issue
##   step                1 Quiet word ... 5 Strategic alert, 6 War
##   turn_of             the power that must respond next
##   at_risk             Standing at risk (5 + the country's weight)
##   mediation, mediator a third party's offer (from step 3)
##   over, winner, result, log

const Rules = preload("res://scripts/sim/rules.gd")

const MESSAGES := [
	["Washington has noted this with concern.", "The United States objects publicly to this move.",
		"Washington is preparing sanctions in response.", "US forces in the region have been placed on alert.",
		"US strategic forces are on heightened alert."],
	["Beijing urges restraint and dialogue.", "Beijing considers this a serious provocation.",
		"China warns of countermeasures against your companies.", "The PLA has been placed on alert.",
		"China's strategic forces are on heightened alert."],
	["Moscow has made its displeasure known.", "Moscow denounces this as a hostile act.",
		"Russia threatens retaliation against your interests.", "Russian forces have been placed on alert.",
		"Russia's strategic forces are on heightened alert."],
]


# --- who objects (DESIGN 6.1) ----------------------------------------------------------
## How much power q cares about country i.
static func care(gs, q: int, i: int) -> float:
	if gs.is_power(i):
		return 1.0 if gs.power_country.find(i) == q else 0.0
	var c: Dictionary = gs.countries[i]
	var troops := 1.0 if (gs.level_of(q, i, "troops") > 0 or (c.forces as Array).has(Rules.POWERS[q])) else 0.0
	return 0.30 * maxf(0.0, c.align[q]) / 100.0 + 0.20 * c.treaty[q] / 3.0 + 0.15 * c.prox[q] \
		+ 0.15 * troops + 0.20 * c.patronage[q] / 3.0


static func weight_factor(gs, i: int) -> float:
	if gs.is_power(i):
		return 1.5
	return sqrt(maxf(0.1, gs.countries[i].weight) / maxf(0.1, gs.avg_weight))


## Stake power q has in action aid in country i.
static func stake(gs, q: int, i: int, aid: String) -> float:
	return float(Rules.PROVOCATIVE.get(aid, 0.0)) * care(gs, q, i) * weight_factor(gs, i)


## The rival with the biggest stake above its threshold, or -1 if nobody objects.
static func challenger_for(gs, p: int, i: int, aid: String, allowed: Array = [0, 1, 2]) -> int:
	# standoffs are about third countries: pressure on a rival power's own homeland
	# (rare-earth bans, energy cut-offs, tariffs) is answered by retaliation instead
	if not Rules.PROVOCATIVE.has(aid) or gs.is_power(i):
		return -1
	var best := -1
	var best_s := 0.0
	for q in allowed:
		if q == p:
			continue
		if care(gs, q, i) < Rules.MIN_CARE:
			continue
		var s: float = stake(gs, q, i, aid)
		var threshold: float = Rules.CHALLENGE_THRESHOLD[q] * (1.0 + gs.world_tension / 100.0)
		# only object when it expects to prevail - by the same reading it uses once the
		# standoff starts (it backs down if the mover clearly won't and it isn't as determined)
		var hurt: float = float(Rules.PROVOCATIVE.get(aid, 0.0))
		var theirs: float = (stake(gs, p, i, aid) + 0.15 * hurt) * gs.credibility[p] / 100.0
		var r: float = s / maxf(0.02, theirs) + Rules.TEMPERAMENT[q] + gs.world_tension / 200.0
		var mover_r: float = (stake(gs, p, i, aid) + 0.15 * hurt) / maxf(0.02, s * gs.credibility[q] / 100.0) \
			+ Rules.TEMPERAMENT[p] + gs.world_tension / 200.0
		var would_hold: bool
		if gs.ai_enabled and p == gs.player:
			# a person's resolve can't be read, so the computer tests it
			would_hold = r >= 1.4 or (r >= 1.0 and mover_r < 1.4)
		else:
			# between computers, when both are determined the standoff is settled at Forces
			# on alert, where the challenger decides whether to go to a strategic alert
			would_hold = (r >= 2.0 and s >= 0.5) if mover_r >= 1.4 else r >= 1.0
		if s > threshold and would_hold and s > best_s:
			best_s = s
			best = q
	return best


# --- the ladder (DESIGN 6.2-6.4) -------------------------------------------------------
static func start(gs, challenger: int, mover: int, i: int, aid: String) -> Dictionary:
	var at_risk: float = 5.0 + (gs.countries[i].weight if not gs.is_power(i) else 20.0)
	var sd := {"challenger": challenger, "mover": mover, "i": i, "aid": aid, "step": 1, "turn_of": mover,
		"at_risk": at_risk, "mediation": false, "mediator": "", "over": false, "winner": -1, "result": "", "log": []}
	sd.log.append("%s: %s" % [Rules.POWER_SHORT[challenger], Rules.STEP_NAMES[1]])
	sd["said"] = MESSAGES[challenger][0]
	sd["said_by"] = challenger
	var e: Dictionary = (gs.actions[mover].get(i, {}) as Dictionary).get(aid, {})
	if not e.is_empty():
		e["challenged"] = true
	gs.standoff_count += 1
	return sd


static func other(sd: Dictionary, side: int) -> int:
	return sd.challenger if side == sd.mover else sd.mover


## What the AI on `side` would lose by backing down now.
static func cost_now(sd: Dictionary) -> float:
	return sd.at_risk * Rules.STEP_COST[sd.step]


## The side to respond either stands firm ("firm", one step up), backs down ("back")
## or accepts a mediation offer ("mediate").
static func respond(gs, sd: Dictionary, choice: String) -> void:
	if sd.over:
		return
	var side: int = sd.turn_of
	var opp: int = other(sd, side)
	match choice:
		"back":
			sd.log.append("%s: backs down" % Rules.POWER_SHORT[side])
			_resolve(gs, sd, opp, side)
		"mediate":
			if not sd.mediation:
				return
			if sd.get("accepted_by", -1) == opp or not _player_side(gs, sd):
				_mediate(gs, sd)
			elif opp == gs.player:
				# the computer says yes; you decide on your turn
				sd["accepted_by"] = side
				sd.log.append("%s accepts mediation by %s" % [Rules.POWER_SHORT[side], sd.mediator])
				sd.turn_of = opp
			elif ai_ratio(gs, sd, opp) < 1.4:
				_mediate(gs, sd)
			else:
				# you asked; the computer is too determined to accept. You still have to choose.
				sd.mediation = false
				sd["refused_by"] = opp
				sd.log.append("%s rejects mediation by %s" % [Rules.POWER_SHORT[opp], sd.mediator])
		_:
			if sd.get("accepted_by", -1) >= 0:
				sd.mediation = false   # escalating ends the offer
				sd.log.append("The mediation offer lapses")
				sd["accepted_by"] = -1
			sd.step += 1
			sd["said"] = message(sd, side)
			sd["said_by"] = side
			sd.log.append("%s: %s" % [Rules.POWER_SHORT[side], Rules.STEP_NAMES[sd.step]])
			if sd.step > 2:
				gs.world_tension = minf(100.0, gs.world_tension + 3.0)
			if sd.step >= 6:
				_war(gs, sd, "")
				return
			if sd.step >= 3 and not sd.mediation and gs.rng.randf() < 0.10 + gs.world_tension / 400.0:
				sd.mediation = true
				sd.mediator = Rules.MEDIATORS.get(gs.countries[sd.i].region, "the UN")
				sd.log.append("%s offers to mediate" % sd.mediator)
			# accidents only where a person chose to be on strategic alert: two computer
			# powers can't end your game by mistake
			if sd.step == 5 and _player_side(gs, sd) and gs.rng.randf() < 0.02 + gs.world_tension / 1000.0:
				_war(gs, sd, "An accident during the strategic alert set off the war nobody wanted.")
				return
			sd.turn_of = opp


## The AI's reading of the standoff for `side` (DESIGN 6.3): its own stake against
## its estimate of the other side's, discounted by the other side's credibility.
static func ai_ratio(gs, sd: Dictionary, side: int) -> float:
	var opp: int = other(sd, side)
	var mine: float = stake(gs, side, sd.i, sd.aid)
	if side == sd.mover:
		mine += 0.15 * float(Rules.PROVOCATIVE.get(sd.aid, 0.0))   # it chose to make this move
	var theirs: float = stake(gs, opp, sd.i, sd.aid) * gs.credibility[opp] / 100.0
	if opp == sd.mover:
		theirs += 0.15 * float(Rules.PROVOCATIVE.get(sd.aid, 0.0)) * gs.credibility[opp] / 100.0
	return mine / maxf(0.02, theirs) + Rules.TEMPERAMENT[side] + gs.world_tension / 200.0


## Deterrence for the AI: would power p make move aid in country i, knowing who
## would object? False when a rival would challenge and p would likely back down.
static func deterred(gs, p: int, i: int, aid: String) -> bool:
	var q: int = challenger_for(gs, p, i, aid)
	if q < 0:
		return false
	var hurt: float = float(Rules.PROVOCATIVE.get(aid, 0.0))
	var mine: float = stake(gs, p, i, aid) + 0.15 * hurt
	var theirs: float = stake(gs, q, i, aid) * gs.credibility[q] / 100.0
	return mine / maxf(0.02, theirs) + Rules.TEMPERAMENT[p] < 0.85   # it still gambles on close calls


static func _player_side(gs, sd: Dictionary) -> bool:
	# in a real game the rivals are the computer (ai_enabled); in all-computer test games nobody is a person
	return gs.ai_enabled and (sd.challenger == gs.player or sd.mover == gs.player)


## Would `side` go to a strategic alert at step 4? Only for vital interests, and only when very confident.
static func _holds_at_alert(gs, sd: Dictionary, side: int) -> bool:
	return ai_ratio(gs, sd, side) >= 2.0 and stake(gs, side, sd.i, sd.aid) >= 0.5


## Against a person the computer can't be sure you'll fold, so it may call your bluff:
## certain for vital interests, a gamble for strong ones, never for minor ones.
static func _alert_chance(gs, sd: Dictionary, side: int) -> float:
	if _holds_at_alert(gs, sd, side):
		return 1.0
	var r: float = ai_ratio(gs, sd, side)
	if r >= 1.4 and stake(gs, side, sd.i, sd.aid) >= 0.35:
		return clampf((r - 1.4) / 0.6, 0.0, 1.0)
	return 0.0


## Both sides determined: the challenger decides at Forces on alert, so the side that
## would lose there sees it coming and backs down at its next (cheaper) chance.
static func _foreseen_loser(gs, sd: Dictionary) -> int:
	return sd.mover if _holds_at_alert(gs, sd, sd.challenger) else sd.challenger


static func ai_choice(gs, sd: Dictionary, side: int) -> String:
	var r: float = ai_ratio(gs, sd, side)
	if sd.mediation and r < 1.4 and sd.get("accepted_by", -1) != side:
		return "mediate"
	if sd.step >= 5:
		return "back"            # the AI never chooses war
	var person: bool = _player_side(gs, sd)
	if sd.step == 4:
		if person:
			return "firm" if gs.rng.randf() < _alert_chance(gs, sd, side) else "back"
		return "firm" if _holds_at_alert(gs, sd, side) else "back"
	var r_other: float = ai_ratio(gs, sd, other(sd, side))
	# read the other side: if it clearly won't budge and we aren't as determined, back down while it's cheap
	if r < 1.4 and r_other >= 1.4:
		return "back"
	if r >= 1.4:
		if not person and r_other >= 1.4 and _foreseen_loser(gs, sd) == side:
			return "back"
		return "firm"
	if r <= 0.7:
		return "back"
	return "firm" if gs.rng.randf() < (r - 0.7) / 0.7 else "back"


## Chance the AI on `side` stands firm at its next response (for the advisors).
static func ai_firm_chance(gs, sd: Dictionary, side: int) -> float:
	if sd.step >= 5:
		return 0.0
	var r: float = ai_ratio(gs, sd, side)
	if sd.step == 4:
		return _alert_chance(gs, sd, side) if _player_side(gs, sd) else (1.0 if _holds_at_alert(gs, sd, side) else 0.0)
	var r_other: float = ai_ratio(gs, sd, other(sd, side))
	if r < 1.4 and r_other >= 1.4:
		return 0.0
	if r >= 1.4 and r_other >= 1.4 and not _player_side(gs, sd) and _foreseen_loser(gs, sd) == side:
		return 0.0
	return clampf((r - 0.7) / 0.7, 0.0, 1.0)


## Resolve a standoff between two computer powers.
static func auto(gs, sd: Dictionary) -> void:
	var guard := 0
	while not sd.over and guard < 12:
		respond(gs, sd, ai_choice(gs, sd, sd.turn_of))
		guard += 1


static func message(sd: Dictionary, side: int) -> String:
	return MESSAGES[side][clampi(sd.step, 1, 5) - 1]


# --- outcomes --------------------------------------------------------------------------
static func _resolve(gs, sd: Dictionary, winner: int, loser: int) -> void:
	var step: int = sd.step
	var c: Dictionary = gs.countries[sd.i]
	var loss: float = sd.at_risk * Rules.STEP_COST[step]
	gs.prestige[loser] -= loss
	if step >= 2:
		# a public climb-down shifts every country a little towards the winner
		var shift := 0.5 + 0.5 * (step - 1)
		for k in gs.scored:
			var ck: Dictionary = gs.countries[k]
			ck.align[winner] = clampf(ck.align[winner] + shift, -100.0, 100.0)
			ck.align[loser] = clampf(ck.align[loser] - shift * 0.5, -100.0, 100.0)
		gs.credibility[loser] = maxf(0.0, gs.credibility[loser] - (15.0 if c.treaty[loser] >= 3 and loser == sd.challenger else 10.0))
	if step >= 3:
		gs.credibility[winner] = minf(100.0, gs.credibility[winner] + 3.0)
	if c.treaty[winner] >= 2:
		gs.credibility[winner] = minf(100.0, gs.credibility[winner] + 5.0)   # stood firm for a partner
	if loser == sd.mover and gs.level_of(sd.mover, sd.i, sd.aid) > 0:
		var acts: Dictionary = gs.actions[sd.mover].get(sd.i, {})
		acts.erase(sd.aid)
		if acts.is_empty():
			gs.actions[sd.mover].erase(sd.i)
	sd.over = true
	sd.winner = winner
	var what: String = Rules.ACTIONS[sd.aid].name.to_lower()
	if loser == sd.mover:
		sd.result = "%s backed down and called off its %s in %s." % [Rules.POWER_NAMES[loser], what, c.name]
	else:
		sd.result = "%s backed down: the %s %s in %s goes ahead." % [Rules.POWER_NAMES[loser], Rules.POWER_SHORT[sd.mover], what, c.name]
	if loss > 0.0:
		sd.result += " It loses %.1f Standing." % loss
	gs.standoff_results.append({"step": step, "winner": winner, "loser": loser, "turn": gs.turn,
		"challenger": sd.challenger, "mover": sd.mover, "aid": sd.aid, "i": sd.i})
	if step >= 2 or loser == gs.player or winner == gs.player:
		gs.report("Standoff over %s: %s backs down" % [c.name, Rules.POWER_NAMES[loser]], sd.result,
			"good" if winner == gs.player else ("bad" if loser == gs.player else "neutral"), sd.i, 8.0 + step * 2.0, winner)


static func _mediate(gs, sd: Dictionary) -> void:
	var c: Dictionary = gs.countries[sd.i]
	var share: float = 0.3 * sd.at_risk * Rules.STEP_COST[sd.step]
	gs.prestige[sd.challenger] -= share
	gs.prestige[sd.mover] -= share
	var lv: int = gs.level_of(sd.mover, sd.i, sd.aid)
	if lv > 1:
		gs.actions[sd.mover][sd.i][sd.aid].level = lv - 1
	elif lv == 1:
		var acts: Dictionary = gs.actions[sd.mover].get(sd.i, {})
		acts.erase(sd.aid)
		if acts.is_empty():
			gs.actions[sd.mover].erase(sd.i)
	gs.world_tension = maxf(0.0, gs.world_tension - 10.0)
	sd.over = true
	sd.winner = -1
	sd.result = "Both sides accepted mediation by %s: the %s is scaled back and both pay a small price." % [sd.mediator, Rules.ACTIONS[sd.aid].name.to_lower()]
	sd.log.append("Mediation by %s accepted" % sd.mediator)
	gs.standoff_results.append({"step": sd.step, "winner": -1, "loser": -1, "turn": gs.turn, "i": sd.i,
		"challenger": sd.challenger, "mover": sd.mover, "aid": sd.aid})
	gs.report("Standoff over %s defused by %s" % [c.name, sd.mediator], sd.result, "neutral", sd.i, 9.0, -1)


static func _war(gs, sd: Dictionary, why: String) -> void:
	sd.step = 6
	sd.over = true
	sd.winner = -1
	sd.result = why if why != "" else "Neither side backed down. The standoff over %s ended in war." % gs.countries[sd.i].name
	gs.nuclear_war = true
	gs.game_over = true
	gs.standoff_results.append({"step": 6, "winner": -1, "loser": -1, "turn": gs.turn, "i": sd.i,
		"challenger": sd.challenger, "mover": sd.mover, "aid": sd.aid, "text": sd.result})
	gs.report("War: the standoff over %s turns nuclear" % gs.countries[sd.i].name, sd.result, "bad", sd.i, 100.0, -1)
