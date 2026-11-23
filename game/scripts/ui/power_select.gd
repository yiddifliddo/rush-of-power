extends "res://scripts/ui/overlay.gd"
## Rush of Power v0.2.7 - choose your power (D-pad left/right, A to start).

signal chosen(power: int)

## v0.2.7: strengths (25% cheaper, 50% stronger) and weaknesses (25% weaker).
const BLURB := [
	["Alliances, cyber and proxies", "Largest economy and the widest alliance network.",
		"Strong at: cyber operations and hacking, arming rebels, alliances.", "Weak at: fake news. Voters dislike casualties."],
	["Trade and investment", "The world's workshop and its biggest lender.",
		"Strong at: trade wars, loans and resource deals, cyber espionage.", "Weak at: fake news, arming rebels. Few formal allies."],
	["Force and disinformation", "Military and energy power with a smaller economy.",
		"Strong at: information and fake news campaigns, contractors and arms, cable sabotage and jamming.", "Weak at: aid, trade deals and loans. A small budget."],
]

var _cards: Array = []


func setup(ui_theme: Theme) -> void:
	init_overlay(ui_theme, 0.82)


func show_choices(preview) -> void:
	clear_cards()
	var title := UiTheme.label("Choose your power", 52, Color.WHITE)
	title.add_theme_font_override("font", UiTheme.heavy_font(0.9, 2))
	title.position = Vector2(140, 90)
	add_child(title)
	_cards.append(title)
	var sub := UiTheme.label("1 January 2026. Ten years. Win the most Standing without starting a war.", 26, UiTheme.MUTED)
	sub.position = Vector2(140, 168)
	add_child(sub)
	_cards.append(sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.position = Vector2(140, 240)
	add_child(row)
	_cards.append(row)
	var buttons := []
	for p in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(520, 640)
		b.pressed.connect(func(): chosen.emit(p))
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 30
		v.offset_right = -30
		v.offset_top = 28
		v.offset_bottom = -28
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 12)
		var bar := ColorRect.new()
		bar.color = Rules.POWER_COLORS[p]
		bar.custom_minimum_size = Vector2(0, 10)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(bar)
		var pname := UiTheme.label(Rules.POWER_NAMES[p], 42, Color.WHITE)
		pname.add_theme_font_override("font", UiTheme.heavy_font(0.8))
		v.add_child(pname)
		v.add_child(UiTheme.label(BLURB[p][0], 26, Rules.POWER_COLORS[p].lightened(0.35)))
		for k in range(1, 4):
			var l := UiTheme.label(BLURB[p][k], 22, UiTheme.TEXT if k == 1 else UiTheme.MUTED)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(450, 0)
			v.add_child(l)
		var gap := Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(gap)
		var allies := 0
		var hostile := 0
		for i in preview.scored:
			if preview.countries[i].align[p] >= 60.0:
				allies += 1
			elif preview.countries[i].align[p] <= -60.0:
				hostile += 1
		v.add_child(UiTheme.label("Starting Standing  %+.0f" % preview.standing[p], 26, Color.WHITE))
		v.add_child(UiTheme.label("Influence  %d IP a quarter" % preview.budget[p], 24, UiTheme.TEXT))
		v.add_child(UiTheme.label("Close allies  %d   ·   Hostile  %d" % [allies, hostile], 24, UiTheme.TEXT))
		for child in v.get_children():
			if child is Control:
				child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		row.add_child(b)
		buttons.append(b)
	_cards.append_array(buttons)
	var hints := HBoxContainer.new()
	hints.add_theme_constant_override("separation", 26)
	hints.position = Vector2(140, 980)
	hints.add_child(UiTheme.hint("D-pad", "Choose"))
	hints.add_child(UiTheme.hint("A", "Start"))
	hints.add_child(UiTheme.hint("B", "Back"))
	hints.add_child(UiTheme.label("     Strengths cost 25% less and work 50% better.  Score = Standing gained against each power's par.", 20, UiTheme.DIM))
	add_child(hints)
	_cards.append(hints)
	visible = true
	(buttons[0] as Button).grab_focus.call_deferred()


func clear_cards() -> void:
	for c in _cards:
		if is_instance_valid(c) and c.get_parent() == self:
			remove_child(c)
			c.queue_free()
	_cards.clear()
