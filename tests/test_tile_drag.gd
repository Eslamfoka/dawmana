extends SceneTree
## Drag behaviour test (needs a viewport camera; run headless is fine):
##   godot --headless --path . --script tests/test_tile_drag.gd
## Press on the tile, move the pointer far away, release outside the
## tile: the tile must follow and stay where dropped.
const TileScript := preload("res://scripts/cafe/domino_tile_3d.gd")

var failures := 0
var ended_pos := Vector3.INF

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("FAIL: ", msg)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 3.0, 3.5)
	root.add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.current = true
	var tile = TileScript.new()
	tile.setup(6, 3)
	root.add_child(tile)
	await process_frame
	await process_frame
	tile.tile_drag_ended.connect(func(_t, pos): ended_pos = pos)
	var start: Vector3 = tile.global_position
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(640, 360)
	tile._on_input_event(camera, press, start, Vector3.UP, 0)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(980, 300)
	tile._input(motion)
	check(tile.global_position.distance_to(start) > 0.3,
		"tile follows pointer, moved to %s" % tile.global_position)
	check(tile.global_position.y > start.y, "tile lifts while dragging")
	var dropped: Vector3 = tile.global_position
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = Vector2(980, 300)  # outside the tile
	tile._input(release)
	check(ended_pos != Vector3.INF, "tile_drag_ended fired on outside release")
	check(absf(tile.global_position.x - dropped.x) < 0.001
		and absf(tile.global_position.z - dropped.z) < 0.001,
		"tile stays where dropped, not returned to start")
	check(absf(tile.global_position.y - start.y) < 0.001, "tile rests back on table")
	if failures == 0:
		print("Phase2 drag test OK: follows pointer, outside release, stays dropped")
	else:
		printerr("Phase2 drag test FAILED: ", failures)
	quit(1 if failures > 0 else 0)
