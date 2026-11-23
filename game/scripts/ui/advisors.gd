extends "res://scripts/ui/overlay.gd"
## Rush of Power v0.2.8 - the advisory board. Three advisors (Diplomacy, Defence &
## intelligence, Economy) each recommend up to two moves with reasons, using the
## same evaluation as the rival AI. A on a recommendation carries it out.

signal changed

const Ai = preload("res://scripts/sim/ai.gd")

var country := -1
var _title: Label
var _cols: HBoxContainer
var _status: Label
var _first: Control


func setup(ui_theme: Theme) -> void:
	init_overlay(ui_theme, 0.82)
	var panel := make_panel(70, 70, 70, 70)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	_title = UiTheme.label("", 42, Color.WHITE)
	_title.add_theme_font_override("font", UiTheme.heavy_font(0.8))
	v.add_child(_title)
	_status = UiTheme.label("", 22, UiTheme.MUTED)
	v.add_child(_status)
	_cols = HBoxContainer.new()
	_cols.add_theme_constant_override("separation", 30)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_cols)
	var hints := HBoxContainer.new()
	hints.add_theme_constant_override("separation", 26)
	hints.add_child(UiTheme.hint("D-pad", "Choose"))
	hints.add_child(UiTheme.hint("A", "Do it"))
	hints.add_child(UiTheme.hint("B", "Back"))
	hints.add_child(UiTheme.label("     Advisors only know what your intelligence knows: run espionage to show them rivals' covert moves and plans.", 20, UiTheme.DIM))
	v.add_child(hints)


func show_for(i: int = -1) -> void:
	country = i
	_status.text = ""
	refresh()
	open()


func refresh() -> void:
	var p: int = game.player
	_title.text = "Advisory board  ·  " + (game.countries[country].name if country >= 0 else game.date_text())
	clear(_cols)
	_first = null
	for entry in Ai.advise(game, p, country):
		var a: Dictionary = entry.advisor
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_cols.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 12)
		card.add_child(cv)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 16)
		var face := PanelContainer.new()
		var sb := UiTheme.box(Color(a.color, 0.18), a.color, 3, 36, 0)
		face.add_theme_stylebox_override("panel", sb)
		face.custom_minimum_size = Vector2(72, 72)
		var ini := UiTheme.label(a.initials, 28, a.color)
		ini.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ini.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		face.add_child(ini)
		head.add_child(face)
		var nv := VBoxContainer.new()
		nv.add_child(UiTheme.label(a.name, 28, Color.WHITE))
		nv.add_child(UiTheme.label(a.role, 22, a.color))
		head.add_child(nv)
		cv.add_child(head)
		var note := UiTheme.label(entry.note, 20, UiTheme.MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(note)
		cv.add_child(HSeparator.new())
		if (entry.picks as Array).is_empty():
			var none := UiTheme.label("Nothing worth doing in my area right now.", 22, UiTheme.MUTED)
			none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.add_child(none)
		for pick in entry.picks:
			var spec: Dictionary = Rules.ACTIONS[pick.aid]
			var names: Array = game.level_names(p, pick.i, pick.aid)
			var lvl_text: String = names[pick.level - 1] if not names.is_empty() else (("level %d" % pick.level) if Rules.levels(pick.aid) > 1 else "")
			var b := Button.new()
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_font_size_override("font_size", 23)
			b.custom_minimum_size = Vector2(0, 62)
			b.clip_text = true
			b.text = "%s%s - %s" % [spec.name, (" (" + lvl_text + ")") if lvl_text != "" else "", game.countries[pick.i].name]
			b.pressed.connect(_do.bind(pick))
			cv.add_child(b)
			var why := UiTheme.label("%s  Cost: %d %s." % [pick.reason, pick.cost, "from the covert fund" if pick.currency == "funds" else "IP"], 20, UiTheme.TEXT)
			why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.add_child(why)
			if _first == null:
				_first = b


func _do(pick: Dictionary) -> void:
	var why: String = game.set_action(game.player, pick.i, pick.aid, pick.level)
	if why == "":
		_status.text = "Done: %s in %s." % [Rules.ACTIONS[pick.aid].name, game.countries[pick.i].name]
		_status.add_theme_color_override("font_color", Color("5fb27a"))
		changed.emit()
	else:
		_status.text = why
		_status.add_theme_color_override("font_color", Color("e06a5a"))
	refresh()
	focus_default()


func focus_default() -> void:
	if _first != null:
		_first.grab_focus.call_deferred()
