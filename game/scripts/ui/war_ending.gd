extends "res://scripts/ui/overlay.gd"
## Rush of Power v0.3.1 - the nuclear war ending. Plays over the world map:
## a red alert and a teletype warning, missile tracks arcing between the two sides
## and their closest allies, impacts, and then the world turning to ash before the
## verdict: nobody wins. A (or B) skips to the end; then A returns to the title.

const MONO := preload("res://fonts/JetBrainsMono-Bold.ttf")
const WAR_RED := Color("e0564a")
const AMBER := Color("ffb347")
const T_ASH := 6.5            ## the map starts to turn grey
const T_VERDICT := 10.0       ## the verdict fades in
const T_BUTTON := 11.5

const ASH_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float ash = 0.0;
uniform float alarm = 0.0;
uniform float flash = 0.0;
void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(g) * vec3(0.62, 0.58, 0.55), ash);
	vec2 d = UV - vec2(0.5);
	float v = smoothstep(0.2, 0.75, length(d * vec2(1.5, 1.0)));
	c = mix(c, vec3(0.75, 0.04, 0.03), alarm * (0.25 + 0.75 * v));
	c = mix(c, vec3(1.0, 0.96, 0.88), flash);
	COLOR = vec4(c, 1.0);
}
"""

var world_map: Node2D = null
var _t := 0.0
var _running := false
var _missiles: Array = []     ## {from, to, t0, dur, side}
var _sides := [0, 1]
var _countries_hit := {}
var _rng := RandomNumberGenerator.new()
var _mat: ShaderMaterial
var _fx: Control
var _tty: Label
var _tty_box: PanelContainer
var _tty_lines: Array = []
var _verdict: VBoxContainer
var _stats: Label
var _button: Button
var _hour := 3
var _minute := 12


func setup(ui_theme: Theme) -> void:
	init_overlay(ui_theme, 0.0)
	var screen := ColorRect.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = ASH_SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	screen.material = _mat
	add_child(screen)
	_fx = Control.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_tty_box = PanelContainer.new()
	_tty_box.add_theme_stylebox_override("panel", UiTheme.box(Color(0.03, 0.01, 0.01, 0.78), Color(AMBER, 0.35), 1, 4, 18))
	# bottom left, over the empty South Pacific, growing upwards
	_tty_box.anchor_top = 1.0
	_tty_box.anchor_bottom = 1.0
	_tty_box.offset_left = 52
	_tty_box.offset_top = -40
	_tty_box.offset_bottom = -40
	_tty_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_tty_box)
	_tty = Label.new()
	_tty.add_theme_font_override("font", MONO)
	_tty.add_theme_font_size_override("font_size", 26)
	_tty.add_theme_color_override("font_color", AMBER)
	_tty.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_tty.add_theme_constant_override("shadow_offset_x", 2)
	_tty.add_theme_constant_override("shadow_offset_y", 2)
	_tty_box.add_child(_tty)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.box(Color(0.02, 0.01, 0.01, 0.82), Color(WAR_RED, 0.7), 2, 6, 40))
	center.add_child(panel)
	_verdict = VBoxContainer.new()
	_verdict.custom_minimum_size = Vector2(1180, 0)
	_verdict.add_theme_constant_override("separation", 14)
	panel.add_child(_verdict)
	_verdict.modulate = Color(1, 1, 1, 0)
	panel.modulate = Color(1, 1, 1, 0)
	_verdict.set_meta("panel", panel)


## Start the sequence for the war that just ended the game.
func play() -> void:
	_rng.seed = int(game.rng.seed) + 1945
	_hour = _rng.randi_range(1, 5)
	_minute = _rng.randi_range(0, 59)
	var e: Dictionary = game.standoff_results[-1] if not game.standoff_results.is_empty() else {}
	_sides = [int(e.get("challenger", game.player)), int(e.get("mover", (game.player + 1) % 3))]
	if _sides[0] == _sides[1] or _sides[0] < 0 or _sides[1] < 0:
		_sides = [game.player, (game.player + 1) % 3]
	_plan_missiles()
	_build_verdict(e)
	_t = 0.0
	_running = true
	_tty_lines = _teletype(e)
	visible = true
	set_process(true)


func _plan_missiles() -> void:
	_missiles.clear()
	_countries_hit.clear()
	var data = world_map.data
	for k in 2:
		var side: int = _sides[k]
		var enemy: int = _sides[1 - k]
		var home: int = game.power_country[side]
		var origins: Array = _points_in(data, home, 3)
		var targets: Array = []
		for pnt in _points_in(data, game.power_country[enemy], 5):
			targets.append([pnt, game.power_country[enemy]])
		for ally in _allies(enemy):
			targets.append([data.countries[ally]["anchor"], ally])
		for n in targets.size():
			var t0: float = 1.3 + _rng.randf() * 2.8 + (0.35 if k == 1 else 0.0)
			_missiles.append({"from": origins[n % origins.size()], "to": targets[n][0], "t0": t0,
				"dur": 2.0 + _rng.randf() * 1.1, "side": side, "country": targets[n][1]})


## The enemy's closest friends: defence pacts first, then the warmest big countries.
func _allies(p: int) -> Array:
	var out := []
	for i in game.scored:
		if game.is_power(i):
			continue
		var c: Dictionary = game.countries[i]
		if c.treaty[p] >= 3 or c.align[p] >= 60.0:
			out.append(i)
	out.sort_custom(func(a, b): return game.countries[a].treaty[p] * 100.0 + game.countries[a].weight > game.countries[b].treaty[p] * 100.0 + game.countries[b].weight)
	return out.slice(0, 4)


## Up to n points inside a country (its label anchor first).
func _points_in(data, idx: int, n: int) -> Array:
	var c: Dictionary = data.countries[idx]
	var out: Array = [c["anchor"]]
	var box: Rect2 = c["home_bbox"]
	var tries := 0
	while out.size() < n and tries < 200:
		tries += 1
		var pnt := box.position + Vector2(_rng.randf() * box.size.x, _rng.randf() * box.size.y)
		if data.country_at(pnt) == idx and out.all(func(q): return q.distance_to(pnt) > box.size.length() * 0.12):
			out.append(pnt)
	return out


func _teletype(e: Dictionary) -> Array:
	var where: String = game.countries[int(e.i)].name.to_upper() if e.has("i") else "A DISTANT CRISIS"
	return [
		"FLASH   FLASH   FLASH",
		"%s  %02d:%02dZ   STRATEGIC WARNING" % [game.date_text().to_upper(), _hour, _minute],
		"STANDOFF OVER %s HAS FAILED" % where,
		"LAUNCHES DETECTED: %s  /  %s" % [Rules.POWER_NAMES[_sides[0]].to_upper(), Rules.POWER_NAMES[_sides[1]].to_upper()],
		"ALL STRATEGIC FORCES RELEASED",
	]


func _build_verdict(e: Dictionary) -> void:
	clear(_verdict)
	var t := UiTheme.label("NUCLEAR WAR", 104, WAR_RED)
	t.add_theme_font_override("font", UiTheme.heavy_font(1.1, 6))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_verdict.add_child(t)
	var n := UiTheme.label("Nobody wins.", 46, Color.WHITE)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_verdict.add_child(n)
	_verdict.add_child(HSeparator.new())
	var story := UiTheme.label(str(e.get("text", "A standoff ended in war.")), 28, UiTheme.TEXT)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_verdict.add_child(story)
	_stats = UiTheme.label("", 26, UiTheme.MUTED)
	_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_verdict.add_child(_stats)
	var lost := UiTheme.label("Every alliance, every vote and every point of Standing won since 2026 is gone. " +
		"The aim was to gain influence without a war. Every standoff could have ended with a step back, or with mediation.", 24, UiTheme.MUTED)
	lost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_verdict.add_child(lost)
	_verdict.add_child(UiTheme.label("%s  ·  World Tension %d" % [game.date_text(), int(game.world_tension)], 22, UiTheme.DIM))
	_button = Button.new()
	_button.text = "Return to title"
	_button.custom_minimum_size = Vector2(0, 70)
	_button.pressed.connect(on_back)
	_button.visible = false
	_verdict.add_child(_button)


func _process(delta: float) -> void:
	if not visible or not _running:
		return
	_t += delta
	# the red alert pulses until the impacts, then fades as the ash spreads
	var pulse := 0.5 + 0.5 * sin(_t * 7.0)
	var alarm := 0.0
	if _t < T_ASH:
		alarm = minf(1.0, _t / 0.4) * (0.18 + 0.22 * pulse)
	else:
		alarm = maxf(0.0, 0.4 - (_t - T_ASH) * 0.15) * (0.4 + 0.6 * pulse)
	var flash := 0.0
	var hits := 0
	for m in _missiles:
		var land: float = m.t0 + m.dur
		if _t >= land:
			hits += 1
			_countries_hit[m.country] = true
			flash = maxf(flash, (0.55 if land < 4.6 else 0.25) * exp(-(_t - land) * 6.0))
	_mat.set_shader_parameter("alarm", alarm)
	_mat.set_shader_parameter("flash", flash)
	_mat.set_shader_parameter("ash", clampf((_t - T_ASH) / 3.5, 0.0, 0.88))
	# teletype: one character every 25 ms
	var chars := int(maxf(0.0, _t - 0.3) / 0.025)
	var shown := []
	for line in _tty_lines:
		if chars <= 0:
			break
		shown.append(line.substr(0, chars))
		chars -= line.length() + 8
	if hits > 0 and _t > 3.0:
		shown.append("IMPACTS CONFIRMED: %d" % hits)
	_tty.text = "\n".join(PackedStringArray(shown))
	_tty_box.visible = not shown.is_empty()
	_tty_box.modulate.a = clampf(1.0 - (_t - T_VERDICT) / 1.0, 0.0, 1.0)
	# the verdict
	if _t >= T_VERDICT:
		var a := clampf((_t - T_VERDICT) / 1.2, 0.0, 1.0)
		_verdict.modulate.a = a
		(_verdict.get_meta("panel") as Control).modulate.a = a
		_stats.text = "%d targets struck in %d countries within the hour." % [_missiles.size(), _countries_hit.size()]
	if _t >= T_BUTTON and not _button.visible:
		_button.visible = true
		_button.grab_focus.call_deferred()
	_fx.queue_redraw()


func _draw_fx() -> void:
	if world_map == null or _missiles.is_empty():
		return
	var xf: Transform2D = world_map.get_canvas_transform()
	for m in _missiles:
		var a: Vector2 = xf * (m.from as Vector2)
		var b: Vector2 = xf * (m.to as Vector2)
		var ctrl := (a + b) * 0.5 + Vector2(0, -0.35 * a.distance_to(b) - 40.0)
		var u := clampf((_t - m.t0) / m.dur, 0.0, 1.0)
		if _t < m.t0:
			continue
		var col: Color = Rules.POWER_COLORS[m.side].lightened(0.45)
		# the whole track stays as a faint scar once flown
		var steps := 28
		var prev := a
		for s in range(1, steps + 1):
			var k := float(s) / steps
			if k > u:
				break
			var pnt := _bez(a, ctrl, b, k)
			var fade := clampf(1.0 - (u - k) / 0.3, 0.12, 1.0) if u < 1.0 else 0.14
			draw_track(prev, pnt, Color(col, fade * 0.9), 2.5)
			prev = pnt
		if u < 1.0:
			var head := _bez(a, ctrl, b, u)
			_fx.draw_circle(head, 5.0, Color(1, 1, 0.92))
			_fx.draw_circle(head, 11.0, Color(col, 0.35))
		else:
			_impact(b, _t - (m.t0 + m.dur))


func draw_track(p: Vector2, q: Vector2, col: Color, w: float) -> void:
	_fx.draw_line(p, q, col, w, true)


func _impact(at: Vector2, age: float) -> void:
	if age < 1.8:
		var r := 70.0 * (1.0 - exp(-age * 5.0))
		_fx.draw_circle(at, r, Color(1.0, 0.62, 0.25, 0.55 * exp(-age * 1.6)))
		_fx.draw_circle(at, r * 0.45, Color(1, 0.97, 0.85, exp(-age * 2.5)))
		_fx.draw_arc(at, 30.0 + age * 110.0, 0.0, TAU, 48, Color(1, 0.85, 0.6, 0.6 * exp(-age * 2.0)), 3.0, true)
	# embers that keep glowing
	var glow := 0.55 + 0.25 * sin(_t * 3.0 + at.x * 0.05)
	_fx.draw_circle(at, 7.0, Color(1.0, 0.45, 0.12, glow))
	_fx.draw_circle(at, 16.0 + minf(age, 6.0) * 2.0, Color(0.55, 0.5, 0.48, 0.18))


static func _bez(a: Vector2, c: Vector2, b: Vector2, k: float) -> Vector2:
	return a.lerp(c, k).lerp(c.lerp(b, k), k)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if (event.is_action_pressed("ui_accept") or event.is_action_pressed("back")) and _t < T_VERDICT:
		get_viewport().set_input_as_handled()
		_t = T_VERDICT                # skip ahead
	elif event.is_action_pressed("back") and _button.visible:
		get_viewport().set_input_as_handled()
		on_back()


func focus_default() -> void:
	if _button and _button.visible:
		_button.grab_focus.call_deferred()
