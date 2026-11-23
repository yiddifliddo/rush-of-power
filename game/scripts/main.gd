extends Node
## Rush of Power v0.3.4 - top-level flow:
## title -> choose power -> briefing -> map (dossier, actions, diplomacy, menu)
## -> end quarter -> standoffs over your moves -> briefing ... -> results after
## 2035 Q4 (or straight after a nuclear war).

const VERSION := "0.3.4"

const UiTheme = preload("res://scripts/ui_theme.gd")
const WorldMap = preload("res://scripts/world_map.gd")
const Hud = preload("res://scripts/hud.gd")
const TitleScreen = preload("res://scripts/title_screen.gd")
const PauseMenu = preload("res://scripts/pause_menu.gd")
const GameState = preload("res://scripts/sim/game_state.gd")
const PowerSelect = preload("res://scripts/ui/power_select.gd")
const Dossier = preload("res://scripts/ui/dossier.gd")
const ActionMenu = preload("res://scripts/ui/action_menu.gd")
const Briefing = preload("res://scripts/ui/briefing.gd")
const Diplomacy = preload("res://scripts/ui/diplomacy.gd")
const Results = preload("res://scripts/ui/results.gd")
const Advisors = preload("res://scripts/ui/advisors.gd")
const Research = preload("res://scripts/ui/research.gd")
const Standoff = preload("res://scripts/ui/standoff.gd")
const WarEnding = preload("res://scripts/ui/war_ending.gd")
const HowToPlay = preload("res://scripts/ui/how_to_play.gd")

var ui_theme: Theme
var world_map: Node2D
var hud: Control
var title: Control
var pause: Control
var power_select: Control
var dossier: Control
var action_menu: Control
var briefing: Control
var diplomacy: Control
var results: Control
var advisors: Control
var research: Control
var standoff: Control
var war_ending: Control
var how_to_play: Control
var _howto_from_title := false
var overlays: Array = []
var game = null
var on_batocera := false
var _pending_standoffs: Array = []
var _standoff_return := -1      ## dossier to return to after a standoff you started


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	on_batocera = args.has("--batocera")
	ui_theme = UiTheme.build()

	world_map = WorldMap.new()
	world_map.name = "WorldMap"
	add_child(world_map)

	hud = Hud.new()
	_layer(1).add_child(hud)
	hud.setup(world_map, ui_theme, VERSION)

	var over := _layer(2)
	power_select = _overlay(over, PowerSelect)
	dossier = _overlay(over, Dossier)
	action_menu = _overlay(over, ActionMenu)
	briefing = _overlay(over, Briefing)
	diplomacy = _overlay(over, Diplomacy)
	results = _overlay(over, Results)
	advisors = _overlay(over, Advisors)
	research = _overlay(over, Research)
	standoff = _overlay(over, Standoff)
	war_ending = _overlay(over, WarEnding)
	war_ending.world_map = world_map
	how_to_play = _overlay(over, HowToPlay)

	title = TitleScreen.new()
	_layer(3).add_child(title)
	title.setup(ui_theme, VERSION, on_batocera)
	pause = PauseMenu.new()
	_layer(4).add_child(pause)
	pause.setup(ui_theme, on_batocera)
	pause.visible = false

	title.new_game_requested.connect(choose_power)
	title.start_requested.connect(explore_map)
	title.quit_requested.connect(quit_game)
	power_select.chosen.connect(start_game)
	power_select.closed.connect(show_title)
	dossier.closed.connect(to_map)
	dossier.act_requested.connect(open_actions)
	action_menu.closed.connect(func(): open_dossier(action_menu.index))
	action_menu.changed.connect(_refresh_after_change)
	briefing.closed.connect(to_map)
	briefing.goto_country.connect(goto_country)
	diplomacy.closed.connect(to_map)
	diplomacy.goto_country.connect(open_dossier)
	results.closed.connect(show_title)
	pause.advisors_requested.connect(func(): open_advisors(-1))
	dossier.advise_requested.connect(open_advisors)
	advisors.closed.connect(func(): open_dossier(advisors.country) if advisors.country >= 0 else to_map())
	advisors.changed.connect(_refresh_after_change)
	pause.research_requested.connect(open_research)
	research.closed.connect(to_map)
	research.changed.connect(_refresh_after_change)
	standoff.finished.connect(_standoff_done)
	war_ending.closed.connect(show_title)
	title.howto_requested.connect(func(): open_howto(true))
	pause.howto_requested.connect(func(): open_howto(false))
	how_to_play.closed.connect(func(): show_title() if _howto_from_title else open_menu())
	dossier.challenge_requested.connect(open_challenge)
	pause.resume_requested.connect(to_map)
	pause.end_turn_requested.connect(end_quarter)
	pause.diplomacy_requested.connect(open_diplomacy)
	pause.briefing_requested.connect(show_briefing)
	pause.title_requested.connect(show_title)
	pause.quit_requested.connect(quit_game)
	world_map.menu_requested.connect(open_menu)
	world_map.country_activated.connect(open_dossier)
	world_map.diplomacy_requested.connect(open_diplomacy)
	show_title()

	for a in args:
		for tool in [["--tour=", "res://tests/screenshot_tour.gd"], ["--autoplay=", "res://tests/autoplay.gd"]]:
			if a.begins_with(tool[0]):
				var tool_script: Script = load(tool[1])
				if tool_script:
					var node: Node = tool_script.new()
					node.set("out_dir", a.substr(tool[0].length()))
					node.set("main", self)
					add_child(node)


func _layer(n: int) -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = n
	add_child(l)
	return l


func _overlay(layer: CanvasLayer, script: Script) -> Control:
	var o: Control = script.new()
	layer.add_child(o)
	o.setup(ui_theme)
	overlays.append(o)
	return o


func _hide_all() -> void:
	for o in overlays:
		o.visible = false
	pause.visible = false
	get_viewport().gui_release_focus()


func _open(o: Control) -> void:
	_hide_all()
	hud.visible = false
	world_map.set_interactive(false)
	o.game = game


# --- screens ---------------------------------------------------------------------
func show_title() -> void:
	_hide_all()
	game = null
	world_map.game = null
	world_map.set_view_mode(0)
	hud.set_game(null)
	hud.visible = false
	title.visible = true
	world_map.set_attract(true)
	title.focus_default()


func explore_map() -> void:
	title.visible = false
	get_viewport().gui_release_focus()
	hud.visible = true
	world_map.set_interactive(true)
	world_map.show_world()
	hud.toast("Use the D-pad to pick a country", 2.4)


func choose_power() -> void:
	title.visible = false
	_open(power_select)
	var preview := GameState.new()
	preview.setup(world_map.data, 0, 1)
	power_select.show_choices(preview)


func start_game(p: int) -> void:
	game = GameState.new()
	if not game.setup(world_map.data, p):
		push_error(game.error)
		show_title()
		return
	for o in overlays:
		o.game = game
	world_map.game = game
	world_map.set_view_mode(0)
	world_map.clear_selection()
	hud.set_game(game)
	hud.visible = true
	world_map.set_interactive(true)
	world_map.show_world()
	show_briefing()


func show_briefing() -> void:
	_open(briefing)
	briefing.show_briefing()


func to_map() -> void:
	_hide_all()
	hud.visible = game != null or not title.visible
	if game != null or not title.visible:
		world_map.set_interactive(true)
	hud.refresh_game()


func goto_country(i: int) -> void:
	to_map()
	world_map.select(i)
	world_map.focus_country(i)


func open_dossier(i: int) -> void:
	if game == null or i < 0:
		return
	_open(dossier)
	world_map.select(i, false)
	dossier.show_country(i)


func open_actions(i: int) -> void:
	_open(action_menu)
	action_menu.show_for(i)


func open_advisors(i: int = -1) -> void:
	if game == null:
		return
	_open(advisors)
	advisors.show_for(i)


func open_research() -> void:
	if game == null:
		return
	_open(research)
	research.show_tree()


func open_howto(from_title: bool) -> void:
	_howto_from_title = from_title
	title.visible = false
	_open(how_to_play)
	how_to_play.show_page(0)


func open_diplomacy() -> void:
	if game == null:
		return
	_open(diplomacy)
	diplomacy.open()


func open_menu() -> void:
	_hide_all()
	hud.visible = false
	world_map.set_interactive(false)
	pause.configure(game)
	pause.visible = true
	pause.focus_default()


func end_quarter() -> void:
	if game == null:
		return
	_hide_all()
	# v0.3.0: rivals object to your new moves before the quarter ends
	_pending_standoffs = game.challenges_to_player() if game.ai_enabled else []
	_standoff_return = -1
	_next_standoff()


func _next_standoff() -> void:
	if game.game_over:
		_show_results()
		return
	if not _pending_standoffs.is_empty():
		_open(standoff)
		standoff.show_standoff(_pending_standoffs.pop_front())
		return
	game.end_turn()
	_refresh_after_change()
	if game.game_over:
		_show_results()
	else:
		show_briefing()


## You challenge a rival's move from the dossier.
func open_challenge(i: int, q: int, aid: String) -> void:
	if game == null:
		return
	_standoff_return = i
	_open(standoff)
	standoff.show_standoff(game.challenge(i, q, aid))


func _standoff_done() -> void:
	_refresh_after_change()
	if game.game_over:
		_show_results()
	elif _standoff_return >= 0:
		var i := _standoff_return
		_standoff_return = -1
		open_dossier(i)
	else:
		_next_standoff()


func _show_results() -> void:
	if game.nuclear_war:
		# v0.3.1: the war plays out over the world map
		_open(war_ending)
		world_map.clear_selection()
		world_map.set_view_mode(1)
		world_map.show_world(true)
		war_ending.play()
		return
	_open(results)
	results.show_results()


func _refresh_after_change() -> void:
	world_map.refresh_colors()
	hud.refresh_game()


func quit_game() -> void:
	get_tree().quit()
