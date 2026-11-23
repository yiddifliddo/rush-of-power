extends "res://scripts/ui/overlay.gd"
## Rush of Power v0.3.0 - country dossier (A on a country). LB/RB switch tabs.
## v0.3.0: a row of Challenge buttons for rivals' new provocative moves here.

signal act_requested(index: int)
signal advise_requested(index: int)
signal challenge_requested(index: int, power: int, action: String)

const Hud = preload("res://scripts/hud.gd")
const RelBar = preload("res://scripts/ui/rel_bar.gd")
const TABS := ["Overview", "Relations", "Security", "Economy", "Actions here"]

var index := -1
var tab := 0
var _title: Label
var _sub: Label
var _tabs_holder: HBoxContainer
var _body: VBoxContainer
var _act: Button
var _chal_row: HBoxContainer


func setup(ui_theme: Theme) -> void:
	init_overlay(ui_theme)
	var panel := make_panel(150, 80, 150, 80)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	v.add_child(head)
	_title = UiTheme.label("", 46, Color.WHITE)
	_title.add_theme_font_override("font", UiTheme.heavy_font(0.8))
	head.add_child(_title)
	_sub = UiTheme.label("", 22, UiTheme.MUTED)
	_sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_sub)
	_tabs_holder = HBoxContainer.new()
	v.add_child(_tabs_holder)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_body)
	_chal_row = HBoxContainer.new()
	_chal_row.add_theme_constant_override("separation", 18)
	v.add_child(_chal_row)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 18)
	v.add_child(buttons)
	_act = Button.new()
	_act.text = "Act here"
	_act.custom_minimum_size = Vector2(320, 66)
	_act.pressed.connect(func(): act_requested.emit(index))
	buttons.add_child(_act)
	var close := Button.new()
	close.text = "Back to map"
	close.custom_minimum_size = Vector2(280, 66)
	close.pressed.connect(on_back)
	buttons.add_child(close)
	var ask := Button.new()
	ask.text = "Ask the advisors"
	ask.custom_minimum_size = Vector2(320, 66)
	ask.pressed.connect(func(): advise_requested.emit(index))
	buttons.add_child(ask)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(spacer)
	buttons.add_child(UiTheme.hint("LB RB", "Tabs"))
	buttons.add_child(UiTheme.hint("B", "Back"))


func show_country(i: int) -> void:
	index = i
	refresh()
	open()


func focus_default() -> void:
	_act.grab_focus.call_deferred()


func refresh() -> void:
	if game == null or index < 0:
		return
	var c: Dictionary = game.countries[index]
	_title.text = c.name_long
	_sub.text = "%s  ·  weight %.1f  ·  %s" % [c.region, c.weight, game.date_text()]
	_act.disabled = game.is_power(index) and index == game.power_country[game.player]
	clear(_tabs_holder)
	_tabs_holder.add_child(tabs_row(TABS, tab))
	_refresh_challenges()
	clear(_body)
	match tab:
		0: _overview(c)
		1: _relations(c)
		2: _security(c)
		3: _economy(c)
		_: _actions_here(c)


## Rivals' provocative moves made last quarter that you can still challenge (v0.3.0).
func _refresh_challenges() -> void:
	clear(_chal_row)
	var items: Array = game.challengeable(index)
	_chal_row.visible = not items.is_empty()
	if items.is_empty():
		return
	_chal_row.add_child(UiTheme.label("Challenge a rival's new move:", 22, UiTheme.ACCENT))
	for it in items.slice(0, 3):
		var b := Button.new()
		b.text = "%s: %s" % [Rules.POWER_SHORT[it[0]], Rules.ACTIONS[it[1]].name]
		b.custom_minimum_size = Vector2(0, 58)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func(): challenge_requested.emit(index, it[0], it[1]))
		_chal_row.add_child(b)
	_chal_row.add_child(UiTheme.label("This opens a standoff.", 20, UiTheme.DIM))


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("tab_next"):
		tab = (tab + 1) % TABS.size()
		refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("tab_prev"):
		tab = (tab + TABS.size() - 1) % TABS.size()
		refresh()
		get_viewport().set_input_as_handled()


# --- helpers -----------------------------------------------------------------
func _section(text: String) -> void:
	var l := UiTheme.label(text, 24, UiTheme.ACCENT)
	_body.add_child(l)


func _grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	g.add_theme_constant_override("v_separation", 8)
	_body.add_child(g)
	return g


func _kv(g: GridContainer, k: String, v: String, color: Color = UiTheme.TEXT) -> void:
	var kl := UiTheme.label(k, 23, UiTheme.MUTED)
	kl.custom_minimum_size = Vector2(300, 0)
	g.add_child(kl)
	var vl := UiTheme.label(v, 24, color)
	vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vl.custom_minimum_size = Vector2(900, 0)
	g.add_child(vl)


func _power_name(code: String) -> String:
	var k := Rules.POWERS.find(code)
	if k >= 0:
		return Rules.POWER_NAMES[k]
	var mi: int = game.map.index_of(code)
	return game.countries[mi].name if mi >= 0 else code


# --- tabs ----------------------------------------------------------------------
func _overview(c: Dictionary) -> void:
	var g := _grid()
	if c.leaders is Dictionary:
		for key in ["head_of_state", "head_of_government"]:
			var person = c.leaders.get(key)
			if person is Dictionary and str(person.get("name", "")) != "":
				_kv(g, person.title, person.name, Color.WHITE)
	_kv(g, "Government", "%s · %s" % [c.regime.capitalize(), c.orientation if c.orientation != "none" else "no clear leaning"])
	_kv(g, "Stability", "%d / 100" % int(c.stability), _stab_color(c.stability))
	_kv(g, "Conflict", Rules.CONFLICT_NAMES[c.conflict], Color("e8913a") if c.conflict >= 2 else UiTheme.TEXT)
	_kv(g, "Population", Hud.fmt_people(c.pop))
	_kv(g, "Economy", "%s · growth %+.1f%%" % [Hud.fmt_money(c.gdp), c.growth])
	if c.election >= 0:
		_kv(g, "Next election", game.date_text(c.election))
	if not (c.memberships as Array).is_empty():
		_kv(g, "Member of", ", ".join(PackedStringArray(c.memberships)))
	if c.nuclear:
		_kv(g, "Nuclear weapons", "Yes", Color("e06a5a"))
	var m: Dictionary = game.map.countries[index]
	if m.get("limited_recognition", false):
		_kv(g, "Status", "Limited international recognition")
	if not (m.get("territories", []) as Array).is_empty():
		_kv(g, "Territories", ", ".join(PackedStringArray(m.territories)))
	_section("Attitude to the powers")
	_power_rows(c)


func _power_rows(c: Dictionary) -> void:
	for p in 3:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var who := UiTheme.label(Rules.POWER_NAMES[p] + ("  (you)" if p == game.player else ""), 24, Rules.POWER_COLORS[p].lightened(0.25))
		who.custom_minimum_size = Vector2(300, 0)
		row.add_child(who)
		var bar := RelBar.new()
		bar.set_value(c.align[p], Rules.POWER_COLORS[p])
		row.add_child(bar)
		var val := UiTheme.label("%+d  %s" % [int(round(c.align[p])), Rules.band(c.align[p])], 24, Color.WHITE)
		val.custom_minimum_size = Vector2(250, 0)
		row.add_child(val)
		var extra := UiTheme.label("%s%s" % [Rules.TREATY_NAMES[c.treaty[p]] if c.treaty[p] > 0 else "",
			("  ·  patronage %d" % c.patronage[p]) if c.patronage[p] > 0 else ""], 20, UiTheme.MUTED)
		extra.custom_minimum_size = Vector2(330, 0)
		row.add_child(extra)
		_body.add_child(row)


func _relations(c: Dictionary) -> void:
	_power_rows(c)
	var p: int = game.player
	if game.is_power(index):
		return
	var t: Dictionary = game.terms(c, p)
	var target: float = Rules.target(t)
	_section("Why %s stands at %+d with you" % [c.name, int(round(c.align[p]))])
	var g := _grid()
	var mem_w := Rules.W_MEMORY if t.memory >= 0.0 else Rules.W_GRIEVANCE
	_kv(g, "Political systems", "%+.1f   (%s vs %s)" % [Rules.W_VALUES * t.values, c.regime, Rules.POWER_REGIME[p]])
	_kv(g, "Trade", "%+.1f   (%d%% of its trade is with you)" % [Rules.W_TRADE * t.trade, int(c.trade[p])])
	_kv(g, "Security ties", "%+.1f   (%s)" % [Rules.W_SECURITY * t.security, Rules.TREATY_NAMES[c.treaty[p]]])
	_kv(g, "Fear of you", "%+.1f" % (-Rules.W_THREAT * t.threat))
	_kv(g, "Memory of past deeds", "%+.1f" % (mem_w * t.memory))
	_kv(g, "Ties to your rivals", "%+.1f" % (Rules.W_CAMP * t.camp * (1.0 + Rules.PATRON_CAMP * t.patronage)))
	if t.patronage > 0:
		_kv(g, "Your backing (patronage)", "%+.1f" % (Rules.PATRON_TERM * t.patronage))
	_kv(g, "History and other ties", "%+.1f" % t.residual)
	_kv(g, "Natural level", "%+d  →  drifting %s" % [int(round(target)),
		"up" if target > c.align[p] + 1.0 else ("down" if target < c.align[p] - 1.0 else "nowhere")], Color.WHITE)
	# v0.2.12: warning signs of a campaign against you that hasn't been traced yet
	if game.suspects(p, index):
		var loss: float = game.hidden_erosion(p, index)
		_kv(g, "Suspected disinformation", ("Unexplained loss of about %.1f a quarter - source unknown" % loss) if loss > 0.05
			else "Recent signs of a campaign - source unknown", Color("e06a5a"))


func _security(c: Dictionary) -> void:
	var g := _grid()
	_kv(g, "Conflict", Rules.CONFLICT_NAMES[c.conflict])
	_kv(g, "Government strength", "%.1f" % c.gov_strength)
	_kv(g, "Rebel strength", "%.1f%s" % [c.rebel_strength, "   - rebels are winning!" if c.rebel_strength > c.gov_strength else ""],
		Color("e06a5a") if c.rebel_strength > c.gov_strength else UiTheme.TEXT)
	_kv(g, "Military spending", "$%.1f billion a year" % c.milex)
	if not (c.backing as Array).is_empty():
		var lines := []
		for b in c.backing:
			var kind := str(b.get("kind", ""))
			lines.append("%s - level %d%s" % [_power_name(str(b.patron)), int(b.level), (" (" + kind.trim_prefix("group:").strip_edges() + ")") if kind != "" else ""])
		_kv(g, "Foreign backing", "\n".join(PackedStringArray(lines)))
	if not (c.forces as Array).is_empty():
		_kv(g, "Foreign forces based here", ", ".join(PackedStringArray((c.forces as Array).map(func(x): return _power_name(str(x))))))
	if c.breakaway:
		_kv(g, "Breakaway region", "Yes - a frozen conflict backed from outside (%s)" % ", ".join(PackedStringArray((c.breakaway_patrons as Array).map(func(x): return _power_name(str(x))))))
	var cyber_by := []
	for q in 3:
		if game.level_of(q, index, "cyber_defence") > 0:
			cyber_by.append(Rules.POWER_SHORT[q])
	_kv(g, "Cyber defence", ("Run by %s (protects against the other powers)" % ", ".join(PackedStringArray(cyber_by))) if not cyber_by.is_empty() else "None",
		Color("5fb27a") if not cyber_by.is_empty() else UiTheme.TEXT)
	var guards := []
	for q in 3:
		if game.level_of(q, index, "counter_info") > 0:
			guards.append(Rules.POWER_SHORT[q])
	_kv(g, "Counter-disinformation", ("Run by " + ", ".join(PackedStringArray(guards))) if not guards.is_empty() else "None",
		Color("5fb27a") if not guards.is_empty() else UiTheme.TEXT)
	if c.cable_quarters > 0:
		_kv(g, "Undersea cables", "Cut - growth -%.1f%% for %d more quarter(s)" % [c.cable_hit, c.cable_quarters], Color("e06a5a"))
	if c.cyber_theft > 0:
		_kv(g, "State-linked cyber theft", "Capability level %d - steals from rich countries hostile to it" % c.cyber_theft, Color("e8913a"))
	# v0.2.8: its own capabilities, which grow over the decade
	for track in ["drones", "cyber"]:
		var lv: int = c["cap_" + track]
		var mx: int = c["cap_%s_max" % track]
		if lv > 0 or mx > 0:
			var what := "government strength +%.2f" % (0.75 * lv) if track == "drones" else "foreign covert operations %d%% more likely to be exposed" % (10 * lv)
			_kv(g, Rules.CAPABILITY_NAMES[track], "Level %d of 3%s  -  %s" % [lv, ("  (growing, up to %d)" % mx) if mx > lv else "", what])
	var tens: Array = game.tensions_of(index)
	if not tens.is_empty():
		_kv(g, "Tensions with", ", ".join(PackedStringArray(tens.slice(0, 4).map(func(x): return "%s (%d)" % [game.countries[x[0]].name, int(x[1])]))), Color("e8913a"))
	if game.is_power(index):
		var q: int = game.power_country.find(index)
		var p: int = game.player
		if q != p:
			_kv(g, "Trade war", "You > %s: level %d   ·   %s > you: level %d" % [Rules.POWER_SHORT[q], game.level_of(p, index, "tariffs"), Rules.POWER_SHORT[q], game.level_of(q, game.power_country[p], "tariffs")])
	_kv(g, "Hedging", "Not modelled yet", UiTheme.DIM)


func _economy(c: Dictionary) -> void:
	var g := _grid()
	_kv(g, "GDP", Hud.fmt_money(c.gdp))
	_kv(g, "Per person", Hud.fmt_money(c.gdp / maxf(1.0, c.pop)))
	_kv(g, "Growth this year", "%+.1f%%" % c.growth)
	_kv(g, "Income group", c.income.replace("_", " ").capitalize())
	for p in 3:
		_kv(g, "Trade with " + Rules.POWER_SHORT[p], "%d%% of its trade%s" % [int(c.trade[p]),
			("   ·  under %s sanctions (level %d)" % [Rules.POWER_SHORT[p], game.level_of(p, index, "sanctions")]) if game.level_of(p, index, "sanctions") > 0 else ""])
	if not (c.resources as Array).is_empty():
		_kv(g, "Key resources", ", ".join(PackedStringArray((c.resources as Array).map(func(x): return str(x).replace("_", " ")))))
	if c.chokepoint != null:
		_kv(g, "Shipping chokepoint", str(c.chokepoint).replace("_", " ").capitalize())


func _actions_here(c: Dictionary) -> void:
	var any := false
	for p in 3:
		var acts: Dictionary = game.actions[p].get(index, {})
		var items := []
		for aid in acts:
			var spec: Dictionary = Rules.ACTIONS[aid]
			if p != game.player and spec.group == "shadow":
				if not game.knows(game.player, p, index, aid):
					continue
				items.append("%s%s [%s]" % [spec.name, "" if Rules.levels(aid) == 1 else " (level %d)" % acts[aid].level,
					"seen by your espionage" if game.spied(game.player, index) else "exposed"])
				continue
			items.append("%s%s" % [spec.name, "" if Rules.levels(aid) == 1 else " (level %d)" % acts[aid].level])
		if items.is_empty():
			continue
		any = true
		_section(Rules.POWER_NAMES[p] + ("  (you)" if p == game.player else ""))
		var l := UiTheme.label(" ·  ".join(PackedStringArray(items)), 24, UiTheme.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(l)
	if not any:
		_body.add_child(UiTheme.label("No great power is acting here right now.", 24, UiTheme.MUTED))
	# v0.2.5: espionage shows rivals' hidden operations and their likely next moves
	_section("Intelligence")
	if game.is_power(index) and game.power_country.find(index) == game.player:
		_body.add_child(UiTheme.label("This is your own country.", 22, UiTheme.MUTED))
	elif game.spied(game.player, index):
		var plans: Array = game.rival_plans(game.player, index)
		if plans.is_empty():
			_body.add_child(UiTheme.label("Your espionage expects no new rival moves here next quarter.", 22, UiTheme.TEXT))
		for pl in plans:
			var l2 := UiTheme.label("%s is likely to start: %s%s" % [Rules.POWER_NAMES[pl[0]], Rules.ACTIONS[pl[1]].name,
				"" if Rules.levels(pl[1]) == 1 else " (level %d)" % pl[2]], 22, Rules.POWER_COLORS[pl[0]].lightened(0.3))
			l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_body.add_child(l2)
		_body.add_child(UiTheme.label("All rival covert operations here are visible to you.", 20, UiTheme.MUTED))
	else:
		var l3 := UiTheme.label("Rivals' covert operations here are hidden unless exposed. Run espionage (Shadow > State hacking, level 1) to see them and learn rivals' plans.", 20, UiTheme.MUTED)
		l3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(l3)


static func _stab_color(s: float) -> Color:
	return Color("e06a5a") if s < 30.0 else (Color("d9c04a") if s < 55.0 else Color("8fc76a"))
