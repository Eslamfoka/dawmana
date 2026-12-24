class_name TileChainLayout
extends RefCounted
## Pure layout math for the domino chain on the cafe table (Phase 2).
## No scene dependency: Phase 1 engine passes tile values, this returns
## transforms. The chain bends (serpentine rows) so a long chain stays
## on the table.
##
## Tile geometry (domino_tile_3d.gd SIZE = 0.30 x 0.07 x 0.60): the long
## side lies on local Z. The chain runs along X, so:
##   normal tile, dir > 0 -> rotation_y =  PI/2 (long side along +X)
##   normal tile, dir < 0 -> rotation_y = -PI/2 (long side along -X)
##   double               -> rotation_y =  0    (crosswise, long side on Z)
## Hence a normal tile occupies 0.60 on X and 0.30 on Z, a double
## occupies 0.30 on X and 0.60 on Z. Every step and every bounds/edge
## check below uses those real extents, never just the tile centre.

const TILE_W := 0.30   # short side (metres in scene units)
const TILE_L := 0.60   # long side
const GAP := 0.035
# Row spacing is computed from the deepest tile in each row (see
# _assign_row_z): two rows of doubles need 0.30 + 0.30 + GAP = 0.635
# between centres, two normal rows only 0.335. ROW_GAP is the upper
# bound of that spacing; the old fixed 0.42 overlapped double rows.
const ROW_GAP := 0.68
const TABLE_HALF_X := 1.88  # table is 3.9 wide: 0.07 margin each side
const TABLE_HALF_Z := 1.08  # table is 2.3 deep: 0.07 margin each side

# Half extents on (X, Z) for a tile in chain orientation.
static func half_extents(is_double: bool) -> Vector2:
	if is_double:
		return Vector2(TILE_W / 2.0, TILE_L / 2.0)
	return Vector2(TILE_L / 2.0, TILE_W / 2.0)

# tiles: Array of Vector2i (a, b) in chain order, left end first.
# opening_index: index of the opening tile inside `tiles`. Tiles after
# it grow to the right, tiles before it grow to the left, so Phase 1
# can add to either end without relaying out the tiles already placed
# (their layout positions do not change). Default -1 = opening tile
# first, whole chain grows to the right (previous behaviour).
# Returns Array of Dictionary {position: Vector3, rotation_y: float,
# is_double: bool}, same order as `tiles`. Y is `table_y` for every
# tile; the scene puts the table height on ChainRoot and passes 0.
static func layout(tiles: Array, table_y: float = 0.0, opening_index: int = -1) -> Array:
	var out: Array = []
	out.resize(tiles.size())
	if tiles.is_empty():
		return out
	var opening := opening_index
	if opening < 0:
		opening = 0
	opening = clampi(opening, 0, tiles.size() - 1)
	var opening_double: bool = tiles[opening].x == tiles[opening].y
	out[opening] = _entry(0.0, 0.0, table_y, 1.0, opening_double)
	# Right arm bends towards +Z, left arm towards -Z, so the two arms
	# can never collide with each other. The opening row is shared, so
	# its depth (deepest tile on either side) feeds both arms' spacing.
	var right := _place_arm(tiles, opening, 1)
	var left := _place_arm(tiles, opening, -1)
	var row0_half_depth := half_extents(opening_double).y
	for placed in [right, left]:
		for entry in placed:
			if entry["row"] == 0:
				row0_half_depth = maxf(row0_half_depth, half_extents(entry["is_double"]).y)
	_finish_arm(right, out, 1, table_y, row0_half_depth)
	_finish_arm(left, out, -1, table_y, row0_half_depth)
	return out

static func _entry(x: float, z: float, y: float, dir: float, is_double: bool) -> Dictionary:
	var rot := 0.0
	if not is_double:
		rot = PI / 2.0 if dir > 0.0 else -PI / 2.0
	return {"position": Vector3(x, y, z), "rotation_y": rot, "is_double": is_double}

# Place one arm. side = +1: indices opening+1..end, starts dir=+1.
# side = -1: indices opening-1..0, starts dir=-1. Rows are numbered
# 0,1,2... away from the opening row; Z is assigned in a second pass
# once each row's deepest tile is known.
static func _place_arm(tiles: Array, opening: int, side: int) -> Array:
	var placed: Array = []  # {index, x, dir, row, is_double}
	var x := 0.0
	var dir := float(side)
	var row := 0
	var opening_double: bool = tiles[opening].x == tiles[opening].y
	var prev_half_x := half_extents(opening_double).x
	var i := opening + side
	while i >= 0 and i < tiles.size():
		var v: Vector2i = tiles[i]
		var is_double := v.x == v.y
		var half := half_extents(is_double)
		# Step = half of previous tile + half of this tile + GAP.
		var next_x := x + dir * (prev_half_x + half.x + GAP)
		if absf(next_x) + half.x > TABLE_HALF_X:
			# Bend at the table edge (edge check uses tile size, not
			# just its centre): new row, direction reverses, tile sits
			# aligned with the last tile of the previous row.
			row += 1
			dir = -dir
			next_x = clampf(x, -TABLE_HALF_X + half.x, TABLE_HALF_X - half.x)
		x = next_x
		placed.append({"index": i, "x": x, "dir": dir, "row": row, "is_double": is_double})
		prev_half_x = half.x
		i += side
	return placed

static func _finish_arm(placed: Array, out: Array, side: int, table_y: float, row0_half_depth: float) -> void:
	var row_z := _assign_row_z(placed, row0_half_depth)
	for p in placed:
		out[p["index"]] = _entry(p["x"], float(side) * row_z[p["row"]], table_y, p["dir"], p["is_double"])

# Centre Z of each row (distance from opening row, always >= 0).
# Spacing between two rows = half depth of deepest tile in each row
# + GAP, so doubles (0.60 deep) never overlap the neighbouring row
# while normal rows stay compact enough for 28 tiles on the table.
static func _assign_row_z(placed: Array, row0_half_depth: float) -> Dictionary:
	var row_half_depth := {0: row0_half_depth}
	var max_row := 0
	for p in placed:
		var r: int = p["row"]
		max_row = maxi(max_row, r)
		var hd := half_extents(p["is_double"]).y
		row_half_depth[r] = maxf(float(row_half_depth.get(r, 0.0)), hd)
	var row_z := {0: 0.0}
	for r in range(1, max_row + 1):
		var spacing: float = float(row_half_depth[r - 1]) + float(row_half_depth[r]) + GAP
		row_z[r] = float(row_z[r - 1]) + minf(spacing, ROW_GAP)
	return row_z

# Bounds including each tile's real size, not just centres.
static func bounds(transforms: Array) -> Rect2:
	var r := Rect2()
	var first := true
	for tr in transforms:
		var p: Vector3 = tr["position"]
		var half := half_extents(tr["is_double"])
		var tile_rect := Rect2(Vector2(p.x, p.z) - half, half * 2.0)
		if first:
			r = tile_rect
			first = false
		else:
			r = r.merge(tile_rect)
	return r

# Uniform XZ scale that keeps the whole chain inside the playable
# table area. 1.0 when it already fits. The scene applies this to
# ChainRoot.scale.x/z only (never Y) and centres the scaled bounds.
static func fit_scale(transforms: Array) -> float:
	if transforms.is_empty():
		return 1.0
	var b := bounds(transforms)
	return minf(1.0, minf(2.0 * TABLE_HALF_X / maxf(b.size.x, 0.01),
			2.0 * TABLE_HALF_Z / maxf(b.size.y, 0.01)))
