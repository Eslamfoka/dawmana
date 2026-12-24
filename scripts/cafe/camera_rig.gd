class_name CafeCameraRig
extends Node3D
## Phase 2 camera: seated perspective (default), top-down toggle,
## automatic zoom-out as the chain grows, light push-in on big moments.
## Landscape phone framing; FOV fixed, distance does the work (cheap).

signal view_changed(top_down: bool)

const SEATED_POS := Vector3(0.0, 2.35, 3.55)
const SEATED_LOOK := Vector3(0.0, 0.75, -0.25)
const TOP_POS := Vector3(0.0, 5.4, 0.85)
const TOP_LOOK := Vector3(0.0, 0.75, 0.05)

var top_down := false
var _cam: Camera3D
var _target_pos := SEATED_POS
var _target_look := SEATED_LOOK
var _extra_distance := 0.0
var _shake := 0.0

func _ready() -> void:
	_cam = Camera3D.new()
	_cam.fov = 55.0
	_cam.current = true
	add_child(_cam)
	_cam.global_position = SEATED_POS
	_cam.look_at(SEATED_LOOK, Vector3.UP)

func toggle_top_down() -> void:
	set_top_down(not top_down)

func set_top_down(value: bool) -> void:
	top_down = value
	_target_pos = TOP_POS if top_down else SEATED_POS
	_target_look = TOP_LOOK if top_down else SEATED_LOOK
	view_changed.emit(top_down)

## Call after every tile placed: zoom out just enough to frame the chain.
func frame_chain(chain_bounds: Rect2) -> void:
	var span := maxf(chain_bounds.size.x, chain_bounds.size.y * 1.6)
	_extra_distance = clampf((span - 2.6) * 0.55, 0.0, 2.2)

## Light camera move for big moments (block/close, match point, win).
func big_moment(strength: float = 1.0) -> void:
	_shake = clampf(0.05 * strength, 0.0, 0.12)

func _process(delta: float) -> void:
	if _cam == null:
		return
	var back := (_target_pos - _target_look).normalized()
	var desired := _target_pos + back * _extra_distance
	var t := clampf(delta * 3.5, 0.0, 1.0)
	_cam.global_position = _cam.global_position.lerp(desired, t)
	var look := _target_look
	if _shake > 0.001:
		look += Vector3(randf_range(-_shake, _shake), randf_range(-_shake, _shake) * 0.5, 0.0)
		_shake = lerpf(_shake, 0.0, clampf(delta * 4.0, 0.0, 1.0))
	_cam.look_at(look, Vector3.UP)
