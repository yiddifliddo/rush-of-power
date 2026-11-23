extends Control
## Rush of Power v0.2.0 - base for full-screen overlays (dossier, actions,
## briefing, diplomacy, power select, results). Dims the map, offers panel and
## tab helpers, and closes on B / Esc.

signal closed

const UiTheme = preload("res://scripts/ui_theme.gd")
const Rules = preload("res://scripts/sim/rules.gd")

var game = null


func init_overlay(ui_theme: Theme, dim: float = 0.74) -> void:
	theme = ui_theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.02, 0.04, dim)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	visible = false


## A panel anchored to the screen edges with the given margins (in 1080p pixels).
func make_panel(left: float, top: float, right: float, bottom: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.offset_left = left
	p.offset_top = top
	p.offset_right = -right
	p.offset_bottom = -bottom
	add_child(p)
	return p


func tabs_row(names: Array, current: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UiTheme.hint("LB", ""))
	for k in names.size():
		var l := UiTheme.label(names[k], 24, Color.WHITE if k == current else UiTheme.MUTED)
		if k == current:
			var pc := PanelContainer.new()
			var sb := UiTheme.box(Color(1, 0.78, 0.34, 0.12), UiTheme.ACCENT, 2, 10, 6)
			sb.content_margin_left = 16
			sb.content_margin_right = 16
			pc.add_theme_stylebox_override("panel", sb)
			pc.add_child(l)
			row.add_child(pc)
		else:
			var m := MarginContainer.new()
			m.add_theme_constant_override("margin_left", 16)
			m.add_theme_constant_override("margin_right", 16)
			m.add_child(l)
			row.add_child(m)
	row.add_child(UiTheme.hint("RB", ""))
	return row


static func clear(node: Node) -> void:
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()


func open() -> void:
	visible = true
	focus_default()


func focus_default() -> void:
	pass


func on_back() -> void:
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("back"):
		get_viewport().set_input_as_handled()
		on_back()
