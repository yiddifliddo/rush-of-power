extends Node2D
## Rush of Power v0.1.0 - the interactive world map.
##
## Draws the Equal Earth world map and lets the player move around it with a
## controller (D-pad hops between countries, left stick drives a free cursor,
## right stick pans, triggers zoom, bumpers jump between regions), with a
## mouse, or with a keyboard.

signal selection_changed(index: int)
signal hover_changed(index: int)
signal view_changed(mode: int)
signal region_changed(region_name: String)
signal menu_requested
signal country_activated(index: int)
signal diplomacy_requested

const MapData = preload("res://scripts/map_data.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")
const Rules = preload("res://scripts/sim/rules.gd")

enum Cursor { NONE, STICK, MOUSE }

const OCEAN := Color("0b1a2e")
const OCEAN_EDGE := Color("23476e")
const GRID := Color(0.42, 0.62, 0.86, 0.10)
const BORDER := Color(0.03, 0.05, 0.09, 0.95)
const DECORATION := Color("4a5263")
const NO_DATA := Color("3b4454")
const SELECT := UiTheme.ACCENT

const BASE_VIEWS := ["Regions", "Population", "Economy (GDP)", "Wealth per person"]
const GAME_VIEWS := ["Your alignment", "Spheres of influence", "Stability", "Conflict"]
const STABILITY_COLORS := [Color("c0392b"), Color("e07a3a"), Color("d9c04a"), Color("8fc76a"), Color("3fa36b")]
const CONFLICT_COLORS := [Color("2a3b52"), Color("d9c04a"), Color("e8913a"), Color("d9573a"), Color("9e1f1f")]
const RAMP := [Color("173a5e"), Color("1f6d8c"), Color("2f9e88"), Color("97c65a"), Color("f2d24b")]
const REGION_COLORS := {
	"north_america": Color("4f86c6"),
	"latin_america": Color("d98c3f"),
	"europe": Color("8a7bd1"),
	"eurasia": Color("c85d6a"),
	"mena": Color("cfae4a"),
	"subsaharan": Color("5fb27a"),
	"south_asia": Color("c46fb0"),
	"east_asia": Color("4fb6c2"),
	"oceania": Color("9cbf5a"),
}

const CURSOR_SPEED := 950.0      ## screen px per second at full stick
const PAN_SPEED := 1200.0        ## screen px per second at full stick
const ZOOM_SPEED := 1.9          ## zoom doublings-ish per second at full trigger
const MAX_ZOOM_FACTOR := 16.0
const REPEAT_DELAY := 0.38
const REPEAT_RATE := 0.15
const LABEL_SIZE := 18

var data: MapData
var game = null                  ## GameState once a game is running
var interactive := false
var attract := false
var view_mode := 0
var selected := -1
var hovered := -1
var region_index := -1
var cursor_mode := Cursor.NONE
var cursor_screen := Vector2.ZERO
var reserved := Rect2()          ## screen area free of HUD panels (set by the HUD)

var camera: Camera2D
var target_pos := Vector2.ZERO
var target_zoom := 1.0
var min_zoom := 1.0
var max_zoom := 16.0

var _colors := PackedColorArray()
var _country_nodes: Array = []
var _grid: Node2D
var _borders: Node2D
var _markers: Node2D
var _highlight: Node2D
var _labels: Node2D
var _cursor_layer: CanvasLayer
var _cursor_node: Node2D
var _drawn_zoom := -1.0
var _held_dir := Vector2.ZERO
var _repeat_t := 0.0
var _dragging := false
var _time := 0.0


func _ready() -> void:
	data = MapData.new()
	if not data.load_file():
		push_error(data.error)
		return
	_build_scene()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()
	set_view_mode(0)
	camera.position = target_pos
	camera.zoom = Vector2.ONE * target_zoom


# --- scene construction --------------------------------------------------------
func _build_scene() -> void:
	var ocean := Polygon2D.new()
	ocean.polygon = data.outline
	ocean.color = OCEAN
	add_child(ocean)

	_grid = Node2D.new()
	_grid.draw.connect(_draw_grid)
	add_child(_grid)

	var fills := Node2D.new()
	add_child(fills)
	_country_nodes.resize(data.countries.size())
	for i in data.draw_order:
		var holder := Node2D.new()
		for poly in data.countries[i]["polys"]:
			var p := Polygon2D.new()
			p.polygon = poly
			holder.add_child(p)
		fills.add_child(holder)
		_country_nodes[i] = holder

	for deco in data.decorations:
		for poly in deco["polys"]:
			var p := Polygon2D.new()
			p.polygon = poly
			p.color = DECORATION
			fills.add_child(p)

	_borders = Node2D.new()
	_borders.draw.connect(_draw_borders)
	add_child(_borders)
	_markers = Node2D.new()
	_markers.draw.connect(_draw_markers)
	add_child(_markers)
	_highlight = Node2D.new()
	_highlight.draw.connect(_draw_highlight)
	add_child(_highlight)
	_labels = Node2D.new()
	_labels.draw.connect(_draw_labels)
	add_child(_labels)

	camera = Camera2D.new()
	add_child(camera)
	camera.make_current()

	_cursor_layer = CanvasLayer.new()
	_cursor_layer.layer = 20
	add_child(_cursor_layer)
	_cursor_node = Node2D.new()
	_cursor_node.draw.connect(_draw_cursor)
	_cursor_layer.add_child(_cursor_node)


func _on_viewport_resized() -> void:
	var vp := get_viewport().get_visible_rect().size
	min_zoom = minf(vp.x / data.size.x, vp.y / data.size.y) * 0.97
	max_zoom = min_zoom * MAX_ZOOM_FACTOR
	if reserved.size == Vector2.ZERO:
		reserved = Rect2(Vector2.ZERO, vp)
	if not interactive and not attract:
		show_world(true)
	target_zoom = clampf(target_zoom, min_zoom, max_zoom)


# --- public API used by the HUD and main -------------------------------------
func set_interactive(on: bool) -> void:
	interactive = on
	if on:
		attract = false
	_held_dir = Vector2.ZERO
	_dragging = false
	if not on:
		_set_cursor(Cursor.NONE)


func set_attract(on: bool) -> void:
	attract = on
	if on:
		interactive = false
		clear_selection()
		target_zoom = min_zoom * 1.45
		target_pos = Vector2(data.size.x * 0.3, data.size.y * 0.42)


func set_reserved(rect: Rect2) -> void:
	reserved = rect


func set_view_mode(mode: int) -> void:
	view_mode = posmod(mode, view_names().size())
	_colors.resize(data.countries.size())
	for i in data.countries.size():
		_colors[i] = _color_for(data.countries[i], i)
	for i in data.countries.size():
		_apply_fill(i)
	_markers.queue_redraw()
	view_changed.emit(view_mode)


func view_names() -> Array:
	return GAME_VIEWS + BASE_VIEWS if game != null else BASE_VIEWS


func view_name() -> String:
	return view_names()[view_mode]


func refresh_colors() -> void:
	set_view_mode(view_mode)
	_highlight.queue_redraw()


func legend() -> Array:
	match view_name():
		"Your alignment":
			var out: Array = []
			for k in range(Rules.BANDS.size() - 1, -1, -1):
				out.append([Rules.BAND_COLORS[k], Rules.BANDS[k][1]])
			return out
		"Spheres of influence":
			var out: Array = []
			for p in 3:
				out.append([Rules.POWER_COLORS[p], "Leans to " + Rules.POWER_SHORT[p] + " (darker = weaker)"])
			out.append([Color("3b4454"), "No great-power leaning"])
			return out
		"Stability":
			return [[STABILITY_COLORS[4], "Stable (70+)"], [STABILITY_COLORS[3], "Steady (55-69)"], [STABILITY_COLORS[2], "Shaky (40-54)"],
				[STABILITY_COLORS[1], "Fragile (25-39)"], [STABILITY_COLORS[0], "Collapsing (under 25)"]]
		"Conflict":
			var out: Array = []
			for k in range(4, -1, -1):
				out.append([CONFLICT_COLORS[k], Rules.CONFLICT_NAMES[k]])
			return out
		"Regions":
			var out: Array = []
			for r in data.regions:
				out.append([REGION_COLORS.get(r["id"], NO_DATA), r["name"]])
			return out
		"Population":
			return _ramp_legend(["Under 2 million", "2 - 10 million", "10 - 50 million", "50 - 150 million", "Over 150 million"])
		"Economy (GDP)":
			return _ramp_legend(["Under $10 billion", "$10 - 100 billion", "$100 - 500 billion", "$500 bn - 2 trillion", "Over $2 trillion"])
		_:
			return _ramp_legend(["Under $1,500", "$1,500 - 5,000", "$5,000 - 15,000", "$15,000 - 40,000", "Over $40,000"])

func view_note() -> String:
	match view_name():
		"Regions", "Your alignment", "Spheres of influence", "Stability", "Conflict":
			return ""
	return "World Bank figures (GDP 2023, population 2025)" if game != null else "Natural Earth 2019 estimates"

func select(index: int, move_camera: bool = true) -> void:
	if index < 0 or index >= data.countries.size():
		clear_selection()
		return
	var old := selected
	selected = index
	if old >= 0:
		_apply_fill(old)
	_apply_fill(index)
	_highlight.queue_redraw()
	_labels.queue_redraw()
	if move_camera:
		_ensure_visible(index)
	selection_changed.emit(index)


func clear_selection() -> void:
	if selected == -1:
		return
	var old := selected
	selected = -1
	_apply_fill(old)
	_highlight.queue_redraw()
	_labels.queue_redraw()
	selection_changed.emit(-1)


func show_world(instant: bool = false) -> void:
	target_zoom = min_zoom
	target_pos = data.size * 0.5
	if instant and camera:
		camera.position = target_pos
		camera.zoom = Vector2.ONE * target_zoom


func focus_country(index: int) -> void:
	var box: Rect2 = data.countries[index]["home_bbox"]
	_fit(box.grow(maxf(box.size.x, box.size.y) * 0.25 + 30.0), 1.5)


func cycle_region(step: int) -> void:
	if region_index < 0:
		region_index = 0 if step > 0 else data.regions.size() - 1
	else:
		region_index = posmod(region_index + step, data.regions.size())
	var reg: Dictionary = data.regions[region_index]
	_fit(reg["frame"], 1.0)
	var lead := data.region_lead(region_index)
	if lead >= 0:
		select(lead, false)
	region_changed.emit(reg["name"])


# --- colours -------------------------------------------------------------------
func _ramp_legend(labels: Array) -> Array:
	var out: Array = []
	for i in labels.size():
		out.append([RAMP[i], labels[i]])
	out.append([NO_DATA, "No data"])
	return out


static func _bin(value: float, edges: Array) -> int:
	for i in edges.size():
		if value < edges[i]:
			return i
	return edges.size()


func _color_for(c: Dictionary, i: int) -> Color:
	var pop: float = c["pop"]
	var gdp: float = c["gdp_musd"]
	if game != null:
		var g: Dictionary = game.countries[i]
		pop = g.pop
		gdp = g.gdp / 1e6
		var pi: int = game.power_country.find(i)
		match view_name():
			"Your alignment":
				if pi >= 0:
					return UiTheme.ACCENT if pi == game.player else Rules.POWER_COLORS[pi]
				return Rules.BAND_COLORS[Rules.band_index(g.align[game.player])]
			"Spheres of influence":
				if pi >= 0:
					return Rules.POWER_COLORS[pi]
				var best := -1
				for p in 3:
					if g.align[p] >= 10.0 and (best < 0 or g.align[p] > g.align[best]):
						best = p
				if best < 0:
					return Color("3b4454")
				var k := 0.45 if g.align[best] < 30.0 else (0.72 if g.align[best] < 60.0 else 1.0)
				return Color("1c2636").lerp(Rules.POWER_COLORS[best], k)
			"Stability":
				var s: float = g.stability
				return STABILITY_COLORS[0 if s < 25.0 else (1 if s < 40.0 else (2 if s < 55.0 else (3 if s < 70.0 else 4)))]
			"Conflict":
				return CONFLICT_COLORS[g.conflict]
	match view_name():
		"Regions":
			var base: Color = REGION_COLORS.get(c["region"], NO_DATA)
			var shade := float((i * 7) % 5 - 2) * 0.055
			return base.lightened(shade) if shade > 0.0 else base.darkened(-shade)
		"Population":
			return NO_DATA if pop <= 0 else RAMP[_bin(pop, [2e6, 1e7, 5e7, 1.5e8])]
		"Economy (GDP)":
			return NO_DATA if gdp <= 0 else RAMP[_bin(gdp, [1e4, 1e5, 5e5, 2e6])]
		_:
			if pop <= 0 or gdp <= 0:
				return NO_DATA
			return RAMP[_bin(gdp * 1e6 / pop, [1500.0, 5000.0, 15000.0, 40000.0])]

func _apply_fill(i: int) -> void:
	var col := _colors[i]
	if i == hovered and i != selected:
		col = col.lightened(0.28)
	elif i == selected:
		col = col.lightened(0.18)
	(_country_nodes[i] as Node2D).modulate = col


# --- per-frame -------------------------------------------------------------------
func _process(delta: float) -> void:
	if data == null or camera == null:
		return
	_time += delta
	if attract:
		target_pos.x += 55.0 * delta
		if target_pos.x > data.size.x * 0.78:
			target_pos.x = data.size.x * 0.22
			camera.position.x = target_pos.x
	elif interactive:
		_process_controls(delta)

	var a := 1.0 - exp(-11.0 * delta)
	camera.position = camera.position.lerp(target_pos, a)
	var z := exp(lerpf(log(camera.zoom.x), log(target_zoom), a))
	camera.zoom = Vector2(z, z)
	if _drawn_zoom < 0.0 or absf(z / _drawn_zoom - 1.0) > 0.015:
		_drawn_zoom = z
		_borders.queue_redraw()
		_markers.queue_redraw()
		_highlight.queue_redraw()
		_labels.queue_redraw()
	_highlight.modulate.a = 0.78 + 0.22 * sin(_time * 4.0)
	if cursor_mode == Cursor.STICK:
		_cursor_node.queue_redraw()


func _process_controls(delta: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	var ui_scale := vp.y / 1080.0

	var ls: Vector2 = GameInput.stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	if ls != Vector2.ZERO:
		if cursor_mode != Cursor.STICK:
			if cursor_mode == Cursor.NONE:
				cursor_screen = _anchor_screen(selected) if selected >= 0 else reserved.get_center()
			_set_cursor(Cursor.STICK)
		cursor_screen += ls * CURSOR_SPEED * ui_scale * delta
		var edge := 60.0 * ui_scale
		var push := Vector2.ZERO
		if cursor_screen.x < edge and ls.x < 0.0: push.x = ls.x
		if cursor_screen.x > vp.x - edge and ls.x > 0.0: push.x = ls.x
		if cursor_screen.y < edge and ls.y < 0.0: push.y = ls.y
		if cursor_screen.y > vp.y - edge and ls.y > 0.0: push.y = ls.y
		target_pos += push * PAN_SPEED * ui_scale * delta / target_zoom
		cursor_screen = cursor_screen.clamp(Vector2(4, 4), vp - Vector2(4, 4))

	var rs: Vector2 = GameInput.stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if rs != Vector2.ZERO:
		target_pos += rs * PAN_SPEED * ui_scale * delta / target_zoom

	var zin := Input.get_action_strength("zoom_in") - Input.get_action_strength("zoom_out")
	if absf(zin) > 0.05:
		var pivot := cursor_screen if cursor_mode != Cursor.NONE else reserved.get_center()
		_zoom_about(pivot, exp(zin * ZOOM_SPEED * delta))

	if _held_dir != Vector2.ZERO:
		if _direction_held(_held_dir):
			_repeat_t -= delta
			if _repeat_t <= 0.0:
				_repeat_t = REPEAT_RATE
				_step(_held_dir)
		else:
			_held_dir = Vector2.ZERO

	_clamp_target()
	if cursor_mode != Cursor.NONE:
		_update_hover()


func _unhandled_input(event: InputEvent) -> void:
	if not interactive or data == null:
		return
	if event is InputEventMouseMotion:
		cursor_screen = event.position
		if _dragging:
			target_pos -= event.relative / target_zoom
			camera.position -= event.relative / camera.zoom.x
		if cursor_mode != Cursor.MOUSE:
			_set_cursor(Cursor.MOUSE)
		return
	if event is InputEventMouseButton:
		cursor_screen = event.position
		if cursor_mode != Cursor.MOUSE:
			_set_cursor(Cursor.MOUSE)
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed: _zoom_about(event.position, 1.18)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed: _zoom_about(event.position, 1.0 / 1.18)
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_update_hover()
					var again := hovered >= 0 and hovered == selected
					_pick_hovered()
					if again and game != null:
						country_activated.emit(hovered)
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				_dragging = event.pressed
		get_viewport().set_input_as_handled()
		return

	var dir := Vector2.ZERO
	if event.is_action_pressed("map_left"): dir = Vector2.LEFT
	elif event.is_action_pressed("map_right"): dir = Vector2.RIGHT
	elif event.is_action_pressed("map_up"): dir = Vector2.UP
	elif event.is_action_pressed("map_down"): dir = Vector2.DOWN
	if dir != Vector2.ZERO:
		_set_cursor(Cursor.NONE)
		_held_dir = dir
		_repeat_t = REPEAT_DELAY
		_step(dir)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("select"):
		if cursor_mode != Cursor.NONE:
			_update_hover()
			_pick_hovered()
			if game != null and hovered >= 0:
				country_activated.emit(hovered)
		elif selected >= 0:
			if game != null:
				country_activated.emit(selected)
			else:
				focus_country(selected)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("diplomacy") and game != null:
		diplomacy_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("back"):
		if selected >= 0:
			clear_selection()
		else:
			menu_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("menu"):
		menu_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map_view"):
		set_view_mode(view_mode + 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("recenter"):
		show_world()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("region_next"):
		cycle_region(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("region_prev"):
		cycle_region(-1)
		get_viewport().set_input_as_handled()


# --- navigation helpers ----------------------------------------------------------
func _direction_held(dir: Vector2) -> bool:
	if dir == Vector2.LEFT: return Input.is_action_pressed("map_left")
	if dir == Vector2.RIGHT: return Input.is_action_pressed("map_right")
	if dir == Vector2.UP: return Input.is_action_pressed("map_up")
	return Input.is_action_pressed("map_down")


func _step(dir: Vector2) -> void:
	if selected < 0:
		select(data.nearest(_screen_to_world_target(reserved.get_center())))
		return
	var next := data.neighbour(selected, dir)
	if next >= 0:
		select(next)


func _pick_hovered() -> void:
	if hovered >= 0:
		select(hovered, false)
	else:
		clear_selection()


func _update_hover() -> void:
	var world := _screen_to_world(cursor_screen)
	var idx := data.country_at(world, 14.0 / camera.zoom.x)
	if idx != hovered:
		var old := hovered
		hovered = idx
		if old >= 0:
			_apply_fill(old)
		if idx >= 0:
			_apply_fill(idx)
		_highlight.queue_redraw()
		hover_changed.emit(idx)


func _set_cursor(mode: int) -> void:
	cursor_mode = mode
	_cursor_node.visible = mode == Cursor.STICK
	_cursor_node.queue_redraw()
	if mode == Cursor.NONE and hovered >= 0:
		var old := hovered
		hovered = -1
		_apply_fill(old)
		_highlight.queue_redraw()
		hover_changed.emit(-1)


# --- camera helpers ----------------------------------------------------------------
func _screen_to_world(p: Vector2) -> Vector2:
	var vp := get_viewport().get_visible_rect().size
	return camera.position + (p - vp * 0.5) / camera.zoom.x


func _screen_to_world_target(p: Vector2) -> Vector2:
	var vp := get_viewport().get_visible_rect().size
	return target_pos + (p - vp * 0.5) / target_zoom


func _world_to_screen_target(w: Vector2) -> Vector2:
	var vp := get_viewport().get_visible_rect().size
	return (w - target_pos) * target_zoom + vp * 0.5


func _anchor_screen(index: int) -> Vector2:
	var vp := get_viewport().get_visible_rect().size
	return (data.countries[index]["anchor"] - camera.position) * camera.zoom.x + vp * 0.5


func _zoom_about(screen_point: Vector2, factor: float) -> void:
	var before := _screen_to_world_target(screen_point)
	target_zoom = clampf(target_zoom * factor, min_zoom, max_zoom)
	var vp := get_viewport().get_visible_rect().size
	target_pos = before - (screen_point - vp * 0.5) / target_zoom
	_clamp_target()


func _fit(box: Rect2, min_factor: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	var area := reserved.grow(-30.0)
	var z := minf(area.size.x / maxf(box.size.x, 1.0), area.size.y / maxf(box.size.y, 1.0))
	target_zoom = clampf(z, min_zoom * min_factor, max_zoom)
	target_pos = box.get_center() - (area.get_center() - vp * 0.5) / target_zoom
	_clamp_target()


func _ensure_visible(index: int) -> void:
	var p := _world_to_screen_target(data.countries[index]["anchor"])
	var safe := reserved.grow(-reserved.size.y * 0.12)
	if not safe.has_point(p):
		var vp := get_viewport().get_visible_rect().size
		target_pos = data.countries[index]["anchor"] - (reserved.get_center() - vp * 0.5) / target_zoom
		_clamp_target()


func _clamp_target() -> void:
	var vp := get_viewport().get_visible_rect().size
	var half := vp * 0.5 / target_zoom
	for axis in 2:
		var lo: float = half[axis] * 0.35
		var hi: float = data.size[axis] - half[axis] * 0.35
		if lo > hi:
			target_pos[axis] = data.size[axis] * 0.5
		else:
			target_pos[axis] = clampf(target_pos[axis], lo, hi)


# --- drawing -------------------------------------------------------------------------
func _px() -> float:
	return 1.0 / maxf(camera.zoom.x, 0.0001)


func _draw_grid() -> void:
	for line in data.graticule:
		_grid.draw_polyline(line, GRID, -1.0, false)
	var edge := data.outline.duplicate()
	edge.append(data.outline[0])
	_grid.draw_polyline(edge, OCEAN_EDGE, -1.0, false)


func _draw_borders() -> void:
	var w := 1.15 * _px()
	for c in data.countries:
		for loop in c["closed"]:
			_borders.draw_polyline(loop, BORDER, w, true)
	for deco in data.decorations:
		for poly in deco["polys"]:
			var loop: PackedVector2Array = poly.duplicate()
			loop.append(poly[0])
			_borders.draw_polyline(loop, BORDER, w, true)


func _draw_markers() -> void:
	var px := _px()
	for i in data.tiny:
		var at: Vector2 = data.countries[i]["anchor"]
		_markers.draw_circle(at, 6.5 * px, BORDER)
		_markers.draw_circle(at, 5.0 * px, _colors[i] if _colors.size() > i else NO_DATA)


func _draw_highlight() -> void:
	var px := _px()
	if hovered >= 0 and hovered != selected:
		_outline(_highlight, hovered, Color(1, 1, 1, 0.85), 2.2 * px)
	if selected >= 0:
		_outline(_highlight, selected, Color(SELECT, 0.28), 10.0 * px)
		_outline(_highlight, selected, SELECT, 3.0 * px)


func _outline(node: Node2D, index: int, color: Color, width: float) -> void:
	var c: Dictionary = data.countries[index]
	if c["tiny"]:
		node.draw_arc(c["anchor"], 11.0 * _px() + width * 0.5, 0.0, TAU, 32, color, width, true)
	for loop in c["closed"]:
		node.draw_polyline(loop, color, width, true)


func _draw_labels() -> void:
	var z := camera.zoom.x
	var font := ThemeDB.fallback_font
	var px := 1.0 / z
	for i in data.draw_order:
		var c: Dictionary = data.countries[i]
		var text: String = c["name"]
		var box: Rect2 = c["home_bbox"]
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
		var is_sel := i == selected
		if not is_sel and (box.size.x * z < tw * 1.15 or box.size.y * z < LABEL_SIZE * 1.6):
			continue
		var at: Vector2 = c["anchor"]
		if c["tiny"] and is_sel:
			at += Vector2(0.0, 26.0 * px)
		_labels.draw_set_transform(at, 0.0, Vector2(px, px))
		var pos := Vector2(-tw * 0.5, LABEL_SIZE * 0.36)
		var col := SELECT if is_sel else Color(1, 1, 1, 0.92)
		_labels.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, 5, Color(0.02, 0.04, 0.08, 0.85))
		_labels.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, col)
	_labels.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_cursor() -> void:
	if cursor_mode != Cursor.STICK:
		return
	var p := cursor_screen
	var s := get_viewport().get_visible_rect().size.y / 1080.0
	var col := SELECT if hovered >= 0 else Color(1, 1, 1, 0.9)
	_cursor_node.draw_circle(p, 20.0 * s, Color(0, 0, 0, 0.25))
	_cursor_node.draw_arc(p, 18.0 * s, 0.0, TAU, 40, Color(0, 0, 0, 0.6), 6.0 * s, true)
	_cursor_node.draw_arc(p, 18.0 * s, 0.0, TAU, 40, col, 3.0 * s, true)
	for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_cursor_node.draw_line(p + d * 8.0 * s, p + d * 28.0 * s, col, 3.0 * s, true)
	_cursor_node.draw_circle(p, 3.0 * s, col)
