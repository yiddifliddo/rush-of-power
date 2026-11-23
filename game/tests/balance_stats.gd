extends SceneTree
## Rush of Power v0.3.0 - developer tool: plays N full AI-only games and prints
## averages (revolutions, coups, Shadow moves, visits, final Standing gains).
## Run:  godot --headless --path game --script res://tests/balance_stats.gd -- 5 [first_seed]

const MapData = preload("res://scripts/map_data.gd")
const GameState = preload("res://scripts/sim/game_state.gd")
const Ai = preload("res://scripts/sim/ai.gd")
const Rules = preload("res://scripts/sim/rules.gd")


func _initialize() -> void:
	var runs := 5
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		runs = int(args[0])
	var map := MapData.new()
	map.load_file()
	var tot := {"Revolution": 0, "Coup": 0, "exposed": 0, "blames": 0, "accuses": 0, "Crypto heist": 0, "cables cut": 0, "Border clashes": 0, "Signs of a disinformation campaign": 0, "retaliates against": 0}
	var shadow := [0, 0, 0]
	var groups := {}
	var gains := [0.0, 0.0, 0.0]
	var prest := [0.0, 0.0, 0.0]
	var budget_end := [0.0, 0.0, 0.0]
	var researched_n := [0, 0, 0]
	var retal := [0, 0, 0]
	var sd_n := 0
	var sd_steps := [0, 0, 0, 0, 0, 0, 0]
	var sd_wins := [0, 0, 0]
	var sd_mediated := 0
	var wars := 0
	var wt_end := 0.0
	var cred_end := [0.0, 0.0, 0.0]
	var wins := [0, 0, 0]
	var places := {}
	var watch := {}   # v0.2.5: starts of selected actions per power
	var seed_base := 100
	if args.size() > 1:
		seed_base = int(args[1])
	for r in runs:
		var gs := GameState.new()
		gs.setup(map, 0, seed_base + r)
		gs.ai_enabled = false
		while not gs.game_over:
			var before := {}
			for q in 3:
				for i in gs.actions[q]:
					for aid in gs.actions[q][i]:
						before["%d|%d|%s" % [q, i, aid]] = true
			for q in 3:
				Ai.plan(gs, q)
			for q in 3:
				for i in gs.actions[q]:
					for aid in gs.actions[q][i]:
						if not before.has("%d|%d|%s" % [q, i, aid]):
							var g: String = Rules.ACTIONS[aid].group
							groups["%s %s" % [Rules.POWER_SHORT[q], g]] = groups.get("%s %s" % [Rules.POWER_SHORT[q], g], 0) + 1
							if g == "shadow":
								shadow[q] += 1
							if aid in ["info", "fake_news", "counter_info", "hack", "sanctions", "arms_rebels", "coup", "cyber", "tariffs", "cables", "jamming", "crypto", "loan", "resource_deal", "export_controls", "regime_security", "mediation", "swap_lines", "cyber_strike", "five_eyes", "rare_earth", "port_deal", "digital_yuan", "energy_cutoff", "shadow_fleet", "expedition"]:
								var wk: String = "%s %s" % [Rules.POWER_SHORT[q], aid]
								watch[wk] = watch.get(wk, 0) + 1
			gs.end_turn()
			for item in gs.news:
				for key in tot:
					if item.text.find(key) >= 0:
						tot[key] += 1
						if key in ["Revolution", "Coup"]:
							var nm: String = item.text.split(":")[0]
							places[nm] = places.get(nm, 0) + 1
		sd_n += gs.standoff_count
		for res in gs.standoff_results:
			sd_steps[int(res.step)] += 1
			if int(res.winner) >= 0:
				sd_wins[int(res.winner)] += 1
			elif int(res.step) < 6:
				sd_mediated += 1
		if gs.nuclear_war:
			wars += 1
		wt_end += gs.world_tension
		var rk: Array = gs.ranking()
		wins[rk[0].power] += 1
		print("GAME %.2f %.2f %.2f" % [gs.standing[0] - gs.start_standing[0], gs.standing[1] - gs.start_standing[1], gs.standing[2] - gs.start_standing[2]])
		for p in 3:
			gains[p] += gs.standing[p] - gs.start_standing[p]
			prest[p] += gs.prestige[p]
			researched_n[p] += gs.researched[p].size()
			retal[p] += gs.retaliations[p]
			cred_end[p] += gs.credibility[p]
			budget_end[p] += gs.budget[p]
	print("Over %d games of 40 quarters:" % runs)
	print("  per game: revolutions %.1f, coups %.1f, exposed covert ops %.1f" % [tot.Revolution / float(runs), tot.Coup / float(runs), tot.exposed / float(runs)])
	print("  grey zone per game: cables cut %.1f, wrongly blamed on a power %.1f, neighbours accused %.1f, NK-style crypto heists %.1f, border clashes %.1f" % [
		tot["cables cut"] / float(runs), tot.blames / float(runs), tot.accuses / float(runs), tot["Crypto heist"] / float(runs), tot["Border clashes"] / float(runs)])
	print("  Shadow moves started per game: US %.1f, China %.1f, Russia %.1f" % [shadow[0] / float(runs), shadow[1] / float(runs), shadow[2] / float(runs)])
	print("  average Standing gained: US %+.1f, China %+.1f, Russia %+.1f" % [gains[0] / runs, gains[1] / runs, gains[2] / runs])
	print("  wins: US %d, China %d, Russia %d" % wins)
	print("  of which lost to exposures/scandals (prestige): US %+.1f, China %+.1f, Russia %+.1f" % [prest[0] / runs, prest[1] / runs, prest[2] / runs])
	print("  budget at the end (IP): US %.1f, China %.1f, Russia %.1f" % [budget_end[0] / runs, budget_end[1] / runs, budget_end[2] / runs])
	var keys := groups.keys()
	keys.sort()
	print("  moves started per game by group: " + ", ".join(PackedStringArray(keys.map(func(k): return "%s %.1f" % [k, groups[k] / float(runs)]))))
	print("  warning signs of disinformation seen by the US per game %.1f;  retaliations per game: US %.1f, China %.1f, Russia %.1f" % [tot["Signs of a disinformation campaign"] / float(runs),
		retal[0] / float(runs), retal[1] / float(runs), retal[2] / float(runs)])
	print("  standoffs per game %.1f (ended at step 1: %d, 2: %d, 3: %d, 4: %d, 5: %d; mediated %d); won by US %d, China %d, Russia %d; WARS %d of %d games" % [
		sd_n / float(runs), sd_steps[1], sd_steps[2], sd_steps[3], sd_steps[4], sd_steps[5], sd_mediated, sd_wins[0], sd_wins[1], sd_wins[2], wars, runs])
	print("  World Tension at the end %.0f; credibility at the end: US %.0f, China %.0f, Russia %.0f" % [wt_end / runs, cred_end[0] / runs, cred_end[1] / runs, cred_end[2] / runs])
	print("  research nodes by 2035: US %.1f, China %.1f, Russia %.1f (of %d)" % [researched_n[0] / float(runs), researched_n[1] / float(runs), researched_n[2] / float(runs), Rules.RESEARCH.size()])
	var wkeys := watch.keys()
	wkeys.sort()
	print("  selected actions started per game: " + ", ".join(PackedStringArray(wkeys.map(func(k): return "%s %.1f" % [k, watch[k] / float(runs)]))))
	var pk := places.keys()
	pk.sort_custom(func(a, b): return places[a] > places[b])
	print("  where: " + ", ".join(PackedStringArray(pk.slice(0, 14).map(func(k): return "%s (%d)" % [k, places[k]]))))
	quit()
