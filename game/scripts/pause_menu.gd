extends Control
## Rush of Power v0.2.8 - the Start menu: end the quarter, diplomacy, briefing,
## or leave. In the map preview it is a plain pause menu.

signal resume_requested
signal end_turn_requested
signal diplomacy_requested
signal briefing_requested
signal advisors_requested
signal research_requested
signal title_requested
signal quit_requested
signal howto_requested

const UiTheme = preload("res://scripts/ui_theme.gd")

var _title: Label
var _resume: Button
var _end: Button
var _game_buttons: Array = []


func setup(ui_theme: Theme, on_batocera: bool) -> void:
	theme = ui_theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.04, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size = Vector2(600, 0)
	panel.add_child(v)
	_title = UiTheme.label("Paused", 44, Color.WHITE)
	_title.add_theme_font_override("font", UiTheme.heavy_font(0.8, 2))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)
	v.add_child(HSeparator.new())
	_end = _button(v, "End quarter", func(): end_turn_requested.emit())
	_game_buttons.append(_end)
	_resume = _button(v, "Resume", func(): resume_requested.emit())
	_game_buttons.append(_button(v, "Diplomacy", func(): diplomacy_requested.emit()))
	_game_buttons.append(_button(v, "Advisory board", func(): advisors_requested.emit()))
	_game_buttons.append(_button(v, "Research", func(): research_requested.emit()))
	_game_buttons.append(_button(v, "Last briefing", func(): briefing_requested.emit()))
	_button(v, "How to play", func(): howto_requested.emit())
	_button(v, "Return to Title", func(): title_requested.emit())
	_button(v, "Quit to Batocera" if on_batocera else "Quit Game", func(): quit_requested.emit())


func configure(game) -> void:
	for b in _game_buttons:
		b.visible = game != null
	_title.text = "Paused" if game == null else "%s  ·  Menu" % game.date_text()


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 60)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func focus_default() -> void:
	(_end if _end.visible else _resume).grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("back") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		resume_requested.emit()
