extends "res://scripts/ui/overlay.gd"
## Rush of Power v0.2.9 - the Research screen: a skill tree with four branches
## (Economic, Security, Diplomatic, Shadow), three tiers each. D-pad picks a node,
## A researches it (now if you have the points, otherwise it becomes your target).

signal changed

const BRANCH_COLORS := {"economic": Color("9be0b5"), "security": Color("ffb38a"), "diplomatic": Color("9cc4ff"), "shadow": Color("c9a6ff")}
const TIER_NAMES := ["", "Tier 1", "Tier 2", "Tier 3"]

var _title: Label
var _points: Label
var _cols: HBoxContainer
var _detail: VBoxContainer
var _status: Label
var _buttons := {}
var _focus_node := ""


func setup(ui_theme: Theme) -> void:
	init_overlay(ui_theme, 0.84)
	var panel := make_panel(70, 60, 70, 60)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	_title = UiTheme.label("", 42, Color.WHITE)
	_title.add_theme_font_override("font", UiTheme.heavy_font(0.8))
	v.add_child(_title)
	_points = UiTheme.label("", 24, UiTheme.TEXT)
	v.add_child(_points)
	_cols = HBoxContainer.new()
	_cols.add_theme_constant_override("separation", 18)
	v.add_child(_cols)
	v.add_child(HSeparator.new())
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 6)
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_detail)
	_status = UiTheme.label("", 22, UiTheme.MUTED)
	v.add_child(_status)
	var hints := HBoxContainer.new()
	hints.add_theme_constant_override("separation", 26)
	hints.add_child(UiTheme.hint("D-pad", "Choose"))
	hints.add_child(UiTheme.hint("A", "Research"))
	hints.add_child(UiTheme.hint("B", "Back"))
	hints.add_child(UiTheme.label("     Strength-linked and signature nodes cost 25% less. Signature moves recharge after use.", 20, UiTheme.DIM))
	v.add_child(hints)


func show_tree() -> void:
	_status.text = ""
	refresh()
	open()


func refresh() -> void:
	var p: int = game.player
	_title.text = "Research  ·  " + game.date_text()
	var target: String = game.research_target[p]
	var tline := ""
	if target != "":
		tline = "   ·   Saving up for: %s (%d more needed)" % [Rules.RESEARCH[target].name, maxi(0, game.research_cost(p, target) - game.rp[p])]
	var rivals := []
	for q in 3:
		if q != p:
			rivals.append("%s %d" % [Rules.POWER_SHORT[q], game.researched[q].size()])
	_points.text = "Research points: %d  (+%d a quarter)%s   ·   Nodes researched: you %d, %s" % [game.rp[p], game.research_income(p), tline,
		game.researched[p].size(), ", ".join(PackedStringArray(rivals))]
	clear(_cols)
	_buttons.clear()
	for branch in Rules.RESEARCH_BRANCHES + ["signature"]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 10)
		_cols.add_child(col)
		var colour: Color = Rules.POWER_COLORS[p].lightened(0.35) if branch == "signature" else BRANCH_COLORS[branch]
		var head := UiTheme.label(Rules.SIGNATURE_NAMES[p] if branch == "signature" else Rules.BRANCH_NAMES[branch], 30, colour)
		head.add_theme_font_override("font", UiTheme.heavy_font(0.7))
		col.add_child(head)
		for node in (Rules.SIGNATURE_LAYOUT[p] if branch == "signature" else Rules.RESEARCH_LAYOUT[branch]):
			var n: Dictionary = Rules.RESEARCH[node]
			var b := Button.new()
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(0, 96)
			b.add_theme_font_size_override("font_size", 22)
			var state := _state(p, node)
			b.text = "%s\n%s  ·  %s" % [n.name, TIER_NAMES[n.tier], state]
			if game.has_tech(p, node):
				var sb := UiTheme.box(Color(colour, 0.22), colour, 3, 10, 12)
				b.add_theme_stylebox_override("normal", sb)
			elif game.can_research(p, node) != "":
				b.modulate = Color(1, 1, 1, 0.55)
			if node == target:
				b.add_theme_color_override("font_color", UiTheme.ACCENT)
			b.focus_entered.connect(_show.bind(node))
			b.pressed.connect(_do.bind(node))
			col.add_child(b)
			_buttons[node] = b


func _state(p: int, node: String) -> String:
	if game.has_tech(p, node):
		return "Researched"
	var why: String = game.can_research(p, node)
	if why != "":
		return "Locked"
	var cost: int = game.research_cost(p, node)
	if game.rp[p] >= cost:
		return "%d points - ready" % cost
	return "%d points" % cost


func _show(node: String) -> void:
	_focus_node = node
	clear(_detail)
	var p: int = game.player
	var n: Dictionary = Rules.RESEARCH[node]
	var bname: String = Rules.SIGNATURE_NAMES[p] + " (signature)" if n.branch == "signature" else Rules.BRANCH_NAMES[n.branch]
	var t := UiTheme.label("%s  -  %s branch, %s" % [n.name, bname, TIER_NAMES[n.tier].to_lower()], 28, Color.WHITE)
	_detail.add_child(t)
	var d := UiTheme.label(n.desc, 23, UiTheme.TEXT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(d)
	for aid in Rules.ACTIONS:
		if Rules.ACTIONS[aid].get("requires", "") == node:
			var u := UiTheme.label("New action: %s. %s" % [Rules.ACTIONS[aid].name, Rules.ACTIONS[aid].desc], 21, UiTheme.MUTED)
			u.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail.add_child(u)
	var line := ""
	if game.has_tech(p, node):
		line = "Researched in %s." % game.date_text(game.researched[p][node])
	else:
		var why: String = game.can_research(p, node)
		var cost: int = game.research_cost(p, node)
		line = why if why != "" else "Costs %d research points%s. You have %d." % [cost,
			(" (25% off: your signature branch)" if n.has("owner") else " (25% off: linked to your strengths)") if cost < int(n.cost) else "", game.rp[p]]
	_detail.add_child(UiTheme.label(line, 22, UiTheme.ACCENT))


func _do(node: String) -> void:
	var p: int = game.player
	var why: String = game.research(p, node)
	if why == "":
		_status.text = "Researched: %s." % Rules.RESEARCH[node].name
		_status.add_theme_color_override("font_color", Color("5fb27a"))
	else:
		_status.text = why
		_status.add_theme_color_override("font_color", UiTheme.ACCENT if why.begins_with("Saving up") else Color("e06a5a"))
	changed.emit()
	refresh()
	if _buttons.has(node):
		(_buttons[node] as Button).grab_focus.call_deferred()


func focus_default() -> void:
	var node := _focus_node if _buttons.has(_focus_node) else "supply_chains"
	if _buttons.has(node):
		(_buttons[node] as Button).grab_focus.call_deferred()
		_show(node)
