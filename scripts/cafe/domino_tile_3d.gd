class_name DominoTile3D
extends Node3D
## Procedural domino tile: ivory body, divider groove, recessed pips.
## Click / drag interaction via Area3D; emits signals for Phase 1/3 to use.
## No imported meshes or textures, so it runs on weak phones.

signal tile_clicked(tile: Node3D)
signal tile_drag_started(tile: Node3D)
signal tile_drag_ended(tile: Node3D, world_pos: Vector3)

const SIZE := Vector3(0.30, 0.07, 0.60)

var value_a := 0
var value_b := 0
var playable := false
var _body: MeshInstance3D
var _mat: StandardMaterial3D
var _dragging := false
var _drag_rest_y := 0.0
var _drag_offset := Vector3.ZERO  # tile pos minus pointer point on table plane

func setup(a: int, b: int) -> void:
	value_a = a
	value_b = b
	_build()

func set_playable(value: bool) -> void:
	playable = value
	if _mat:
		_mat.emission_enabled = value
		_mat.emission = Color(1.0, 0.78, 0.25)
		_mat.emission_energy_multiplier = 0.35 if value else 0.0

func _build() -> void:
	for c in get_children():
		c.queue_free()
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.96, 0.93, 0.85)
	_mat.roughness = 0.55
	_body = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = SIZE
	box.material = _mat
	_body.mesh = box
	add_child(_body)
	# Divider groove across the middle.
	var groove := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(SIZE.x * 0.82, 0.012, 0.018)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.25, 0.20, 0.16)
	gbox.material = gmat
	groove.mesh = gbox
	groove.position.y = SIZE.y / 2.0 + 0.002
	add_child(groove)
	_add_pips(value_a, -SIZE.z / 4.0)
	_add_pips(value_b, SIZE.z / 4.0)
	var area := Area3D.new()
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = SIZE + Vector3(0.04, 0.06, 0.04)
	shape.shape = col
	area.add_child(shape)
	area.input_event.connect(_on_input_event)
	add_child(area)

func _add_pips(value: int, z_centre: float) -> void:
	var pip_mat := StandardMaterial3D.new()
	pip_mat.albedo_color = Color(0.12, 0.10, 0.10)
	pip_mat.roughness = 0.4
	var offsets := _pip_offsets(value)
	for o in offsets:
		var pip := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.032
		cyl.bottom_radius = 0.032
		cyl.height = 0.014
		cyl.radial_segments = 12
		cyl.material = pip_mat
		pip.mesh = cyl
		pip.position = Vector3(o.x, SIZE.y / 2.0 + 0.004, z_centre + o.y)
		add_child(pip)

static func _pip_offsets(value: int) -> Array:
	var d := 0.085
	match value:
		0: return []
		1: return [Vector2.ZERO]
		2: return [Vector2(-d, -d), Vector2(d, d)]
		3: return [Vector2(-d, -d), Vector2.ZERO, Vector2(d, d)]
		4: return [Vector2(-d, -d), Vector2(d, -d), Vector2(-d, d), Vector2(d, d)]
		5: return [Vector2(-d, -d), Vector2(d, -d), Vector2.ZERO, Vector2(-d, d), Vector2(d, d)]
		6: return [Vector2(-d, -d), Vector2(d, -d), Vector2(-d, 0), Vector2(d, 0), Vector2(-d, d), Vector2(d, d)]
	return []

func _on_input_event(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape: int) -> void:
	if _dragging:
		return
	var pressed := false
	var screen_pos := Vector2.ZERO
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pressed = true
		screen_pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pressed = true
		screen_pos = event.position
	if pressed:
		tile_clicked.emit(self)
		_dragging = true
		_drag_rest_y = global_position.y
		var point := _pointer_on_table(screen_pos)
		_drag_offset = global_position - point if point != Vector3.INF else Vector3.ZERO
		_drag_offset.y = 0.0
		tile_drag_started.emit(self)

## While dragging, follow the pointer anywhere on screen and catch the
## release even when it happens outside the tile (Area3D input_event
## alone misses both). The tile stays where it is dropped;
## tile_drag_ended reports the new position for Phase 1 to judge.
func _input(event: InputEvent) -> void:
	if not _dragging:
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		var point := _pointer_on_table(event.position)
		if point != Vector3.INF:
			global_position = Vector3(point.x + _drag_offset.x,
					_drag_rest_y + 0.06, point.z + _drag_offset.z)
			get_viewport().set_input_as_handled()
	elif (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
			and not event.pressed) or (event is InputEventScreenTouch and not event.pressed):
		_dragging = false
		global_position.y = _drag_rest_y
		tile_drag_ended.emit(self, global_position)
		get_viewport().set_input_as_handled()

# Intersect the camera ray through a screen point with the horizontal
# plane at the tile's resting height. Vector3.INF if no hit.
func _pointer_on_table(screen_pos: Vector2) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector3.INF
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var hit = Plane(Vector3.UP, _drag_rest_y).intersects_ray(from, dir)
	return hit if hit != null else Vector3.INF
