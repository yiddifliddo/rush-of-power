extends "res://scripts/ui/overlay.gd"
## Rush of Power v0.3.0 - the Standoff screen (DESIGN 10.5). A rival objects to your
## move, or you object to theirs. Shows the escalation ladder, what is at risk, both
## sides' credibility, World Tension, the rival's message and the advisors' read.
## Stand firm climbs one step, Back down ends it, Accept mediation (when offered)
## scales the move back. The computer answers straight after your choice.

signal finished

const Standoffs = preload("res://scripts/sim/standoffs.gd")
const WAR_RED := Color("e0564a")

var sd: Dictionary = {}
var _title: Label
var _sub: Label
var _ladder: VBoxContainer
var _info: VBoxContainer
var _log: Label
var _firm: Button
var _back: Button
var _mediate: Button
var _cont: Button
var _hint: Label
var _war_armed := false


func setup(ui_theme: Theme) -> void:
	init_overlay(ui_theme, 0.86)
	var panel := make_panel(110, 60, 110, 60)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	_title = UiTheme.label("", 44, Color.WHITE)
	_title.add_theme_font_override("font", UiTheme.heavy_font(0.8))
	v.add_child(_title)
	_sub = UiTheme.label("", 26, UiTheme.TEXT)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	_ladder = VBoxContainer.new()
	_ladder.custom_minimum_size = Vector2(600, 0)
	_ladder.add_theme_constant_override("separation", 8)
	row.add_child(_ladder)
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 9)
	row.add_child(_info)
	_log = UiTheme.label("", 20, UiTheme.MUTED)
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_log)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 18)
	v.add_child(buttons)
	_firm = _button(buttons, func(): _choose("firm"))
	_back = _button(buttons, func(): _choose("back"))
	_mediate = _button(buttons, func(): _choose("mediate"))
	_cont = _button(buttons, func(): finished.emit())
	_cont.text = "Continue"
	_hint = UiTheme.label("", 20, UiTheme.DIM)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	buttons.add_child(_hint)


func _button(parent: Control, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 70)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func show_standoff(s: Dictionary) -> void:
	sd = s
	_war_armed = false
	_computer_turns()
	refresh()
	open()


## The computer answers until it is your turn or the standoff is over.
func _computer_turns() -> void:
	var guard := 0
	while not sd.over and sd.turn_of != game.player and guard < 12:
		Standoffs.respond(game, sd, Standoffs.ai_choice(game, sd, sd.turn_of))
		guard += 1


func _choose(choice: String) -> void:
	if sd.over or sd.turn_of != game.player:
		return
	if choice == "firm" and sd.step >= 5 and not _war_armed:
		_war_armed = true          # war needs a second press
		refresh()
		_firm.grab_focus.call_deferred()
		return
	_war_armed = false
	Standoffs.respond(game, sd, choice)
	_computer_turns()
	refresh()
	focus_default()


func _them() -> int:
	return Standoffs.other(sd, game.player)


func refresh() -> void:
	var p: int = game.player
	var q: int = _them()
	var c: Dictionary = game.countries[sd.i]
	var what: String = Rules.ACTIONS[sd.aid].name.to_lower()
	_title.text = "STANDOFF over %s" % c.name
	if sd.challenger == p:
		_sub.text = "You object to %s's %s in %s." % [Rules.POWER_NAMES[q], what, c.name]
	else:
		_sub.text = "%s objects to your %s in %s." % [Rules.POWER_NAMES[q], what, c.name]
	_sub.add_theme_color_override("font_color", UiTheme.TEXT)
	if sd.over:
		_sub.text = sd.result
		_sub.add_theme_color_override("font_color", WAR_RED if sd.step >= 6 else (Color("5fb27a") if sd.winner == p else (UiTheme.ACCENT if sd.winner < 0 else Color("e06a5a"))))
	_draw_ladder()
	_draw_info(p, q, c)
	_log.text = "So far:  " + "   ·   ".join(PackedStringArray(sd.log))
	_draw_buttons(q)


func _draw_ladder() -> void:
	clear(_ladder)
	_ladder.add_child(UiTheme.label("The escalation ladder", 24, UiTheme.MUTED))
	for step in range(6, 0, -1):
		var pc := PanelContainer.new()
		var current: bool = step == sd.step
		var edge := WAR_RED if step == 6 else UiTheme.ACCENT
		pc.add_theme_stylebox_override("panel", UiTheme.box(Color(edge, 0.16) if current else Color(0, 0, 0, 0.18),
			edge if current else Color(1, 1, 1, 0.08), 3 if current else 1, 8, 10))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		pc.add_child(h)
		var col: Color = WAR_RED if step == 6 else (Color.WHITE if current else (UiTheme.TEXT if step < sd.step else UiTheme.DIM))
		var n := UiTheme.label("%d" % step, 28, col)
		n.custom_minimum_size = Vector2(30, 0)
		h.add_child(n)
		var nm := UiTheme.label(Rules.STEP_NAMES[step], 28, col)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nm)
		var mark := ""
		if current:
			mark = "WAR" if step == 6 else "<- now"
		elif step < sd.step:
			mark = "passed"
		elif step >= 2 and step <= 5:
			mark = "%d%% cost" % int(Rules.STEP_COST[step] * 100.0)
		h.add_child(UiTheme.label(mark, 22, UiTheme.ACCENT if current else UiTheme.MUTED))
		_ladder.add_child(pc)


func _line(text: String, size: int = 23, color: Color = UiTheme.TEXT) -> void:
	var l := UiTheme.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_child(l)


func _draw_info(p: int, q: int, c: Dictionary) -> void:
	clear(_info)
	var cost: float = Standoffs.cost_now(sd)
	_line("Standing at risk: %.1f  (5 + %s's weight %.1f)" % [sd.at_risk, c.name, c.weight], 24, Color.WHITE)
	if not sd.over:
		var lose := "no Standing lost (the quiet word stays private)" if sd.step <= 1 else \
			"%.1f x %d%% = %.1f Standing, -10 credibility, and the world tilts towards %s" % [sd.at_risk, int(Rules.STEP_COST[sd.step] * 100.0), cost, Rules.POWER_SHORT[q]]
		_line("If you back down now: " + lose + ".", 22)
		var act_name: String = Rules.ACTIONS[sd.aid].name.to_lower()
		if sd.mover == p:
			_line("Backing down calls off your %s." % act_name, 20, UiTheme.MUTED)
		else:
			_line("If %s backs down, its %s is called off." % [Rules.POWER_SHORT[q], act_name], 20, UiTheme.MUTED)
	_line("Credibility:  you %d  ·  %s %d     (how far rivals believe your threats)" % [int(game.credibility[p]), Rules.POWER_SHORT[q], int(game.credibility[q])], 22)
	var wt: float = game.world_tension
	_line("World Tension: %d  (%s)   ·   accident risk at Strategic alert %d%%" % [int(wt), tension_band(wt), int(round((0.02 + wt / 1000.0) * 100.0))], 22,
		WAR_RED if wt >= 60.0 else UiTheme.TEXT)
	if sd.has("said"):
		var by: int = sd.get("said_by", q)
		_info.add_child(HSeparator.new())
		_line("%s:  \"%s\"" % ["Your message" if by == p else Rules.POWER_NAMES[by], sd.said], 24,
			Rules.POWER_COLORS[by].lightened(0.35))
	if sd.over:
		return
	_info.add_child(HSeparator.new())
	_line("Your advisors", 24, UiTheme.ACCENT)
	_line("Defence:  " + _defence_read(p, q), 22)
	_line("Diplomacy:  " + _diplomacy_read(q), 22)


func _defence_read(p: int, q: int) -> String:
	var them: String = Rules.POWER_SHORT[q]
	if sd.step >= 5:
		return "Standing firm now means war. Nobody wins a nuclear war: back down, or accept mediation if it is offered."
	var nxt: Dictionary = sd.duplicate(true)
	nxt.step += 1
	nxt.turn_of = q
	nxt.mediation = false
	if nxt.step >= 5:
		return "%s won't choose war: at Strategic alert it will back down. But each exchange there risks an accident (%d%%) that starts a war." % [them,
			int(round((0.02 + game.world_tension / 1000.0) * 100.0))]
	var chance: float = Standoffs.ai_firm_chance(game, nxt, q)
	var sure: float = maxf(chance, 1.0 - chance)
	var conf := "almost certain" if sure >= 0.95 else "%d%% sure" % int(round(sure * 100.0))
	if chance >= 0.75:
		return "if you stand firm, %s will push on to %s (%s)." % [them, Rules.STEP_NAMES[nxt.step + 1].to_lower(), conf]
	if chance <= 0.25:
		return "if you stand firm, %s will most likely back down (%s)." % [them, conf]
	return "a close call: %s may push on to %s or back down (%d%% it pushes on)." % [them, Rules.STEP_NAMES[nxt.step + 1].to_lower(), int(round(chance * 100.0))]


func _diplomacy_read(q: int) -> String:
	if sd.mediation:
		var share: float = 0.3 * Standoffs.cost_now(sd)
		var t := "%s offers to mediate: the %s is scaled back one level and each side pays %.1f Standing. World Tension falls by 10." % [sd.mediator,
			Rules.ACTIONS[sd.aid].name.to_lower(), share]
		if sd.get("accepted_by", -1) == q:
			t += " %s has already accepted." % Rules.POWER_SHORT[q]
		elif Standoffs.ai_ratio(game, sd, q) >= 1.4:
			t += " %s seems too determined to accept." % Rules.POWER_SHORT[q]
		return t
	if sd.get("refused_by", -1) == q:
		return "%s turned down mediation. There may be no more offers." % Rules.POWER_SHORT[q]
	if sd.step < 3:
		return "a mediator may step in from Sanctions threat (about %d%% each step)." % int(round((0.10 + game.world_tension / 400.0) * 100.0))
	return "no mediator has stepped in yet (about %d%% each step)." % int(round((0.10 + game.world_tension / 400.0) * 100.0))


static func tension_band(wt: float) -> String:
	if wt < 20.0:
		return "calm"
	if wt < 40.0:
		return "uneasy"
	if wt < 60.0:
		return "tense"
	if wt < 80.0:
		return "dangerous"
	return "on the brink"


func _draw_buttons(q: int) -> void:
	var mine: bool = not sd.over and sd.turn_of == game.player
	_firm.visible = mine
	_back.visible = mine
	_mediate.visible = mine and sd.mediation
	_cont.visible = sd.over
	if mine:
		if sd.step >= 5:
			_firm.text = "CONFIRM WAR - nobody wins" if _war_armed else "Refuse to back down: WAR"
			_firm.add_theme_color_override("font_color", WAR_RED)
		else:
			_firm.text = "Stand firm: %s" % Rules.STEP_NAMES[sd.step + 1]
			_firm.remove_theme_color_override("font_color")
		var cost: float = Standoffs.cost_now(sd)
		_back.text = "Back down" + (" (-%.1f Standing)" % cost if cost > 0.0 else "")
		_mediate.text = "Accept mediation by %s" % sd.mediator
	_hint.text = "A  Choose     You can't walk away: stand firm, back down or settle." if mine else ""
	if sd.over and sd.step >= 6:
		_cont.text = "The end"
	else:
		_cont.text = "Continue"


func focus_default() -> void:
	if sd.is_empty():
		return
	if sd.over:
		_cont.grab_focus.call_deferred()
	elif _war_armed:
		_firm.grab_focus.call_deferred()
	elif sd.step >= 5:
		_back.grab_focus.call_deferred()      # never default to war
	else:
		_firm.grab_focus.call_deferred()


func on_back() -> void:
	if sd.over:
		finished.emit()
