extends Node
## Rush of Power v0.2.4 - developer tool: plays a whole game (2026 Q1 - 2035 Q4)
## through the real screens, with the player's moves chosen by the same AI the
## rivals use, and writes report.json plus screenshots. Not shipped in builds.
## Run:  godot --path game -- --autoplay=/some/folder [--power=0|1|2] [--seed=N]

const Ai = preload("res://scripts/sim/ai.gd")
const Rules = preload("res://scripts/sim/rules.gd")

var out_dir := ""
var main: Node
var power := 0
var seed_value := 2026


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--power="):
			power = int(a.substr(8))
		elif a.begins_with("--seed="):
			seed_value = int(a.substr(7))
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _wait(1.0)
	main.title.visible = false               # as choose_power() does in a real game
	main.start_game(power)
	var game = main.game
	game.rng.seed = seed_value
	game.ai_enabled = false
	main.to_map()
	main.world_map.set_view_mode(1)
	main.world_map.show_world(true)
	await _wait(0.8)
	await _shot("map_2026_start")
	var report := {"player": power, "seed": seed_value, "quarters": [], "starts": [], "events": []}
	report.quarters.append(_snapshot(game, -1))
	while not game.game_over:
		var before := _keys(game)
		for p in 3:
			Ai.plan(game, p)
		var after := _keys(game)
		for p in 3:
			for k in after[p]:
				if not before[p].has(k) or before[p][k] < after[p][k]:
					var parts: PackedStringArray = k.split("|")
					var i := int(parts[0])
					var c: Dictionary = game.countries[i]
					report.starts.append({"turn": game.turn, "power": p, "country": c.name, "region": c.region,
						"weight": snappedf(c.weight, 0.1), "action": parts[1], "group": Rules.ACTIONS[parts[1]].group,
						"level": after[p][k]})
		var t: int = game.turn
		main.end_quarter()
		for item in game.news:
			if _is_event(item.text):
				report.events.append({"turn": t, "date": game.date_text(t), "text": item.text, "why": item.why, "tone": item.tone})
		report.quarters.append(_snapshot(game, t))
		if game.turn == 20:
			main.to_map()
			main.world_map.set_view_mode(1)
			main.world_map.show_world(true)
			await _wait(0.6)
			await _shot("map_2031_midgame")
		if not game.game_over:
			main.to_map()
		await get_tree().process_frame
	await _wait(0.8)
	await _shot("results_screen")
	main._hide_all()
	main.hud.visible = true
	main.world_map.set_interactive(true)
	main.world_map.set_view_mode(1)
	main.world_map.show_world(true)
	await _wait(0.8)
	await _shot("map_2035_end")
	report["ranking"] = game.ranking()
	var final := []
	for i in game.scored:
		var c: Dictionary = game.countries[i]
		final.append({"country": c.name, "weight": snappedf(c.weight, 0.1), "us": snappedf(c.align[0], 0.1),
			"cn": snappedf(c.align[1], 0.1), "ru": snappedf(c.align[2], 0.1), "start_us": report.quarters[0].align_by_id[c.id][0],
			"start_cn": report.quarters[0].align_by_id[c.id][1], "start_ru": report.quarters[0].align_by_id[c.id][2]})
	report["countries"] = final
	for q in report.quarters:
		q.erase("align_by_id")
	var f := FileAccess.open(out_dir.path_join("report.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(report))
	f.close()
	print("AUTOPLAY DONE")
	get_tree().quit()


func _keys(game) -> Array:
	var out := [{}, {}, {}]
	for p in 3:
		for i in game.actions[p]:
			for aid in game.actions[p][i]:
				out[p]["%d|%s" % [i, aid]] = game.actions[p][i][aid].level
	return out


func _snapshot(game, t: int) -> Dictionary:
	var lean := [0, 0, 0]
	var warm := [0, 0, 0]
	var close := [0, 0, 0]
	var hostile := [0, 0, 0]
	var active := [{}, {}, {}]
	var aligns := {}
	for i in game.scored:
		var c: Dictionary = game.countries[i]
		aligns[c.id] = [snappedf(c.align[0], 0.1), snappedf(c.align[1], 0.1), snappedf(c.align[2], 0.1)]
		var best := -1
		for p in 3:
			if c.align[p] >= 30.0:
				warm[p] += 1
			if c.align[p] >= 60.0:
				close[p] += 1
			if c.align[p] <= -60.0:
				hostile[p] += 1
			if c.align[p] >= 10.0 and (best < 0 or c.align[p] > c.align[best]):
				best = p
		if best >= 0:
			lean[best] += 1
	for p in 3:
		for i in game.actions[p]:
			for aid in game.actions[p][i]:
				var g: String = Rules.ACTIONS[aid].group
				active[p][g] = active[p].get(g, 0) + 1
	return {"turn": t + 1, "date": game.date_text(t + 1) if t + 1 < 40 else "2035 end", "standing": game.standing.duplicate(),
		"gain": [game.standing[0] - game.start_standing[0], game.standing[1] - game.start_standing[1], game.standing[2] - game.start_standing[2]],
		"budget": game.budget.duplicate(), "committed": [game.committed(0), game.committed(1), game.committed(2)],
		"lean": lean, "warm": warm, "close": close, "hostile": hostile, "active": active, "align_by_id": aligns}


func _is_event(text: String) -> bool:
	for key in ["Revolution", "Coup", "opposition wins", "exposed", "scandal", " sign a ", "shaken", "fighting escalates", "Budget squeeze"]:
		if text.find(key) >= 0:
			return true
	return false


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)
