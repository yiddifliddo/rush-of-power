extends "res://scripts/ui/overlay.gd"
## Rush of Power v0.2.9 - action wheel: pick a group (LB/RB), an action (D-pad
## up/down), a level (D-pad left/right), and confirm with A.

signal changed

var index := -1
var group := 0
var _wheel: Control
var _title: Label
var _budget: Label
var _list: VBoxContainer
var _detail: VBoxContainer
var _buttons: Array = []
var _focused_action := ""
var _pending := {}


func setup(ui_theme: Theme) -> void:
	init_overlay(ui_theme, 0.7)
	_wheel = Control.new()
	_wheel.position = Vector2(120, 250)
	_wheel.size = Vector2(560, 560)
	_wheel.draw.connect(_draw_wheel)
	add_child(_wheel)
	var head := VBoxContainer.new()
	head.position = Vector2(120, 70)
	add_child(head)
	_title = UiTheme.label("", 40, Color.WHITE)
	_title.add_theme_font_override("font", UiTheme.heavy_font(0.8))
	head.add_child(_title)
	_budget = UiTheme.label("", 24, UiTheme.MUTED)
	_budget.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_budget.custom_minimum_size = Vector2(620, 0)
	head.add_child(_budget)
	var panel := make_panel(780, 70, 90, 90)
	var cols := VBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	panel.add_child(cols)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	cols.add_child(_list)
	cols.add_child(HSeparator.new())
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 8)
	cols.add_child(_detail)
	# two rows under the wheel, so they never run into the detail panel
	var hints := GridContainer.new()
	hints.columns = 2
	hints.add_theme_constant_override("h_separation", 26)
	hints.add_theme_constant_override("v_separation", 12)
	hints.position = Vector2(120, 940)
	add_child(hints)
	hints.add_child(UiTheme.hint("LB RB", "Group"))
	hints.add_child(UiTheme.hint("D-pad", "Action / level"))
	hints.add_child(UiTheme.hint("A", "Confirm"))
	hints.add_child(UiTheme.hint("B", "Back"))


func show_for(i: int) -> void:
	index = i
	_pending.clear()
	refresh()
	open()


func refresh(keep: String = "") -> void:
	var c: Dictionary = game.countries[index]
	var p: int = game.player
	_title.text = "Act in " + c.name
	_budget.text = "Influence: %d of %d IP committed  ·  Covert fund: %d (%d committed)\n%s is %s (%+d) towards you" % [game.committed(p), game.budget[p],
		game.funds[p], game.committed_funds(p), c.name, Rules.band(c.align[p]), int(round(c.align[p]))]
	clear(_list)
	_buttons.clear()
	var heading := UiTheme.label(Rules.GROUP_NAMES[group] + " actions", 26, UiTheme.ACCENT)
	_list.add_child(heading)
	for aid in Rules.ACTIONS:
		if Rules.ACTIONS[aid].group != Rules.GROUPS[group]:
			continue
		# v0.2.9: signature moves appear only for their power, once researched
		if Rules.ACTIONS[aid].has("owner") and (Rules.ACTIONS[aid].owner != p or not game.has_tech(p, aid)):
			continue
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 25)
		var lvl: int = game.level_of(p, index, aid)
		var names: Array = game.level_names(p, index, aid)
		var status := ""
		if lvl > 0:
			status = ("active: " + names[lvl - 1]) if not names.is_empty() else (("active: level %d" % lvl) if Rules.levels(aid) > 1 else "active")
		elif Rules.ACTIONS[aid].has("cooldown"):
			var wait: int = game.ready_at[p].get(aid, 0) - game.turn
			if wait > 0:
				status = "recharging: %d quarter%s" % [wait, "" if wait == 1 else "s"]
			elif Rules.ACTIONS[aid].get("heavy", false):
				status = "signature move: ready"
		b.text = "%s%s" % [Rules.ACTIONS[aid].name, ("     ·  " + status) if status != "" else ""]
		b.focus_entered.connect(_on_focus.bind(aid))
		b.pressed.connect(_apply.bind(aid))
		b.set_meta("aid", aid)
		_list.add_child(b)
		_buttons.append(b)
	_wheel.queue_redraw()
	var target: Button = _buttons[0]
	for b in _buttons:
		if b.get_meta("aid") == keep:
			target = b
	target.grab_focus.call_deferred()


func focus_default() -> void:
	pass


func _on_focus(aid: String) -> void:
	_focused_action = aid
	if not _pending.has(aid):
		var cur: int = game.level_of(game.player, index, aid)
		_pending[aid] = cur if cur > 0 else 1
	_show_detail()


func _show_detail() -> void:
	clear(_detail)
	var aid := _focused_action
	if aid == "":
		return
	var p: int = game.player
	var spec: Dictionary = Rules.ACTIONS[aid]
	var cur: int = game.level_of(p, index, aid)
	var lvl: int = _pending.get(aid, 1)
	var maxl := Rules.levels(aid)
	var desc := UiTheme.label(spec.desc, 22, UiTheme.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(desc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(UiTheme.label("Level", 24, UiTheme.MUTED))
	var names: Array = game.level_names(p, index, aid)
	for k in range(0, maxl + 1):
		var text: String = "Stop" if k == 0 else (str(names[k - 1]) if not names.is_empty() else str(k))
		if not names.is_empty() and k != lvl and k != 0:
			text = str(k)
		var chip := UiTheme.label(" %s " % text, 26, UiTheme.ACCENT if k == lvl else (Color.WHITE if k == cur else UiTheme.DIM))
		if k == lvl:
			var pc := PanelContainer.new()
			pc.add_theme_stylebox_override("panel", UiTheme.box(Color(1, 0.78, 0.34, 0.12), UiTheme.ACCENT, 3, 8, 4))
			pc.add_child(chip)
			row.add_child(pc)
		else:
			row.add_child(chip)
	var unit := "from your covert fund," if Rules.currency(aid) == "funds" else "IP"
	var cost_text := "Free" if lvl == 0 else ("%d %s once" % [game.action_cost(p, aid, lvl), unit] if spec.get("one_off", false)
		else "%d %s a quarter" % [game.action_cost(p, aid, lvl), unit])
	cost_text = cost_text.replace("fund, a quarter", "fund a quarter")
	row.add_child(UiTheme.label("     " + cost_text, 24, Color.WHITE))
	_detail.add_child(row)
	# v0.2.9: on its own line, so a long note can't stretch the panel off screen
	var note := ""
	if Rules.STRENGTHS[p].has(aid):
		note = "Your strength: 25% cheaper, 50% stronger."
	elif Rules.WEAKNESSES[p].has(aid):
		note = "Your weakness: 25% weaker."
	if spec.has("cooldown"):
		var wait: int = game.ready_at[p].get(aid, 0) - game.turn
		note += ("  " if note != "" else "") + ("Recharging: ready in %d quarter%s." % [wait, "" if wait == 1 else "s"] if wait > 0
			else "Recharges for %d quarters after use." % int(spec.cooldown))
	if note != "":
		_detail.add_child(UiTheme.label(note, 22, UiTheme.ACCENT))
	var why: String = game.can_act(p, index, aid, lvl)
	if lvl == cur and lvl > 0:
		_detail.add_child(UiTheme.label("This is already running at that level.", 23, UiTheme.MUTED))
	elif why != "":
		_detail.add_child(UiTheme.label(why, 24, Color("e06a5a")))
	elif lvl == 0:
		_detail.add_child(UiTheme.label("Press A to stop this action." if cur > 0 else "Nothing to stop.", 23, UiTheme.MUTED))
	var moves_alignment: bool = (spec.base as Array).any(func(x): return x != 0) or aid == "treaty"
	var blunted: bool = spec.get("campaign", false) and game.countered(p, index)
	if lvl > 0 and spec.has("nudge"):
		var cc: Dictionary = game.countries[index]
		var others := 0.0
		for q in 3:
			if q != p:
				others += maxf(0.0, cc.align[q])
		var nud := Rules.impulse(spec.nudge * (Rules.COUNTER_EFFECT if blunted else 1.0), 1.0, 0, cc.align[p], others)
		var nl := UiTheme.label("While hidden, it nudges %s towards you: about %+.1f a quarter at first.%s" % [cc.name, nud,
			"  Blunted here by a rival's counter-disinformation." if blunted else ""], 22, UiTheme.MUTED)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(nl)
	elif lvl > 0 and not moves_alignment:
		var ml := UiTheme.label("This works through the economy, stability or intelligence, not directly through alignment.%s" % [
			"  Blunted here by a rival's counter-disinformation." if blunted else ""], 22, UiTheme.MUTED)
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(ml)
	if lvl > 0 and moves_alignment:
		var f: Dictionary = game.forecast(p, index, aid, lvl)
		var base: Dictionary = game.forecast(p, index, aid, 0)
		var c: Dictionary = game.countries[index]
		var line := "Forecast: alignment %+.1f next quarter (%+.1f without it)" % [f.change, base.change]
		_detail.add_child(UiTheme.label(line, 24, Color.WHITE))
		var eta_text: String
		if f.eta > 0:
			eta_text = "%s → %s in about %d quarter%s%s" % [Rules.band(c.align[p]), f.next_band, f.eta, "" if f.eta == 1 else "s",
				" (one-off boost)" if spec.get("one_off", false) else " if kept up"]
		else:
			eta_text = ("No change of band from this one-off boost." if spec.get("one_off", false)
				else "Stays %s over the next 6 years at this level." % Rules.band(c.align[p]))
		_detail.add_child(UiTheme.label(eta_text, 23, UiTheme.MUTED))
		var rivals := []
		for q in 3:
			if q != p and not (game.actions[q].get(index, {}) as Dictionary).is_empty():
				rivals.append(Rules.POWER_SHORT[q])
		if not rivals.is_empty():
			_detail.add_child(UiTheme.label("Also active here: " + ", ".join(PackedStringArray(rivals)) + ". New provocative rival moves can be challenged from the dossier.", 22, UiTheme.DIM))


func _apply(aid: String) -> void:
	var lvl: int = _pending.get(aid, 1)
	if lvl == game.level_of(game.player, index, aid):
		return
	var why: String = game.set_action(game.player, index, aid, lvl)
	if why == "":
		changed.emit()
	refresh(aid)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("tab_next") or event.is_action_pressed("tab_prev"):
		group = posmod(group + (1 if event.is_action_pressed("tab_next") else -1), Rules.GROUPS.size())
		_pending.clear()
		_focused_action = ""
		refresh()
		get_viewport().set_input_as_handled()
	elif _focused_action != "" and (event.is_action_pressed("map_left", true) or event.is_action_pressed("map_right", true)):
		var step := 1 if event.is_action_pressed("map_right", true) else -1
		_pending[_focused_action] = clampi(_pending.get(_focused_action, 1) + step, 0, Rules.levels(_focused_action))
		_show_detail()
		get_viewport().set_input_as_handled()


func _draw_wheel() -> void:
	var c := _wheel.size * 0.5
	var r := 250.0
	for k in 4:
		var a0: float = [0.0, PI * 0.5, -PI * 0.5, PI][k] - PI * 0.25
		var pts := PackedVector2Array([c])
		for s in 21:
			var a := a0 + PI * 0.5 * s / 20.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		var col := Color(0.32, 0.26, 0.1, 0.95) if k == group else Color(0.1, 0.15, 0.24, 0.92)
		_wheel.draw_colored_polygon(pts, col)
		_wheel.draw_polyline(pts + PackedVector2Array([c]), Color(0.22, 0.3, 0.42), 3.0, true)
		var mid := a0 + PI * 0.25
		var font := ThemeDB.fallback_font
		var label: String = Rules.GROUP_NAMES[k]
		var fs := 30
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at := c + Vector2(cos(mid), sin(mid)) * r * 0.66 - Vector2(w * 0.5, -10)
		_wheel.draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.ACCENT if k == group else Color.WHITE)
	_wheel.draw_circle(c, r * 0.3, Color(0.05, 0.08, 0.14))
	_wheel.draw_arc(c, r * 0.3, 0, TAU, 48, Color(0.22, 0.3, 0.42), 3.0, true)
	if game != null and index >= 0:
		var font := ThemeDB.fallback_font
		var cname: String = game.countries[index].name
		var fs := 26 if cname.length() < 12 else 20
		var w := font.get_string_size(cname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_wheel.draw_string(font, c + Vector2(-w * 0.5, 9), cname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
