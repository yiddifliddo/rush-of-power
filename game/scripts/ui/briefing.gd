extends "res://scripts/ui/overlay.gd"
## Rush of Power v0.2.0 - quarterly briefing: the news with a "why" for each
## item, and where your Standing came from. A on a story jumps to the country.

signal goto_country(index: int)

const TONE := {"good": Color("5fb27a"), "bad": Color("e06a5a"), "rival": Color("d9a04a"), "neutral": Color("6f86a6"), "info": Color("4fd1c5")}

var _title: Label
var _list: VBoxContainer
var _side: VBoxContainer
var _continue: Button
var _first: Control


func setup(ui_theme: Theme) -> void:
	init_overlay(ui_theme, 0.8)
	var left := make_panel(60, 70, 720, 70)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	left.add_child(lv)
	_title = UiTheme.label("", 40, Color.WHITE)
	_title.add_theme_font_override("font", UiTheme.heavy_font(0.8))
	lv.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	lv.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	var hints := HBoxContainer.new()
	hints.add_theme_constant_override("separation", 26)
	hints.add_child(UiTheme.hint("D-pad", "Read"))
	hints.add_child(UiTheme.hint("A", "Go to country"))
	hints.add_child(UiTheme.hint("B / Start", "Continue"))
	lv.add_child(hints)
	var right := make_panel(1240, 70, 60, 70)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 10)
	right.add_child(_side)


func show_briefing() -> void:
	refresh()
	open()


func refresh() -> void:
	var p: int = game.player
	_title.text = "Briefing  ·  %s" % game.date_text()
	clear(_list)
	_first = null
	for item in game.news:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 92)
		b.add_theme_stylebox_override("normal", UiTheme.box(Color(0.07, 0.1, 0.16, 0.9), Color(0.07, 0.1, 0.16, 0.9), 0, 10, 12))
		var hb := HBoxContainer.new()
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 14
		hb.offset_right = -14
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 16)
		var bar := ColorRect.new()
		bar.color = TONE.get(item.tone, TONE.neutral)
		bar.custom_minimum_size = Vector2(10, 0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(bar)
		var tv := VBoxContainer.new()
		tv.add_theme_constant_override("separation", 2)
		tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var head := UiTheme.label(item.text, 25, Color.WHITE)
		head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		head.clip_text = true
		head.custom_minimum_size = Vector2(1000, 0)
		head.add_theme_font_override("font", UiTheme.heavy_font(0.5))
		tv.add_child(head)
		var why := UiTheme.label(item.why, 20, UiTheme.MUTED)
		tv.add_child(why)
		hb.add_child(tv)
		b.add_child(hb)
		var ci: int = item.country
		b.pressed.connect(func(): if ci >= 0: goto_country.emit(ci))
		_list.add_child(b)
		if _first == null:
			_first = b
	if game.news.is_empty():
		_list.add_child(UiTheme.label("A quiet quarter.", 26, UiTheme.MUTED))
	clear(_side)
	var h := UiTheme.label("Your quarter", 30, UiTheme.ACCENT)
	_side.add_child(h)
	var prev: float = game.history[-2][p] if game.history.size() >= 2 else game.standing[p]
	var delta: float = game.standing[p] - prev
	var big := UiTheme.label("%+.1f" % delta, 64, Color("5fb27a") if delta >= 0.0 else Color("e06a5a"))
	big.add_theme_font_override("font", UiTheme.heavy_font(0.9))
	_side.add_child(big)
	_side.add_child(UiTheme.label("Standing now %.1f  (%+.1f since 2026)" % [game.standing[p], game.standing[p] - game.start_standing[p]], 22, UiTheme.TEXT))
	if not game.breakdown.is_empty():
		_side.add_child(UiTheme.label("Biggest changes", 24, UiTheme.MUTED))
		for k in mini(7, game.breakdown.size()):
			var e = game.breakdown[k]
			var row := HBoxContainer.new()
			var n := UiTheme.label(game.countries[e[0]].name, 22, UiTheme.TEXT)
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(n)
			row.add_child(UiTheme.label("%+.2f" % e[1], 22, Color("5fb27a") if e[1] >= 0.0 else Color("e06a5a")))
			_side.add_child(row)
	_side.add_child(HSeparator.new())
	_side.add_child(UiTheme.label("Influence: %d of %d IP committed" % [game.committed(p), game.budget[p]], 22, UiTheme.TEXT))
	_side.add_child(UiTheme.label("Rivals:  " + "   ".join(PackedStringArray(range(3).filter(func(q): return q != p).map(func(q): return "%s %.0f" % [Rules.POWER_SHORT[q], game.standing[q]]))), 22, UiTheme.MUTED))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(spacer)
	_continue = Button.new()
	_continue.text = "Continue to your moves"
	_continue.custom_minimum_size = Vector2(0, 70)
	_continue.pressed.connect(on_back)
	_side.add_child(_continue)


func focus_default() -> void:
	(_first if _first != null else _continue).grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("back") or event.is_action_pressed("menu")):
		get_viewport().set_input_as_handled()
		on_back()
