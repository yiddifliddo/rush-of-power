extends SceneTree
## Rush of Power v0.1.0 - headless checks for the map data and map logic.
## Run:  godot --headless --path game --script res://tests/run_checks.gd

const MapData = preload("res://scripts/map_data.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if cond:
		print("  ok    ", what)
	else:
		failures += 1
		print("  FAIL  ", what)


func _initialize() -> void:
	print("Rush of Power map checks")
	var d := MapData.new()
	check(d.load_file(), "world.json loads")
	check(d.countries.size() >= 190 and d.countries.size() <= 210, "about 200 countries (%d)" % d.countries.size())
	check(d.regions.size() == 9, "nine regions")

	var bad_tri := []
	var polys := 0
	for c in d.countries:
		for p in c["polys"]:
			polys += 1
			if p.size() < 3 or Geometry2D.triangulate_polygon(p).is_empty():
				bad_tri.append("%s(%d pts)" % [c["id"], p.size()])
	check(bad_tri.is_empty(), "all %d polygons triangulate %s" % [polys, "" if bad_tri.is_empty() else str(bad_tri)])

	var outside := []
	for c in d.countries:
		if not Rect2(Vector2.ZERO, d.size).has_point(c["anchor"]):
			outside.append(c["id"])
	check(outside.is_empty(), "every label point is on the map %s" % str(outside))

	var miss := []
	for c in d.countries:
		if c["tiny"]:
			continue
		var hit := d.country_at(c["anchor"], 0.0)
		if hit != c["index"]:
			miss.append("%s->%s" % [c["id"], "sea" if hit < 0 else d.countries[hit]["id"]])
	var big: int = d.countries.size() - d.tiny.size()
	check(miss.size() <= int(big * 0.03), "label points hit their own country (%d/%d misses %s)" % [miss.size(), big, str(miss)])

	check(d.country_at(d.countries[d.index_of("LSO")]["anchor"]) == d.index_of("LSO"), "Lesotho wins over the surrounding South Africa")
	var sgp := d.index_of("SGP")
	check(d.country_at(d.countries[sgp]["anchor"] + Vector2(3, 2), 8.0) == sgp, "tiny Singapore is picked by its marker")
	check(d.country_at(Vector2(1000, 1300)) == -1, "open ocean returns no country")

	_nav(d, "USA", Vector2.UP, ["CAN"])
	_nav(d, "EGY", Vector2.LEFT, ["LBY"])
	_nav(d, "FRA", Vector2.RIGHT, ["CHE", "DEU", "ITA", "AUT", "LIE", "LUX"])
	_nav(d, "IND", Vector2.UP, ["NPL", "CHN", "BTN"])
	_nav(d, "BRA", Vector2.LEFT, ["BOL", "PER", "PRY"])
	_nav(d, "CHN", Vector2.RIGHT, ["KOR", "PRK", "JPN", "TWN"])

	var reachable := {}
	var frontier := [d.index_of("USA")]
	reachable[frontier[0]] = true
	while not frontier.is_empty():
		var i: int = frontier.pop_back()
		for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var n := d.neighbour(i, dir)
			if n >= 0 and not reachable.has(n):
				reachable[n] = true
				frontier.append(n)
	check(reachable.size() == d.countries.size(), "every country is reachable with the D-pad (%d/%d)" % [reachable.size(), d.countries.size()])

	for r in d.regions.size():
		var reg: Dictionary = d.regions[r]
		check(reg["frame"].size.x > 0 and reg["frame"].size.x < d.size.x * 0.6, "region frame sensible: %s" % reg["name"])

	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)


func _nav(d: MapData, from: String, dir: Vector2, expect: Array) -> void:
	var n := d.neighbour(d.index_of(from), dir)
	var got: String = "none" if n < 0 else d.countries[n]["id"]
	check(expect.has(got), "D-pad %s from %s -> %s" % [_dir_name(dir), from, got])


func _dir_name(v: Vector2) -> String:
	return {Vector2.LEFT: "left", Vector2.RIGHT: "right", Vector2.UP: "up", Vector2.DOWN: "down"}[v]
