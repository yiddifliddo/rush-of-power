extends SceneTree
## Rush of Power v0.3.1 - developer tool: writes the action list, the research tree
## and the key rules to JSON, so tools/build_manual.py can print them in the manual.
## Run:  godot --headless --path game --script res://tests/dump_rules.gd -- <out.json>

const Rules = preload("res://scripts/sim/rules.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://rules.json"
	var d := {
		"power_names": Rules.POWER_NAMES, "power_short": Rules.POWER_SHORT, "par": Rules.PAR,
		"groups": Rules.GROUPS, "actions": Rules.ACTIONS, "research": Rules.RESEARCH,
		"research_layout": Rules.RESEARCH_LAYOUT, "signature_layout": Rules.SIGNATURE_LAYOUT,
		"signature_names": Rules.SIGNATURE_NAMES, "branch_names": Rules.BRANCH_NAMES,
		"profile_text": Rules.PROFILE_TEXT, "weakness_text": Rules.WEAKNESS_TEXT,
		"step_names": Rules.STEP_NAMES, "step_cost": Rules.STEP_COST, "provocative": Rules.PROVOCATIVE,
		"fund_income": Rules.FUND_INCOME, "fund_cap": Rules.FUND_CAP, "mediators": Rules.MEDIATORS,
	}
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, "  ", false))
	f.close()
	print("wrote ", out)
	quit()
