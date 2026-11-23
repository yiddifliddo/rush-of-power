extends Control
## Rush of Power v0.2.0 - a horizontal bar from -100 to +100 with a centre line.

var value := 0.0
var color := Color.WHITE


func _init() -> void:
	custom_minimum_size = Vector2(260, 22)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_value(v: float, c: Color) -> void:
	value = clampf(v, -100.0, 100.0)
	color = c
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.1, 0.14, 0.2), true)
	var mid := size.x * 0.5
	var w := size.x * 0.5 * absf(value) / 100.0
	var x := mid if value >= 0.0 else mid - w
	draw_rect(Rect2(x, 3, w, size.y - 6), color, true)
	draw_line(Vector2(mid, 0), Vector2(mid, size.y), Color(0.45, 0.52, 0.62), 2.0)
