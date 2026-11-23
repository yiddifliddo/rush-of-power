extends Control
## Rush of Power v0.3.2 - title screen, shown over the slowly drifting world map.

signal start_requested
signal new_game_requested
signal quit_requested
signal howto_requested

const UiTheme = preload("res://scripts/ui_theme.gd")
const LOGO := preload("res://assets/logo/logo_dark.png")   ## v0.3.2: the Escalation ladder logo

var _first_button: Button


func setup(ui_theme: Theme, game_version: String, on_batocera: bool) -> void:
	theme = ui_theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.035, 0.07, 0.96))
	grad.set_color(1, Color(0.02, 0.035, 0.07, 0.18))
	grad.add_point(0.55, Color(0.02, 0.035, 0.07, 0.78))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(1, 0)
	tex.width = 256
	tex.height = 4
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var col := VBoxContainer.new()
	col.anchor_top = 0.5
	col.anchor_bottom = 0.5
	col.offset_left = 150
	col.offset_right = 150
	col.offset_top = -475
	col.offset_bottom = 330
	col.add_theme_constant_override("separation", 10)
	add_child(col)

	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.custom_minimum_size = Vector2(760, 266)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(logo)
	col.add_child(UiTheme.label("A new cold war in a multipolar world  ·  2026", 32, UiTheme.MUTED))

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 36)
	col.add_child(gap)

	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	buttons.custom_minimum_size = Vector2(600, 0)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(buttons)

	_first_button = _button(buttons, "New Game", func(): new_game_requested.emit())
	_button(buttons, "Explore the World Map", func(): start_requested.emit())
	_button(buttons, "How to Play", func(): howto_requested.emit())
	var cont := _button(buttons, "Continue  ·  saves arrive in v0.4.0", func(): pass)
	cont.disabled = true
	cont.focus_mode = Control.FOCUS_NONE
	_button(buttons, "Quit to Batocera" if on_batocera else "Quit", func(): quit_requested.emit())

	col.add_child(UiTheme.label("Version %s  -  saves, sound and the map spin arrive in v0.4.0." % game_version, 22, UiTheme.DIM))

	var hints := HBoxContainer.new()
	hints.add_theme_constant_override("separation", 28)
	hints.anchor_top = 1.0
	hints.anchor_bottom = 1.0
	hints.offset_left = 150
	hints.offset_right = 150
	hints.offset_top = -78
	hints.offset_bottom = -36
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hints.add_child(UiTheme.hint("D-pad", "Choose"))
	hints.add_child(UiTheme.hint("A", "Confirm"))
	hints.add_child(UiTheme.hint("Select + Start", "Quit"))
	add_child(hints)

	var credit := UiTheme.label("Map: Natural Earth (public domain)  ·  Economic data: World Bank (CC BY 4.0)  ·  Made with Godot Engine", 18, UiTheme.DIM)
	credit.anchor_left = 1.0
	credit.anchor_right = 1.0
	credit.anchor_top = 1.0
	credit.anchor_bottom = 1.0
	credit.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	credit.offset_right = -40
	credit.offset_left = -40
	credit.offset_top = -64
	credit.offset_bottom = -36
	add_child(credit)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(600, 74)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func focus_default() -> void:
	_first_button.grab_focus.call_deferred()
