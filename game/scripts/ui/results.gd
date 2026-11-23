extends "res://scripts/ui/overlay.gd"
## Rush of Power v0.3.1 - end of the game (after 2035 Q4). A nuclear war has its
## own ending (war_ending.gd).

var _box: VBoxContainer
var _button: Button


func setup(ui_theme: Theme) -> void:
	init_overlay(ui_theme, 0.85)
	var panel := make_panel(460, 150, 460, 150)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 16)
	panel.add_child(_box)


func show_results() -> void:
	clear(_box)
	var r: Array = game.ranking()
	var won: bool = r[0].power == game.player
	var t := UiTheme.label("You win the decade" if won else "%s wins the decade" % Rules.POWER_NAMES[r[0].power], 52, UiTheme.ACCENT if won else Color.WHITE)
	t.add_theme_font_override("font", UiTheme.heavy_font(0.9))
	_box.add_child(t)
	_box.add_child(UiTheme.label("2026 - 2035  ·  ranked by Standing gained, measured against each power's par", 24, UiTheme.MUTED))
	_box.add_child(HSeparator.new())
	for k in r.size():
		var e: Dictionary = r[k]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 24)
		row.add_child(UiTheme.label("%d." % (k + 1), 34, UiTheme.MUTED))
		var n := UiTheme.label(Rules.POWER_NAMES[e.power] + (" (you)" if e.power == game.player else ""), 34, Rules.POWER_COLORS[e.power].lightened(0.3))
		n.custom_minimum_size = Vector2(440, 0)
		row.add_child(n)
		row.add_child(UiTheme.label("%+.1f" % e.score, 34, Color.WHITE))
		row.add_child(UiTheme.label("gained %+.1f vs par %+.0f  (Standing %.0f)" % [e.gain, e.par, e.standing], 22, UiTheme.MUTED))
		_box.add_child(row)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(spacer)
	_button = Button.new()
	_button.text = "Return to title"
	_button.custom_minimum_size = Vector2(0, 70)
	_button.pressed.connect(on_back)
	_box.add_child(_button)
	open()


func focus_default() -> void:
	if _button:
		_button.grab_focus.call_deferred()
