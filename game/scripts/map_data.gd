extends RefCounted
## Rush of Power v0.1.0 - world map data and pure map logic.
##
## Loads data/world.json (built by tools/build_map.py) and answers the
## questions the map screen needs: which country is under a point, which
## country lies in a D-pad direction, which countries belong to a region.
## It has no nodes, so it can be unit-tested headless.

const DATA_PATH := "res://data/world.json"

var size := Vector2.ZERO
var countries: Array = []        ## Array of Dictionary, one per country
var by_id: Dictionary = {}       ## "FRA" -> index
var regions: Array = []          ## Array of {id, name, members: PackedInt32Array, bbox: Rect2}
var outline := PackedVector2Array()
var graticule: Array = []        ## Array of PackedVector2Array
var decorations: Array = []      ## Array of {name, polys}
var tiny: PackedInt32Array = PackedInt32Array()
var hit_order: PackedInt32Array = PackedInt32Array()   ## smallest area first
var draw_order: PackedInt32Array = PackedInt32Array()  ## largest area first
var source := ""
var error := ""


func load_file(path: String = DATA_PATH) -> bool:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		error = "Could not read %s" % path
		return false
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		error = "Map file %s is not valid JSON" % path
		return false
	_build(parsed)
	return true


static func _packed(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(flat.size() / 2)
	for i in out.size():
		out[i] = Vector2(flat[i * 2], flat[i * 2 + 1])
	return out


static func _rect(b: Array) -> Rect2:
	return Rect2(Vector2(b[0], b[1]), Vector2(b[2] - b[0], b[3] - b[1]))


func _build(d: Dictionary) -> void:
	size = Vector2(d["size"][0], d["size"][1])
	source = d.get("source", "")
	outline = _packed(d["outline"])
	for line in d["graticule"]:
		graticule.append(_packed(line))
	for deco in d.get("decorations", []):
		var polys: Array = []
		for p in deco["polys"]:
			polys.append(_packed(p))
		decorations.append({"name": deco["name"], "polys": polys})

	var region_index := {}
	for r in d["regions"]:
		region_index[r["id"]] = regions.size()
		regions.append({"id": r["id"], "name": r["name"], "members": PackedInt32Array(), "bbox": Rect2()})

	for raw in d["countries"]:
		var c: Dictionary = raw.duplicate()
		var polys: Array = []
		var closed: Array = []
		for p in raw["polys"]:
			var ring := _packed(p)
			polys.append(ring)
			var loop := ring.duplicate()
			loop.append(ring[0])
			closed.append(loop)
		c["polys"] = polys
		c["closed"] = closed
		c["anchor"] = Vector2(raw["label"][0], raw["label"][1])
		c["bbox"] = _rect(raw["bbox"])
		c["home_bbox"] = _rect(raw["home_bbox"])
		c["index"] = countries.size()
		by_id[c["id"]] = countries.size()
		countries.append(c)
		if c["tiny"]:
			tiny.append(c["index"])
		var ri: int = region_index.get(c["region"], -1)
		if ri >= 0:
			var reg: Dictionary = regions[ri]
			var members: PackedInt32Array = reg["members"]
			members.append(c["index"])
			reg["members"] = members
			var box: Rect2 = c["home_bbox"]
			reg["bbox"] = box if members.size() == 1 else (reg["bbox"] as Rect2).merge(box)
			c["region_index"] = ri
			c["region_name"] = reg["name"]

	var idx: Array = range(countries.size())
	idx.sort_custom(func(a, b): return countries[a]["area"] < countries[b]["area"])
	hit_order = PackedInt32Array(idx)
	idx.reverse()
	draw_order = PackedInt32Array(idx)

	# Camera frame for each region: the members' home areas, ignoring any that
	# sit on the far side of the date line from the region's lead country
	# (otherwise Oceania would stretch across the whole map).
	for r in regions.size():
		var reg: Dictionary = regions[r]
		var lead := region_lead(r)
		var frame := Rect2()
		var first := true
		for i in reg["members"]:
			var c: Dictionary = countries[i]
			if lead >= 0 and absf(c["anchor"].x - countries[lead]["anchor"].x) > size.x * 0.45:
				continue
			frame = c["home_bbox"] if first else frame.merge(c["home_bbox"])
			first = false
		reg["frame"] = frame


## Index of the country at a map position, or -1 for open sea.
## marker_radius is in map units: tiny countries are hit within that distance.
func country_at(point: Vector2, marker_radius: float = 0.0) -> int:
	if marker_radius > 0.0:
		var best := -1
		var best_d := marker_radius
		for i in tiny:
			var dist: float = point.distance_to(countries[i]["anchor"])
			if dist <= best_d:
				best_d = dist
				best = i
		if best != -1:
			return best
	for i in hit_order:
		var c: Dictionary = countries[i]
		if not (c["bbox"] as Rect2).has_point(point):
			continue
		for poly in c["polys"]:
			if Geometry2D.is_point_in_polygon(point, poly):
				return i
	return -1


## The best country to jump to from `from_index` when the player presses a
## direction. Looks inside a cone around the direction and prefers countries
## that are close and well lined up. Returns -1 if nothing lies that way.
func neighbour(from_index: int, direction: Vector2) -> int:
	var origin: Vector2 = countries[from_index]["anchor"]
	var dir := direction.normalized()
	var best := -1
	var best_score := INF
	for i in countries.size():
		if i == from_index:
			continue
		var v: Vector2 = countries[i]["anchor"] - origin
		var along := v.dot(dir)
		if along <= 0.5:
			continue
		var across := absf(v.cross(dir))
		if across > along * 2.0:
			continue
		var score := along + across * 2.5
		if score < best_score:
			best_score = score
			best = i
	return best


## The country whose anchor is closest to a map position.
func nearest(point: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in countries.size():
		var dist: float = point.distance_squared_to(countries[i]["anchor"])
		if dist < best_d:
			best_d = dist
			best = i
	return best


## The member of a region with the largest economy (used when jumping regions).
func region_lead(region: int) -> int:
	var best := -1
	var best_gdp := -1
	for i in regions[region]["members"]:
		var gdp: int = countries[i]["gdp_musd"]
		if gdp > best_gdp:
			best_gdp = gdp
			best = i
	return best


func index_of(id: String) -> int:
	return by_id.get(id, -1)
