extends SceneTree
## Screenshot capture for Phase 2 acceptance (seated + top-down at
## 5 / 12 / 28 tiles). Needs a real display (or Xvfb), not --headless:
##   godot --path . --rendering-driver opengl3 --script tests/capture_phase2.gd -- <out_dir>
const CafeScene := preload("res://scenes/cafe/cafe_scene.tscn")

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var out_dir := "."
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	root.size = Vector2i(1280, 720)
	var cafe = CafeScene.instantiate()
	root.add_child(cafe)
	await process_frame
	await process_frame
	var tiles: Array = [Vector2i(6, 6)]
	for i in range(1, 28):
		tiles.append(Vector2i(i % 7, (i + 1) % 7))
	for count in [5, 12, 28]:
		cafe.show_chain(tiles.slice(0, count))
		cafe.camera_rig.set_top_down(false)
		await _settle()
		_save(out_dir.path_join("phase2-%d-seated.png" % count))
		cafe.camera_rig.set_top_down(true)
		await _settle()
		_save(out_dir.path_join("phase2-%d-top.png" % count))
	print("capture done")
	quit()

func _settle() -> void:
	# Let the camera lerp finish, then wait for a drawn frame.
	for i in 100:
		await process_frame
	await RenderingServer.frame_post_draw

func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	var err := img.save_png(path)
	print("saved ", path, " err=", err, " size=", img.get_size())
