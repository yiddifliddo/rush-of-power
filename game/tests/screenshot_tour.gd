extends Node
## Rush of Power v0.2.9 - developer tool: plays a scripted controller session
## (new game as the US, open a country, act, end the quarter) and saves
## screenshots. Not shipped in builds.
## Run:  godot --path game -- --tour=/some/folder

var out_dir := ""
var main: Node


func _ready() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _wait(1.4)
	await _shot("01_title")
	_press(JOY_BUTTON_A)                       # New Game
	await _wait(0.8)
	await _shot("02_choose_power")
	_press(JOY_BUTTON_A)                       # United States
	await _wait(1.2)
	await _shot("03_opening_briefing")
	_press(JOY_BUTTON_B)                       # to the map
	await _wait(1.2)
	await _shot("04_map_your_alignment")
	for i in 6:                                # region jumps to Sub-Saharan Africa
		_press(JOY_BUTTON_RIGHT_SHOULDER)
		await _wait(0.2)
	await _wait(1.0)
	_press(JOY_BUTTON_A)                       # open the dossier
	await _wait(0.8)
	await _shot("05_dossier_overview")
	_press(JOY_BUTTON_RIGHT_SHOULDER)          # Relations tab
	await _wait(0.6)
	await _shot("06_dossier_relations")
	_press(JOY_BUTTON_A)                       # Act here
	await _wait(0.8)
	_press(JOY_BUTTON_DPAD_RIGHT)              # level 2
	await _wait(0.5)
	await _shot("07_action_wheel")
	_press(JOY_BUTTON_A)                       # confirm
	await _wait(0.6)
	await _shot("08_action_confirmed")
	for i in 3:                                # Shadow group
		_press(JOY_BUTTON_RIGHT_SHOULDER)
		await _wait(0.25)
	_press(JOY_BUTTON_DPAD_DOWN)               # "Fake news campaign"
	await _wait(0.5)
	await _shot("08a_fake_news")
	for i in 3:                                # down to "Cut undersea cables"
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.2)
	_press(JOY_BUTTON_DPAD_RIGHT)              # false flag level
	await _wait(0.5)
	await _shot("08b_grey_zone_false_flag")
	for i in 3:                                # down to "State hacking" (Espionage)
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.2)
	_press(JOY_BUTTON_A)                       # start espionage in Nigeria
	await _wait(0.6)
	await _shot("08c_espionage_started")
	_press(JOY_BUTTON_B)                       # back to the dossier (Relations)
	await _wait(0.4)
	for i in 3:                                # -> Actions here (with Intelligence)
		_press(JOY_BUTTON_RIGHT_SHOULDER)
		await _wait(0.25)
	await _wait(0.4)
	await _shot("08d_dossier_intelligence")
	for i in 2:                                # -> Security
		_press(JOY_BUTTON_LEFT_SHOULDER)
		await _wait(0.25)
	await _wait(0.4)
	await _shot("08e_dossier_security")
	_press(JOY_BUTTON_B)                       # back to the map
	await _wait(0.4)
	_press(JOY_BUTTON_START)                   # menu -> Advisory board
	await _wait(0.5)
	for i in 3:
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.2)
	_press(JOY_BUTTON_A)
	await _wait(1.0)
	await _shot("08f_advisory_board")
	_press(JOY_BUTTON_B)                       # back to the map
	await _wait(0.6)
	main.game.rp[main.game.player] = 40        # tour only: some banked points to spend
	_press(JOY_BUTTON_START)                   # menu -> Research
	await _wait(0.5)
	for i in 4:
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.2)
	_press(JOY_BUTTON_A)
	await _wait(1.0)
	_press(JOY_BUTTON_DPAD_RIGHT)              # Security branch
	await _wait(0.2)
	_press(JOY_BUTTON_DPAD_RIGHT)              # Diplomatic branch
	await _wait(0.2)
	_press(JOY_BUTTON_A)                       # research Summit diplomacy
	await _wait(0.6)
	for i in 2:                                # -> the American power (signature) branch
		_press(JOY_BUTTON_DPAD_RIGHT)
		await _wait(0.2)
	_press(JOY_BUTTON_A)                       # research Dollar swap lines
	await _wait(0.8)
	await _shot("08g_research")
	_press(JOY_BUTTON_B)                       # back to the map
	await _wait(0.6)
	_press(JOY_BUTTON_Y)                       # Spheres of influence
	await _wait(0.4)
	_press(JOY_BUTTON_X)
	await _wait(1.2)
	await _shot("09_spheres_of_influence")
	_press(JOY_BUTTON_BACK)                    # Diplomacy
	await _wait(0.8)
	await _shot("10_diplomacy")
	_press(JOY_BUTTON_B)
	await _wait(0.4)
	_press(JOY_BUTTON_START)                   # menu
	await _wait(0.6)
	await _shot("11_menu")
	_press(JOY_BUTTON_A)                       # End quarter
	await _wait(1.5)
	await _shot("12_briefing_q2")
	_press(JOY_BUTTON_B)                       # to the map (Nigeria still selected)
	await _wait(0.8)
	_press(JOY_BUTTON_A)                       # dossier
	await _wait(0.8)
	_press(JOY_BUTTON_A)                       # Act here (opens on the last group: Shadow)
	await _wait(0.8)
	_press(JOY_BUTTON_RIGHT_SHOULDER)          # -> Economic
	await _wait(0.4)
	for i in 7:                                # down to the signature move
		_press(JOY_BUTTON_DPAD_DOWN)
		await _wait(0.2)
	await _wait(0.4)
	await _shot("13_signature_move")
	# v0.3.0: China objects to US troops where it cares most (tour only: the move is placed directly)
	var g = main.game
	var Standoffs: Script = load("res://scripts/sim/standoffs.gd")
	var spot := -1
	for i in g.scored:
		if not g.is_power(i) and g.countries[i].weight >= 4.0 and (spot < 0 or Standoffs.care(g, 1, i) > Standoffs.care(g, 1, spot)):
			spot = i
	g.actions[g.player][spot] = {"troops": {"level": 1, "streak": 0, "started": g.turn}}
	main._open(main.standoff)
	main.standoff.show_standoff(Standoffs.start(g, 1, g.player, spot, "troops"))
	await _wait(1.0)
	await _shot("14_standoff")
	_press(JOY_BUTTON_A)                       # Stand firm
	await _wait(1.0)
	await _shot("15_standoff_stand_firm")
	# a rival's new move you can challenge from the dossier
	var nga := -1
	for c in g.countries:
		if c.id == "NGA":
			nga = c.i
	g.actions[1][nga] = {"arms_govt": {"level": 1, "streak": 0, "started": g.turn - 1}}
	main.open_dossier(nga)
	await _wait(1.0)
	await _shot("16_dossier_challenge")
	# v0.3.1: How to play, from the menu
	main.open_howto(false)
	await _wait(0.8)
	await _shot("16b_how_to_play")
	for i in 6:                                # -> page 7, Standoffs
		_press(JOY_BUTTON_RIGHT_SHOULDER)
		await _wait(0.25)
	await _wait(0.5)
	await _shot("16c_how_to_play_standoffs")
	# the war ending (tour only)
	g.nuclear_war = true
	g.standoff_results.append({"step": 6, "turn": g.turn, "i": spot, "challenger": 1, "mover": g.player, "aid": "troops",
		"text": "An accident during the strategic alert set off the war nobody wanted."})
	main._show_results()
	await _wait(2.6)
	await _shot("17a_war_launches")
	await _wait(2.4)
	await _shot("17b_war_impacts")
	await _wait(3.4)
	await _shot("17c_war_ash")
	await _wait(4.0)
	await _shot("17d_war_verdict")
	print("TOUR DONE")
	get_tree().quit()


func _press(button: JoyButton) -> void:
	var down := InputEventJoypadButton.new()
	down.button_index = button
	down.pressed = true
	down.device = 0
	Input.parse_input_event(down)
	var up := InputEventJoypadButton.new()
	up.button_index = button
	up.pressed = false
	up.device = 0
	Input.parse_input_event.call_deferred(up)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)
