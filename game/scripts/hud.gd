extends Control
## Rush of Power v0.3.0 - on-map overlay: top bar, country dossier, legend,
## button hints and short notices.

const UiTheme = preload("res://scripts/ui_theme.gd")
const Rules = preload("res://scripts/sim/rules.gd")

const PANEL_WIDTH := 560.0
const TOP_BAR := 84.0
const BOTTOM_BAR := 84.0
const SAFE := 40.0

var map: Node2D
var game = null
var _sub_label: Label
var version := ""

var _view_label: Label
var _dossier: PanelContainer
var _d_name: Label
var _d_formal: Label
var _d_grid: GridContainer
var _d_note: Label
var _legend: PanelContainer
var _legend_title: Label
var _legend_rows: VBoxContainer
var _legend_note: Label
var _hints: HBoxContainer
var _toast: Label
var _toast_tween: Tween


func setup(world_map: Node2D, ui_theme: Theme, game_version: String) -> void:
	map = world_map
	theme = ui_theme
	version = game_version
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	map.selection_changed.connect(func(_i): _refresh_dossier())
	map.hover_changed.connect(func(_i): _refresh_dossier())
	map.view_changed.connect(func(_m): _refresh_legend())
	map.region_changed.connect(func(n): toast(n))
	GameInput.device_changed.connect(func(_pad): _refresh_hints())
	get_viewport().size_changed.connect(_update_reserved)
	_refresh_legend()
	_refresh_dossier()
	_refresh_hints()


func _build() -> void:
	# Shades behind the top and bottom bars keep text readable over any map colour.
	var top_shade := UiTheme.vshade(0.92, 0.0)
	top_shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_shade.offset_bottom = TOP_BAR + 40
	add_child(top_shade)
	var bottom_shade := UiTheme.vshade(0.0, 0.94)
	bottom_shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_shade.offset_top = -BOTTOM_BAR - 50
	add_child(bottom_shade)

	# Top bar ------------------------------------------------------------------
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = SAFE
	top.offset_right = -SAFE
	top.offset_top = 22
	top.offset_bottom = TOP_BAR
	add_child(top)
	var logo := UiTheme.label("RUSH OF POWER", 30, UiTheme.ACCENT)
	logo.add_theme_font_override("font", UiTheme.heavy_font(0.9, 3))
	top.add_child(logo)
	_sub_label = UiTheme.label("World map preview  ·  v%s" % version, 22, UiTheme.MUTED)
	_sub_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_sub_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	_view_label = UiTheme.label("", 24, UiTheme.TEXT)
	_view_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_view_label)

	# Country dossier (right) -----------------------------------------------------
	_dossier = PanelContainer.new()
	_dossier.anchor_left = 1.0
	_dossier.anchor_right = 1.0
	_dossier.anchor_top = 0.0
	_dossier.anchor_bottom = 0.0
	_dossier.offset_left = -PANEL_WIDTH - SAFE
	_dossier.offset_right = -SAFE
	_dossier.offset_top = TOP_BAR + 6
	_dossier.offset_bottom = TOP_BAR + 6
	_dossier.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	add_child(_dossier)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	_dossier.add_child(dv)
	_d_name = UiTheme.label("", 40, Color.WHITE)
	_d_name.add_theme_font_override("font", UiTheme.heavy_font(0.7))
	_d_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_d_name)
	_d_formal = UiTheme.label("", 22, UiTheme.MUTED)
	_d_formal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_d_formal)
	dv.add_child(HSeparator.new())
	_d_grid = GridContainer.new()
	_d_grid.columns = 2
	_d_grid.add_theme_constant_override("h_separation", 22)
	_d_grid.add_theme_constant_override("v_separation", 10)
	dv.add_child(_d_grid)
	dv.add_child(HSeparator.new())
	_d_note = UiTheme.label("Alignment, stability, military and resources arrive with gameplay in v0.2.0.", 20, UiTheme.DIM)
	_d_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_d_note)

	# Legend (bottom left) ----------------------------------------------------------
	_legend = PanelContainer.new()
	_legend.anchor_top = 1.0
	_legend.anchor_bottom = 1.0
	_legend.offset_left = SAFE
	_legend.offset_bottom = -BOTTOM_BAR - 6
	_legend.offset_top = -BOTTOM_BAR - 6
	_legend.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_legend)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	_legend.add_child(lv)
	_legend_title = UiTheme.label("", 24, UiTheme.ACCENT)
	lv.add_child(_legend_title)
	_legend_rows = VBoxContainer.new()
	_legend_rows.add_theme_constant_override("separation", 5)
	lv.add_child(_legend_rows)
	_legend_note = UiTheme.label("", 17, UiTheme.DIM)
	lv.add_child(_legend_note)

	# Button hints (bottom) ------------------------------------------------------------
	_hints = HBoxContainer.new()
	_hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hints.offset_left = SAFE
	_hints.offset_right = -SAFE
	_hints.offset_top = -BOTTOM_BAR + 14
	_hints.offset_bottom = -22
	_hints.add_theme_constant_override("separation", 26)
	add_child(_hints)

	# Toast (top centre) -----------------------------------------------------------------
	_toast = UiTheme.label("", 40, Color.WHITE)
	_toast.add_theme_font_override("font", UiTheme.heavy_font(0.7, 2))
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.9))
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_toast.offset_top = TOP_BAR + 16
	_toast.offset_bottom = TOP_BAR + 80
	_toast.modulate.a = 0.0
	add_child(_toast)


func toast(text: String, seconds: float = 1.6) -> void:
	_toast.text = text
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(seconds)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)


# --- dossier ---------------------------------------------------------------------------
func _refresh_dossier() -> void:
	var idx: int = map.selected if map.selected >= 0 else map.hovered
	_dossier.visible = idx >= 0
	_update_reserved()
	if idx < 0:
		return
	if game != null:
		_refresh_game_dossier(idx)
		return
	var c: Dictionary = map.data.countries[idx]
	_d_name.text = c["name_long"]
	_d_formal.text = c["formal"] if c["formal"] != c["name_long"] else ""
	_d_formal.visible = not _d_formal.text.is_empty()
	for child in _d_grid.get_children():
		child.queue_free()
	_row("Region", c.get("region_name", ""))
	if c["pop"] > 0:
		_row("Population", "%s  (%d est.)" % [fmt_people(c["pop"]), c["pop_year"]])
	if c["gdp_musd"] > 0:
		_row("Economy (GDP)", "%s  (%d)" % [fmt_money(c["gdp_musd"] * 1e6), c["gdp_year"]])
		if c["pop"] > 0:
			_row("Per person", fmt_money(c["gdp_musd"] * 1e6 / c["pop"]))
	if not c["income"].is_empty():
		_row("Income group", c["income"])
	if not c["economy"].is_empty():
		_row("Development", c["economy"])
	if c["limited_recognition"]:
		_row("Status", "Limited international recognition")
	if not c["territories"].is_empty():
		_row("Territories", ", ".join(PackedStringArray(c["territories"])))
	_d_note.text = "Hovering - press A to select." if idx != map.selected \
		else "Alignment, stability, military and resources arrive with gameplay in v0.2.0."


func set_game(g) -> void:
	game = g
	refresh_game()


func refresh_game() -> void:
	if game == null:
		_sub_label.text = "World map preview  ·  v%s" % version
	else:
		var p: int = game.player
		_sub_label.text = "%s  ·  %s  ·  Standing %+.0f (%+.1f)  ·  Influence %d / %d IP  ·  Fund %d  ·  Research %d  ·  Tension %d" % [game.date_text(), Rules.POWER_NAMES[p],
			game.standing[p], game.standing[p] - game.start_standing[p], game.committed(p), game.budget[p], game.funds[p], game.rp[p], int(game.world_tension)]
	_refresh_hints()
	_refresh_dossier()


func _refresh_game_dossier(idx: int) -> void:
	var g: Dictionary = game.countries[idx]
	var p: int = game.player
	_d_name.text = g.name_long
	var leader := ""
	if g.leaders is Dictionary:
		var hg = g.leaders.get("head_of_government")
		var hs = g.leaders.get("head_of_state")
		var who = hg if (hg is Dictionary and str(hg.get("name", "")) != "") else hs
		if who is Dictionary:
			leader = "%s %s" % [who.get("title", ""), who.get("name", "")]
	_d_formal.text = leader
	_d_formal.visible = leader != ""
	for child in _d_grid.get_children():
		child.queue_free()
	if game.is_power(idx):
		_row("Great power", "%s" % ("You" if game.power_country[p] == idx else "Rival"))
	else:
		_row("Towards you", "%s  (%+d)" % [Rules.band(g.align[p]), int(round(g.align[p]))])
		for q in 3:
			if q != p:
				_row("Towards " + Rules.POWER_SHORT[q], "%s  (%+d)" % [Rules.band(g.align[q]), int(round(g.align[q]))])
		_row("Weight", "%.1f of 1,000" % g.weight)
	_row("Region", g.region)
	_row("Stability", "%d / 100" % int(g.stability))
	_row("Conflict", Rules.CONFLICT_NAMES[g.conflict])
	_row("Economy", "%s  ·  %+.1f%%" % [fmt_money(g.gdp), g.growth])
	var mine := (game.actions[p].get(idx, {}) as Dictionary).size()
	if mine > 0:
		_row("Your actions", "%d running here" % mine)
	_d_note.text = "Hovering - press A to open." if idx != map.selected else "Press A to open the dossier and act."


func _row(key: String, value: String) -> void:
	var k := UiTheme.label(key, 22, UiTheme.MUTED)
	k.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_d_grid.add_child(k)
	var v := UiTheme.label(value, 24, UiTheme.TEXT)
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.custom_minimum_size = Vector2(300, 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_d_grid.add_child(v)


static func fmt_people(n: float) -> String:
	if n >= 1e9: return "%.2f billion" % (n / 1e9)
	if n >= 1e6: return "%.1f million" % (n / 1e6)
	if n >= 1e3: return "%d thousand" % int(round(n / 1e3))
	return str(int(n))


static func fmt_money(usd: float) -> String:
	if usd >= 1e12: return "$%.2f trillion" % (usd / 1e12)
	if usd >= 1e9: return "$%.1f billion" % (usd / 1e9) if usd < 1e11 else "$%d billion" % int(round(usd / 1e9))
	if usd >= 1e6: return "$%d million" % int(round(usd / 1e6))
	return "$" + fmt_int(int(round(usd)))


static func fmt_int(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


# --- legend -------------------------------------------------------------------------------
func _refresh_legend() -> void:
	_view_label.text = "Map view:  %s" % map.view_name()
	_legend_title.text = map.view_name()
	for child in _legend_rows.get_children():
		child.queue_free()
	for entry in map.legend():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var sw := ColorRect.new()
		sw.color = entry[0]
		sw.custom_minimum_size = Vector2(26, 20)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sw)
		row.add_child(UiTheme.label(entry[1], 20, UiTheme.TEXT))
		_legend_rows.add_child(row)
	_legend_note.text = map.view_note()
	_legend_note.visible = not _legend_note.text.is_empty()


# --- hints ----------------------------------------------------------------------------------
func _refresh_hints() -> void:
	for child in _hints.get_children():
		child.queue_free()
	var items: Array
	if game != null:
		if GameInput.using_gamepad or Input.get_connected_joypads().size() > 0:
			items = [["D-pad", "Move"], ["L-stick", "Cursor"], ["A", "Open country"], ["B", "Back"], ["LB RB", "Region"],
				["LT RT", "Zoom"], ["Y", "Map view"], ["Select", "Diplomacy"], ["Start", "Menu / end quarter"]]
		else:
			items = [["Arrows", "Move"], ["Mouse", "Point"], ["Enter", "Open country"], ["Esc", "Back"], ["Q E", "Region"],
				["+ -", "Zoom"], ["Tab", "Map view"], ["G", "Diplomacy"], ["P", "Menu / end quarter"]]
	elif GameInput.using_gamepad or Input.get_connected_joypads().size() > 0:
		items = [["D-pad", "Move"], ["L-stick", "Cursor"], ["A", "Select / zoom"], ["B", "Back"],
			["LB RB", "Region"], ["LT RT", "Zoom"], ["Y", "Map view"], ["X", "World"], ["Start", "Menu"]]
	else:
		items = [["Arrows", "Move"], ["Mouse", "Point"], ["Enter", "Select / zoom"], ["Esc", "Back"],
			["Q E", "Region"], ["+ -", "Zoom"], ["Tab", "Map view"], ["C", "World"], ["P", "Menu"]]
	for it in items:
		_hints.add_child(UiTheme.hint(it[0], it[1]))


func _update_reserved() -> void:
	if map == null:
		return
	var vp := get_viewport_rect().size
	var right := vp.x - (PANEL_WIDTH + SAFE * 1.5 if _dossier.visible else 0.0)
	map.set_reserved(Rect2(Vector2(0, TOP_BAR), Vector2(right, vp.y - TOP_BAR - BOTTOM_BAR)))
