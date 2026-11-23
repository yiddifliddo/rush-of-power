extends RefCounted
## Rush of Power v0.1.0 - shared look and feel.
##
## A dark "situation room" theme sized for a TV viewed from the sofa:
## large text, strong focus outlines for controller navigation.

const BG := Color("070d18")
const PANEL := Color(0.055, 0.085, 0.14, 0.93)
const PANEL_EDGE := Color(0.22, 0.32, 0.46, 0.9)
const ACCENT := Color("ffc857")
const ACCENT_2 := Color("4fd1c5")
const TEXT := Color("e8eef6")
const MUTED := Color("8fa1ba")
const DIM := Color("5b6b82")

const FONT_SIZE := 30


static func box(bg: Color, edge: Color, edge_width: int = 2, radius: int = 10, pad: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(edge_width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.anti_aliasing = true
	return sb


static func heavy_font(embolden: float = 0.9, spacing: int = 0) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = embolden
	if spacing != 0:
		fv.spacing_glyph = spacing
	return fv


static func build() -> Theme:
	var t := Theme.new()
	t.default_font_size = FONT_SIZE

	var normal := box(Color(0.09, 0.13, 0.21, 0.95), Color(0.24, 0.32, 0.45), 2, 12, 18)
	normal.content_margin_left = 28
	normal.content_margin_right = 28
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.13, 0.19, 0.3, 0.97)
	hover.border_color = ACCENT.darkened(0.35)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.2, 0.17, 0.08, 0.97)
	pressed.border_color = ACCENT
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.07, 0.09, 0.13, 0.8)
	disabled.border_color = Color(0.16, 0.2, 0.27)
	var focus := box(Color(1, 0.78, 0.34, 0.10), ACCENT, 4, 12, 18)
	focus.draw_center = true
	focus.expand_margin_left = 4
	focus.expand_margin_right = 4
	focus.expand_margin_top = 4
	focus.expand_margin_bottom = 4

	for kind in ["Button"]:
		t.set_stylebox("normal", kind, normal)
		t.set_stylebox("hover", kind, hover)
		t.set_stylebox("pressed", kind, pressed)
		t.set_stylebox("hover_pressed", kind, pressed)
		t.set_stylebox("disabled", kind, disabled)
		t.set_stylebox("focus", kind, focus)
		t.set_color("font_color", kind, TEXT)
		t.set_color("font_hover_color", kind, Color.WHITE)
		t.set_color("font_focus_color", kind, Color.WHITE)
		t.set_color("font_pressed_color", kind, ACCENT)
		t.set_color("font_hover_pressed_color", kind, ACCENT)
		t.set_color("font_disabled_color", kind, DIM)
		t.set_font_size("font_size", kind, 34)

	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", box(PANEL, PANEL_EDGE, 2, 14, 22))
	t.set_stylebox("panel", "Panel", box(PANEL, PANEL_EDGE, 2, 14, 22))
	t.set_constant("separation", "VBoxContainer", 14)
	t.set_constant("separation", "HBoxContainer", 14)
	var sep := StyleBoxLine.new()
	sep.color = PANEL_EDGE
	sep.thickness = 2
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 18)
	return t


## A small rounded "button glyph" chip followed by a label, e.g. [A] Select.
static func hint(glyph: String, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip := PanelContainer.new()
	var sb := box(Color(0.16, 0.22, 0.33, 0.95), Color(0.36, 0.46, 0.62), 2, 8, 0)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	chip.add_theme_stylebox_override("panel", sb)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Label.new()
	g.text = glyph
	g.add_theme_font_size_override("font_size", 22)
	g.add_theme_font_override("font", heavy_font(0.6))
	g.add_theme_color_override("font_color", Color.WHITE)
	chip.add_child(g)
	row.add_child(chip)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", MUTED)
	row.add_child(l)
	return row


## A full-width shade that fades from `from_alpha` to `to_alpha` top-to-bottom.
static func vshade(from_alpha: float, to_alpha: float) -> TextureRect:
	var grad := Gradient.new()
	grad.set_color(0, Color(BG, from_alpha))
	grad.set_color(1, Color(BG, to_alpha))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 64
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func label(text: String, size: int = FONT_SIZE, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
