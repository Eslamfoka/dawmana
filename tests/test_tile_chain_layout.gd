extends SceneTree
## Headless acceptance test for Phase 2 layout:
##   godot --headless --path . --script tests/test_tile_chain_layout.gd
## For every chain length 1..28 and several tile patterns it checks:
## rotation rule, zero overlaps, tiles above the table surface and
## (after the scene's XZ fit scale) inside the table, bounds include
## tile size, and placed tiles do not move when the chain grows.
const Layout := preload("res://scripts/cafe/tile_chain_layout.gd")

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("FAIL: ", msg)

func _init() -> void:
	var patterns := {
		"opening-double": _pattern_opening_double(),
		"all-normal": _pattern_all_normal(),
		"double-every-3": _pattern_double_every(3),
		"all-double": _pattern_double_every(1),
	}
	for name in patterns:
		var all_tiles: Array = patterns[name]
		for n in range(1, 29):
			_check_chain(all_tiles.slice(0, n), -1, "%s n=%d" % [name, n])
			# Balanced growth: opening in the middle, both ends grow.
			_check_chain(all_tiles.slice(0, n), n / 2, "%s balanced n=%d" % [name, n])
	_check_stability()
	_check_rotation_rule()
	var tiles28: Array = patterns["opening-double"]
	var fit28: float = Layout.fit_scale(Layout.layout(tiles28))
	print("fit scale at 28 (opening-double, one-sided): ", snappedf(fit28, 0.001),
		" -> scaled tile length ", snappedf(0.60 * fit28, 0.001))
	if failures == 0:
		print("Phase2 layout test OK: lengths 1..28, no overlaps, rotations, bounds, stability")
	else:
		printerr("Phase2 layout test FAILED: ", failures, " checks")
	quit(1 if failures > 0 else 0)

func _pattern_opening_double() -> Array:
	var tiles: Array = [Vector2i(6, 6)]
	for i in range(1, 28):
		tiles.append(Vector2i(i % 7, (i + 1) % 7))
	return tiles

func _pattern_all_normal() -> Array:
	var tiles: Array = []
	for i in 28:
		tiles.append(Vector2i(i % 7, (i + 1) % 7))
	return tiles

func _pattern_double_every(step: int) -> Array:
	var tiles: Array = []
	for i in 28:
		if i % step == 0:
			tiles.append(Vector2i(i % 7, i % 7))
		else:
			tiles.append(Vector2i(i % 7, (i + 1) % 7))
	return tiles

func _check_chain(tiles: Array, opening_index: int, label: String) -> void:
	var tr: Array = Layout.layout(tiles, 0.0, opening_index)
	check(tr.size() == tiles.size(), label + ": all tiles placed")
	var rects: Array = []
	for i in tr.size():
		var p: Vector3 = tr[i]["position"]
		check(absf(p.y) < 0.0001, label + ": local Y is 0 (table height on ChainRoot)")
		var half: Vector2 = Layout.half_extents(tr[i]["is_double"])
		rects.append(Rect2(Vector2(p.x, p.z) - half, half * 2.0))
	# No overlaps (AABB, tiny epsilon for float noise).
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			var inter: Rect2 = rects[i].intersection(rects[j])
			check(inter.size.x <= 0.0001 or inter.size.y <= 0.0001,
				"%s: tiles %d and %d overlap %s" % [label, i, j, inter])
	# Bounds include tile size and, after fit scale, sit inside table.
	var b: Rect2 = Layout.bounds(tr)
	for r in rects:
		check(b.grow(0.0001).encloses(r), label + ": bounds enclose every tile rect")
	var fit: float = Layout.fit_scale(tr)
	check(fit > 0.5, "%s: fit scale %.3f keeps tiles readable" % [label, fit])
	check(b.size.x * fit <= 2.0 * Layout.TABLE_HALF_X + 0.0001, label + ": scaled width inside table")
	check(b.size.y * fit <= 2.0 * Layout.TABLE_HALF_Z + 0.0001, label + ": scaled depth inside table")
	# Edge check: no tile centre placement crosses the playable width.
	for r in rects:
		check(r.position.x >= -Layout.TABLE_HALF_X - 0.0001
			and r.end.x <= Layout.TABLE_HALF_X + 0.0001,
			label + ": tile within table width before scaling")

func _check_rotation_rule() -> void:
	# Normal: PI/2 when dir positive, -PI/2 when negative. Double: 0.
	var tiles: Array = [Vector2i(6, 6), Vector2i(6, 1), Vector2i(1, 2), Vector2i(2, 3),
		Vector2i(3, 4), Vector2i(4, 5), Vector2i(5, 0), Vector2i(0, 1), Vector2i(1, 3)]
	var tr: Array = Layout.layout(tiles)
	check(absf(tr[0]["rotation_y"]) < 0.0001, "double rotation is 0")
	check(absf(tr[1]["rotation_y"] - PI / 2.0) < 0.0001, "normal dir+ rotation PI/2")
	var saw_negative := false
	for t in tr:
		if not t["is_double"] and absf(t["rotation_y"] + PI / 2.0) < 0.0001:
			saw_negative = true
	check(saw_negative, "after bend, normal dir- rotation -PI/2")
	# Left arm: tiles before opening grow left with -PI/2.
	var left_tiles: Array = [Vector2i(1, 2), Vector2i(2, 6), Vector2i(6, 6), Vector2i(6, 3)]
	var ltr: Array = Layout.layout(left_tiles, 0.0, 2)
	check(absf(ltr[1]["rotation_y"] + PI / 2.0) < 0.0001, "left-arm normal rotation -PI/2")
	check(ltr[1]["position"].x < 0.0 and ltr[3]["position"].x > 0.0, "arms grow both ways")

func _check_stability() -> void:
	# Growing the right end must not move placed tiles (layout space).
	var tiles := _pattern_opening_double()
	var prev: Array = Layout.layout(tiles.slice(0, 10))
	for n in range(11, 29):
		var cur: Array = Layout.layout(tiles.slice(0, n))
		for i in prev.size():
			check(cur[i]["position"].is_equal_approx(prev[i]["position"])
				and absf(cur[i]["rotation_y"] - prev[i]["rotation_y"]) < 0.0001,
				"right growth to %d moved tile %d" % [n, i])
		prev = cur
	# Growing the left end (opening index shifts) must not move them.
	var base: Array = [Vector2i(6, 6), Vector2i(6, 1), Vector2i(1, 2)]
	var before: Array = Layout.layout(base, 0.0, 0)
	var grown: Array = [Vector2i(3, 6)] + base
	var after: Array = Layout.layout(grown, 0.0, 1)
	for i in base.size():
		check(after[i + 1]["position"].is_equal_approx(before[i]["position"]),
			"left growth moved tile %d" % i)
