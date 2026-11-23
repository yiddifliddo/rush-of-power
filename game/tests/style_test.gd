extends SceneTree
## Rush of Power v0.2.8 - developer tool: one power plays a single style against
## the two AI rivals, and the tool measures how the AIs react compared with a
## normal game (all three powers run by the AI, same seeds).
## Style "misinfo": up to 60% of the budget on fake news campaigns, kept running
## in the biggest countries where rivals are ahead. An exposed campaign is
## dropped and a new target chosen. The rest of the budget is played normally.
## Run:  godot --headless --path game --script res://tests/style_test.gd -- <power 0-2> <games> [first_seed]

const MapData = preload("res://scripts/map_data.gd")
const GameState = preload("res://scripts/sim/game_state.gd")
const Ai = preload("res://scripts/sim/ai.gd")
const Rules = preload("res://scripts/sim/rules.gd")

const SHARE := 0.6


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var me := int(args[0]) if args.size() > 0 else 2
	var games := int(args[1]) if args.size() > 1 else 4
	var first := int(args[2]) if args.size() > 2 else 300
	var map := MapData.new()
	map.load_file()
	print("Style test: %s plays misinformation against the AI (%d games)" % [Rules.POWER_NAMES[me], games])
	var res := {}
	for mode in ["normal", "misinfo"]:
		var t := {"gain": [0.0, 0.0, 0.0], "wins": [0, 0, 0], "my_fake": 0, "my_exposed": 0,
			"counter_on_me": 0, "spies_on_me": 0, "counter_any": [0, 0, 0], "hack_any": [0, 0, 0],
			"campaigns_vs_me": 0, "stability_hit": 0.0, "elections_tilted": 0, "prestige": 0.0}
		for g in games:
			var gs := GameState.new()
			gs.setup(map, me, first + g)
			gs.ai_enabled = false
			var targets := {}   # countries where I have run fake news
			var cooldown := {}  # country -> turn it may be targeted again
			while not gs.game_over:
				var before := _keys(gs)
				if mode == "misinfo":
					_misinfo(gs, me, targets, cooldown)
				for q in 3:
					Ai.plan(gs, q)
				var after := _keys(gs)
				for q in 3:
					for k in after[q]:
						if before[q].has(k):
							continue
						var parts: PackedStringArray = k.split("|")
						var i := int(parts[0])
						var aid := parts[1]
						if q == me:
							if aid == "fake_news":
								t.my_fake += 1
							continue
						if aid == "counter_info":
							t.counter_any[q] += 1
							if targets.has(i):
								t.counter_on_me += 1
						if aid == "hack" and gs.level_of(q, i, "hack") == 1:
							t.hack_any[q] += 1
							if targets.has(i):
								t.spies_on_me += 1
						if (aid == "info" or aid == "fake_news") and gs.countries[i].align[me] >= 30.0:
							t.campaigns_vs_me += 1
				var stab_before := {}
				for i in targets:
					stab_before[i] = gs.countries[i].stability
				gs.end_turn()
				for item in gs.news:
					var txt: String = item.text
					if txt.begins_with(Rules.POWER_NAMES[me] + " exposed:") and txt.find("fake news") >= 0:
						t.my_exposed += 1
					if str(item.why).find("Your fake news campaign helped tilt it") >= 0:
						t.elections_tilted += 1
			var rk: Array = gs.ranking()
			t.wins[rk[0].power] += 1
			t.prestige += gs.prestige[me]
			for p in 3:
				t.gain[p] += gs.standing[p] - gs.start_standing[p]
		res[mode] = t
	for mode in res:
		var t: Dictionary = res[mode]
		var n := float(games)
		print("== %s ==" % mode)
		print("  Standing gained: US %+.1f, China %+.1f, Russia %+.1f   (pars %+.0f / %+.0f / %+.0f)" % [t.gain[0] / n, t.gain[1] / n, t.gain[2] / n, Rules.PAR[0], Rules.PAR[1], Rules.PAR[2]])
		print("  wins: US %d, China %d, Russia %d" % t.wins)
		print("  my fake news campaigns started %.1f, exposed %.1f, elections tilted %.1f, my prestige %+.1f" % [t.my_fake / n, t.my_exposed / n, t.elections_tilted / n, t.prestige / n])
		print("  AI counter-disinformation started: US %.1f, China %.1f, Russia %.1f; of these in my target countries %.1f" % [t.counter_any[0] / n, t.counter_any[1] / n, t.counter_any[2] / n, t.counter_on_me / n])
		print("  AI espionage started: US %.1f, China %.1f, Russia %.1f; in my target countries %.1f" % [t.hack_any[0] / n, t.hack_any[1] / n, t.hack_any[2] / n, t.spies_on_me / n])
		print("  AI campaigns started in countries that like me (align 30+): %.1f" % (t.campaigns_vs_me / n))
	quit()


## The misinformation player: drop exposed campaigns, then keep up to SHARE of the
## budget in fake news in the biggest countries where a rival is ahead.
func _misinfo(gs, me: int, targets: Dictionary, cooldown: Dictionary) -> void:
	for i in gs.actions[me].keys():
		var e = (gs.actions[me][i] as Dictionary).get("fake_news", null)
		if e != null and e.get("exposed_turn", -99) == gs.turn - 1:
			gs.set_action(me, i, "fake_news", 0)
			cooldown[i] = gs.turn + 4
	var spent := 0
	for i in gs.actions[me]:
		if (gs.actions[me][i] as Dictionary).has("fake_news"):
			spent += gs.action_cost(me, "fake_news", 1)
	var cand := []
	for i in gs.scored:
		var c: Dictionary = gs.countries[i]
		if gs.is_power(i) or gs.level_of(me, i, "fake_news") > 0 or gs.turn < cooldown.get(i, 0):
			continue
		var lead := 0.0
		for r in 3:
			if r != me and c.align[r] > c.align[me] + 10.0 and c.align[r] > 10.0:
				lead += c.align[r]
		if lead > 0.0:
			cand.append([c.weight * lead, i])
	cand.sort_custom(func(a, b): return a[0] > b[0])
	for k in cand:
		if spent + gs.action_cost(me, "fake_news", 1) > int(gs.budget[me] * SHARE):
			break
		if gs.set_action(me, k[1], "fake_news", 1) == "":
			spent += gs.action_cost(me, "fake_news", 1)
			targets[k[1]] = true


func _keys(gs) -> Array:
	var out := [{}, {}, {}]
	for q in 3:
		for i in gs.actions[q]:
			for aid in gs.actions[q][i]:
				out[q]["%d|%s" % [i, aid]] = gs.actions[q][i][aid].level
	return out
