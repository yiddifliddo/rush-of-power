extends "res://scripts/ui/overlay.gd"
## Rush of Power v0.3.1 - How to play: eight short pages (LB/RB), from the title
## screen and the menu. The full manual ships with the game as a PDF.

const PAGES := [
	["The goal", [
		"You lead the United States, China or Russia from 1 January 2026 to the end of 2035: forty quarterly turns.",
		"Win influence over the world's countries. Your score is your **Standing**: every country's strategic weight multiplied by how much it likes you. Hostile countries count against you.",
		"At the end, the power that gained the most Standing **measured against its par** wins. The pars (US +6, China +29, Russia -3) are what the computer typically gains, so every power can win.",
		"Avoid a nuclear war. If one starts, the game ends at once and **nobody wins**.",
	]],
	["The map", [
		"**D-pad** hops between countries, the **left stick** moves a free cursor, the **right stick** pans, **LT / RT** zoom, **LB / RB** jump between regions, **X** shows the whole world.",
		"**A** opens a country's **dossier**: its leaders, stability, conflict, economy and how it feels about each power, with the reasons why.",
		"**Y** changes the map view: your alignment, spheres of influence, stability, conflict, regions, population, economy, wealth.",
		"**Select** opens Diplomacy (you against each rival). **Start** opens the menu: End quarter, Diplomacy, Advisory board, Research, Last briefing, How to play.",
	]],
	["Your turn", [
		"In a dossier choose **Act here** to open the action wheel. **LB / RB** pick a group (Economic, Security, Diplomatic, Shadow), the **D-pad** an action and its level. The forecast shows what will happen before you confirm.",
		"Actions keep running, and cost **Influence (IP)** every quarter, until you stop them. Grey-zone operations are paid from your **covert fund** instead.",
		"Stuck? Choose **Ask the advisors** in a dossier, or **Advisory board** in the menu. A on a suggestion makes that move.",
		"When you're done, press **Start > End quarter**. Rivals move, relationships shift, and economies, unrest, coups, revolutions and elections play out. The **briefing** tells you what happened and why.",
	]],
	["How countries feel", [
		"Each country has a relationship with each power, from Hostile to Close ally. It drifts towards a natural level set by trade, neighbours, politics and treaties, and every action pushes it.",
		"**Trust** is quick to lose and slow to rebuild. Sanctions and arming rebels can turn a country hostile within a year; winning it back takes years.",
		"Pressing a country pushes it towards your rivals. Poor countries value aid most. Treaties raise a country's natural level of friendship.",
		"**Play to your strengths:** US: cyber, arming rebels, alliances. China: trade wars, loans and resource deals, cyber espionage. Russia: information and fake news, contractors and arms, cable sabotage. Strengths cost 25% less and work 50% better.",
	]],
	["The shadow war", [
		"**Covert actions** can be exposed, which costs you goodwill and Standing. About a third of grey-zone exposures blame someone else; a **false flag** lets you choose who.",
		"**Information war:** a hidden information campaign nudges a country towards you; **fake news** hits rivals harder but is exposed twice as often; **counter-disinformation** halves rivals' campaigns in a friendly country.",
		"Rivals' Shadow moves are **hidden** until exposed, or until you run **espionage** in that country, which also shows their likely next moves.",
		"**Warning signs** (\"Signs of a disinformation campaign in ...\") often appear before anyone is named. The computer powers retaliate against your exposed campaigns.",
	]],
	["Research", [
		"Your economy earns **research points** every quarter. **Start > Research** opens a skill tree: Economic, Security, Diplomatic and Shadow, three tiers each.",
		"Nodes unlock new actions (export controls, regime protection, mediation) or make existing ones cheaper, stronger or harder to trace. If you can't afford a node yet it becomes your target and unlocks by itself.",
		"Each power has a fifth **signature branch** with three heavy hitters only it can use: US swap lines, a Cyber Command strike, a Five Eyes surge; China's rare-earth ban, port deal, digital yuan bloc; Russia's energy cut-off, shadow fleet, expeditionary corps.",
		"Signature moves cost Influence once, then **recharge** for 6-12 quarters, so timing matters.",
	]],
	["Standoffs", [
		"Provocative moves (troops, arms, cyber strikes, rare-earth bans, treaties, sanctions and more) can make a rival that cares about the country **object**. You can also **challenge** a rival's new move from the dossier, one a quarter.",
		"The ladder: **1 Quiet word, 2 Public objection, 3 Sanctions threat, 4 Forces on alert, 5 Strategic alert, 6 War.** Backing down costs 0, 25, 50, 75 or 100% of the Standing at risk, and once it's public the world tilts towards the winner.",
		"The computer can't read your mind: it judges you by your stake and your **credibility**. It may call your bluff at Forces on alert, but it never chooses war. From Sanctions threat a mediator may offer a way out.",
		"At a **strategic alert** each exchange risks an accident that starts a war. **World Tension** (top bar) raises that risk, and makes coups more likely.",
	]],
	["Winning", [
		"The final results rank the three powers by Standing gained since 2026, minus each power's par. As Russia, which usually loses a little, you win by losing less.",
		"Build ties before you need them: a treaty makes your threats believable. Pick standoffs where you care more than your rival. Back down early when you're outmatched; a quiet word costs nothing.",
		"Keep World Tension low if you play near the brink. Mediation is a face-saving exit.",
		"The full manual (RushOfPower-Manual.pdf) is in the game's folder: .data/RushOfPower on Batocera.",
	]],
]

var page := 0
var _tabs: HBoxContainer
var _title: Label
var _body: VBoxContainer
var _scroll: ScrollContainer
var _close: Button


func setup(ui_theme: Theme) -> void:
	init_overlay(ui_theme, 0.86)
	var panel := make_panel(150, 70, 150, 70)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	v.add_child(head)
	var t := UiTheme.label("How to play", 44, Color.WHITE)
	t.add_theme_font_override("font", UiTheme.heavy_font(0.8))
	head.add_child(t)
	_tabs = HBoxContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_tabs)
	_title = UiTheme.label("", 34, UiTheme.ACCENT)
	v.add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 18)
	_scroll.add_child(_body)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 26)
	v.add_child(foot)
	_close = Button.new()
	_close.text = "Back"
	_close.custom_minimum_size = Vector2(240, 62)
	_close.pressed.connect(on_back)
	foot.add_child(_close)
	foot.add_child(UiTheme.hint("LB RB", "Page"))
	foot.add_child(UiTheme.hint("D-pad", "Page / scroll"))
	foot.add_child(UiTheme.hint("B", "Back"))


func show_page(n: int = 0) -> void:
	page = clampi(n, 0, PAGES.size() - 1)
	refresh()
	open()


func refresh() -> void:
	clear(_tabs)
	var nums := []
	for k in PAGES.size():
		nums.append(str(k + 1))
	_tabs.add_child(tabs_row(nums, page))
	_title.text = "%d / %d   %s" % [page + 1, PAGES.size(), PAGES[page][0]]
	clear(_body)
	for para in PAGES[page][1]:
		var r := RichTextLabel.new()
		r.bbcode_enabled = true
		r.fit_content = true
		r.scroll_active = false
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.add_theme_font_size_override("normal_font_size", 28)
		r.add_theme_font_size_override("bold_font_size", 28)
		r.add_theme_color_override("default_color", UiTheme.TEXT)
		r.text = "[color=#ffc857]·[/color]  " + _bold(para)
		_body.add_child(r)
	_scroll.scroll_vertical = 0


## **text** -> bold.
static func _bold(s: String) -> String:
	var out := ""
	var parts := s.split("**")
	for k in parts.size():
		out += ("[b]%s[/b]" % parts[k]) if k % 2 == 1 else parts[k]
	return out


func focus_default() -> void:
	_close.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var step := 0
	if event.is_action_pressed("tab_next") or event.is_action_pressed("ui_right"):
		step = 1
	elif event.is_action_pressed("tab_prev") or event.is_action_pressed("ui_left"):
		step = -1
	elif event.is_action_pressed("ui_down"):
		_scroll.scroll_vertical += 80
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		_scroll.scroll_vertical -= 80
		get_viewport().set_input_as_handled()
	if step != 0:
		page = (page + step + PAGES.size()) % PAGES.size()
		refresh()
		get_viewport().set_input_as_handled()
