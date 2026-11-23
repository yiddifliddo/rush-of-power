extends "res://scripts/ui/overlay.gd"
## Rush of Power v0.3.0 - diplomacy: you against each rival power (LB/RB).

signal goto_country(index: int)

const Standoff = preload("res://scripts/ui/standoff.gd")

var rival_slot := 0
var _title: Label
var _tabs: HBoxContainer
var _cols: HBoxContainer
var _first: Control


func setup(ui_theme: Theme) -> void:
	init_overlay(ui_theme, 0.8)
	var panel := make_panel(60, 60, 60, 60)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	v.add_child(head)
	_title = UiTheme.label("", 44, Color.WHITE)
	_title.add_theme_font_override("font", UiTheme.heavy_font(0.8))
	head.add_child(_title)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	_tabs = HBoxContainer.new()
	head.add_child(_tabs)
	_cols = HBoxContainer.new()
	_cols.add_theme_constant_override("separation", 40)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_cols)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 26)
	foot.add_child(UiTheme.hint("LB RB", "Other rival"))
	foot.add_child(UiTheme.hint("A", "Open country"))
	foot.add_child(UiTheme.hint("B", "Back"))
	foot.add_child(UiTheme.label("     Credibility: how far rivals believe a power's threats in a standoff.", 20, UiTheme.DIM))
	v.add_child(foot)


func rivals() -> Array:
	return range(3).filter(func(q): return q != game.player)


func refresh() -> void:
	var p: int = game.player
	var q: int = rivals()[rival_slot]
	_title.text = "%s  vs  %s" % [Rules.POWER_NAMES[p], Rules.POWER_NAMES[q]]
	clear(_tabs)
	_tabs.add_child(tabs_row(rivals().map(func(x): return Rules.POWER_SHORT[x]), rival_slot))
	clear(_cols)
	_first = null

	var a := _column(0.9)
	a.add_child(UiTheme.label("Standing", 26, UiTheme.ACCENT))
	for k in 3:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var n := UiTheme.label(Rules.POWER_SHORT[k] + (" (you)" if k == p else ""), 26, Rules.POWER_COLORS[k].lightened(0.3))
		n.custom_minimum_size = Vector2(170, 0)
		row.add_child(n)
		var s := UiTheme.label("%+.0f" % game.standing[k], 40, Color.WHITE)
		s.add_theme_font_override("font", UiTheme.heavy_font(0.8))
		s.custom_minimum_size = Vector2(150, 0)
		row.add_child(s)
		var gain: float = game.standing[k] - game.start_standing[k]
		row.add_child(UiTheme.label("%+.1f since 2026" % gain, 22, Color("5fb27a") if gain >= 0.0 else Color("e06a5a")))
		a.add_child(row)
	a.add_child(HSeparator.new())
	a.add_child(UiTheme.label("Influence budgets", 24, UiTheme.MUTED))
	for k in 3:
		a.add_child(UiTheme.label("%s  %d IP  (%d committed)" % [Rules.POWER_SHORT[k], game.budget[k], game.committed(k)], 22, UiTheme.TEXT))
	a.add_child(UiTheme.label("Assertiveness (out of 100)", 24, UiTheme.MUTED))
	a.add_child(UiTheme.label("   ·   ".join(PackedStringArray(range(3).map(func(k): return "%s %d" % [Rules.POWER_SHORT[k], int(game.assertive[k])]))), 22, UiTheme.TEXT))
	a.add_child(UiTheme.label("The more assertive a power looks, the more its neighbours fear it.", 18, UiTheme.DIM))
	# v0.3.0: standoffs
	a.add_child(UiTheme.label("Credibility (out of 100)   ·   World Tension %d (%s)" % [int(game.world_tension), Standoff.tension_band(game.world_tension)], 24, UiTheme.MUTED))
	a.add_child(UiTheme.label("   ·   ".join(PackedStringArray(range(3).map(func(k): return "%s %d" % [Rules.POWER_SHORT[k], int(game.credibility[k])]))), 22, UiTheme.TEXT))
	var last := []
	for e in game.standoff_results:
		if e.has("i"):
			last.append(e)
	for e in last.slice(maxi(0, last.size() - 2)):
		var how: String = "war" if e.step >= 6 else ("settled by mediation" if e.winner < 0 else "%s backed down" % Rules.POWER_SHORT[e.loser])
		a.add_child(UiTheme.label("%s, %s: %s (%s)" % [game.date_text(e.turn), game.countries[e.i].name, how, Rules.STEP_NAMES[mini(e.step, 6)].to_lower()], 18, UiTheme.DIM))
	a.add_child(HSeparator.new())
	a.add_child(UiTheme.label("Trade war with %s" % Rules.POWER_SHORT[q], 24, UiTheme.MUTED))
	a.add_child(UiTheme.label("Your tariffs: level %d   ·   theirs on you: level %d" % [game.level_of(p, game.power_country[q], "tariffs"), game.level_of(q, game.power_country[p], "tariffs")], 22, UiTheme.TEXT))
	a.add_child(UiTheme.label("Your covert fund: %d (+%d a quarter, %d committed)" % [game.funds[p], Rules.FUND_INCOME[p], game.committed_funds(p)], 22, UiTheme.TEXT))
	var prof := UiTheme.label("%s is strong at: %s.  Weak at: %s." % [Rules.POWER_SHORT[q], ", ".join(PackedStringArray(Rules.PROFILE_TEXT[q])).to_lower(), Rules.WEAKNESS_TEXT[q].to_lower()], 18, UiTheme.DIM)
	prof.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	a.add_child(prof)

	var b := _column(1.1)
	b.add_child(UiTheme.label("Where you compete with " + Rules.POWER_SHORT[q], 26, UiTheme.ACCENT))
	var contested := []
	for i in game.scored:
		var c: Dictionary = game.countries[i]
		var both_active: bool = game.actions[p].has(i) and game.actions[q].has(i)
		if (c.align[p] >= 10.0 and c.align[q] >= 10.0) or both_active or (c.align[q] > c.align[p] and c.align[p] >= 0.0 and c.weight >= 5.0):
			contested.append(i)
	contested.sort_custom(func(x, y): return game.countries[x].weight > game.countries[y].weight)
	for k in mini(9, contested.size()):
		var c: Dictionary = game.countries[contested[k]]
		_entry(b, "%s   you %+d  ·  %s %+d   (weight %.1f)" % [c.name, int(c.align[p]), Rules.POWER_SHORT[q], int(c.align[q]), c.weight], contested[k])
	if contested.is_empty():
		b.add_child(UiTheme.label("Nowhere right now.", 22, UiTheme.MUTED))

	var d := _column(1.0)
	d.add_child(UiTheme.label(Rules.POWER_NAMES[q] + "'s moves", 26, UiTheme.ACCENT))
	var moves := []
	for i in game.actions[q]:
		for aid in game.actions[q][i]:
			if Rules.ACTIONS[aid].group == "shadow" and not game.knows(p, q, i, aid):
				continue
			moves.append([game.countries[i].weight, i, aid, game.actions[q][i][aid].level])
	moves.sort_custom(func(x, y): return x[0] > y[0])
	for k in mini(8, moves.size()):
		var m = moves[k]
		_entry(d, "%s: %s%s" % [game.countries[m[1]].name, Rules.ACTIONS[m[2]].name, "" if Rules.levels(m[2]) == 1 else " (%d)" % m[3]], m[1])
	if moves.size() > 8:
		d.add_child(UiTheme.label("... and %d more" % (moves.size() - 8), 20, UiTheme.MUTED))
	d.add_child(HSeparator.new())
	var mine := 0
	for i in game.actions[p]:
		mine += game.actions[p][i].size()
	d.add_child(UiTheme.label("Your commitments: %d actions, %d IP a quarter" % [mine, game.committed(p)], 22, UiTheme.TEXT))
	var sig := []
	for st in game.signature_status(q):
		sig.append("%s %s" % [Rules.ACTIONS[st[0]].name, "READY" if st[1] == 0 else "in %d" % st[1]])
	var sl := UiTheme.label(("%s's signature moves: %s" % [Rules.POWER_SHORT[q], ", ".join(PackedStringArray(sig))]) if not sig.is_empty()
		else "%s has no signature moves researched yet." % Rules.POWER_SHORT[q], 20, UiTheme.TEXT)
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_child(sl)
	var watched := 0
	for i in game.actions[p]:
		if game.spied(p, i):
			watched += 1
	var spy_note := UiTheme.label(("Espionage running in %d countr%s: rival covert moves there are shown." % [watched, "y" if watched == 1 else "ies"]) if watched > 0
		else "Rival covert moves are hidden unless exposed or seen by your espionage.", 18, UiTheme.DIM)
	spy_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_child(spy_note)


func _column(ratio: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = ratio
	v.add_theme_constant_override("separation", 8)
	_cols.add_child(v)
	return v


func _entry(parent: Control, text: String, i: int) -> void:
	var btn := Button.new()
	btn.text = text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_size_override("font_size", 22)
	btn.custom_minimum_size = Vector2(0, 50)
	btn.clip_text = true
	btn.pressed.connect(func(): goto_country.emit(i))
	parent.add_child(btn)
	if _first == null:
		_first = btn


func open() -> void:
	refresh()
	visible = true
	focus_default()


func focus_default() -> void:
	if _first != null:
		_first.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("tab_next") or event.is_action_pressed("tab_prev"):
		rival_slot = 1 - rival_slot
		refresh()
		focus_default()
		get_viewport().set_input_as_handled()
