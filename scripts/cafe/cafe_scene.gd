class_name CafeScene
extends Node3D
## Phase 2 — Egyptian cafe scene, fully procedural (no external assets):
## scratched wooden table, khamsina tea glass + teapot (barrad), warm
## yellow lamp, rattan chairs, light smoke. Performance tiers keep it
## playable on weak phones: set_quality(0/1/2).

signal tile_clicked(tile: Node3D)

const TABLE_Y := 0.78
const TileChainLayoutScript := preload("res://scripts/cafe/tile_chain_layout.gd")
const DominoTile3DScript := preload("res://scripts/cafe/domino_tile_3d.gd")
const CameraRigScript := preload("res://scripts/cafe/camera_rig.gd")

var camera_rig  # CafeCameraRig (untyped: no global-class-cache dependency)
var quality := 1
var _chain_root: Node3D
var _smoke: GPUParticles3D
var _lamp: OmniLight3D
var _lamp_parts: Array[Node3D] = []  # cord + shade + bulb (not the light)

func _ready() -> void:
	_build_room()
	_build_table()
	_build_chairs()
	_build_tea_set()
	_build_lamp()
	_build_smoke()
	_chain_root = Node3D.new()
	_chain_root.name = "ChainRoot"
	# Table-surface height lives on ChainRoot; tile Y inside it is local
	# (0), so shrinking a long chain in XZ can never sink tiles into
	# the table. Z centres the chain on the tabletop (table z = 0.1).
	_chain_root.position = Vector3(0.0, TABLE_Y + 0.035, 0.1)
	add_child(_chain_root)
	camera_rig = CameraRigScript.new()
	add_child(camera_rig)
	camera_rig.view_changed.connect(_on_view_changed)
	set_quality(quality)

## 0 = weak phone (no smoke/shadows), 1 = default, 2 = high.
func set_quality(level: int) -> void:
	quality = clampi(level, 0, 2)
	if _smoke:
		_smoke.emitting = quality >= 1
		_smoke.amount = 24 if quality == 1 else 64
	if _lamp:
		_lamp.shadow_enabled = quality >= 2

## Phase 1 calls this with the current chain (Array of Vector2i, left
## end first) and the opening tile's index, so tiles can be added to
## either end without the placed ones moving. opening_index = -1
## means the opening tile is first and the chain grows to the right.
func show_chain(tiles: Array, opening_index: int = -1) -> void:
	for c in _chain_root.get_children():
		c.queue_free()
	var transforms: Array = TileChainLayoutScript.layout(tiles, 0.0, opening_index)
	for i in tiles.size():
		var v: Vector2i = tiles[i]
		var tile = DominoTile3DScript.new()
		tile.setup(v.x, v.y)
		var tr: Dictionary = transforms[i]
		tile.position = tr["position"]
		tile.rotation.y = tr["rotation_y"]
		tile.tile_clicked.connect(func(t) -> void: tile_clicked.emit(t))
		_chain_root.add_child(tile)
	# Very long chains shrink in XZ only so they never leave the table;
	# Y scale stays 1 and ChainRoot carries the table height, so tiles
	# always rest on the surface. Scaled bounds are centred on the
	# tabletop via the root offset.
	var b: Rect2 = TileChainLayoutScript.bounds(transforms)
	var fit: float = TileChainLayoutScript.fit_scale(transforms)
	_chain_root.scale = Vector3(fit, 1.0, fit)
	var centre := b.get_center() * fit
	_chain_root.position = Vector3(-centre.x, TABLE_Y + 0.035, 0.1 - centre.y)
	if camera_rig:
		camera_rig.frame_chain(Rect2(b.position * fit, b.size * fit))

## Top-down view: hide lamp cord/shade/bulb (they cover half the table
## from above) but keep the OmniLight itself on.
func _on_view_changed(top_down: bool) -> void:
	for part in _lamp_parts:
		part.visible = not top_down

func _mat(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	mi.mesh = b
	mi.position = pos
	mi.rotation.y = rot_y
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = 20
	c.material = mat
	mi.mesh = c
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build_room() -> void:
	var floor_mat := _mat(Color(0.36, 0.30, 0.26))
	_box(self, Vector3(14, 0.1, 12), Vector3(0, -0.05, 0), floor_mat)
	var wall_mat := _mat(Color(0.55, 0.46, 0.34))
	_box(self, Vector3(14, 5, 0.2), Vector3(0, 2.5, -3.4), wall_mat)
	_box(self, Vector3(0.2, 5, 12), Vector3(-4.6, 2.5, 0), wall_mat)
	_box(self, Vector3(0.2, 5, 12), Vector3(4.6, 2.5, 0), wall_mat)
	# Faded cafe sign board on the back wall (text comes from Phase 3 UI).
	_box(self, Vector3(2.6, 0.7, 0.06), Vector3(0, 3.1, -3.26), _mat(Color(0.16, 0.30, 0.26)))
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.35
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.13, 0.10, 0.08)
	e.ambient_light_energy = 0.55
	e.ambient_light_color = Color(1.0, 0.88, 0.70)
	env.environment = e
	add_child(env)

func _build_table() -> void:
	# Scratched wood: base colour + thin darker scratch strips on top.
	var wood := _mat(Color(0.45, 0.30, 0.17), 0.8)
	var wood_dark := _mat(Color(0.32, 0.20, 0.11), 0.85)
	_box(self, Vector3(3.9, 0.09, 2.3), Vector3(0, TABLE_Y - 0.045, 0.1), wood)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6  # deterministic scratches, same table every run
	for i in 26:
		var len_s := rng.randf_range(0.15, 0.7)
		_box(self, Vector3(len_s, 0.004, 0.012),
			Vector3(rng.randf_range(-1.7, 1.7), TABLE_Y + 0.002, rng.randf_range(-0.9, 1.1)),
			wood_dark, rng.randf_range(-0.4, 0.4))
	for sx in [-1.75, 1.75]:
		for sz in [-0.85, 1.05]:
			_box(self, Vector3(0.11, TABLE_Y, 0.11), Vector3(sx, TABLE_Y / 2.0, sz), wood_dark)

func _build_chairs() -> void:
	# Rattan chairs: seat disc, back arc approximated by slats, legs.
	var rattan := _mat(Color(0.72, 0.56, 0.33), 0.9)
	var spots := [Vector3(0, 0, 2.05), Vector3(0, 0, -1.75), Vector3(-2.65, 0, 0.1), Vector3(2.65, 0, 0.1)]
	var facing := [PI, 0.0, PI / 2.0, -PI / 2.0]
	for i in spots.size():
		var chair := Node3D.new()
		chair.position = spots[i]
		chair.rotation.y = facing[i]
		add_child(chair)
		_cyl(chair, 0.34, 0.30, 0.06, Vector3(0, 0.46, 0), rattan)
		for k in 7:
			var ang := lerpf(-0.9, 0.9, float(k) / 6.0)
			_box(chair, Vector3(0.045, 0.62, 0.045),
				Vector3(sin(ang) * 0.33, 0.78, -cos(ang) * 0.33), rattan)
		for sx in [-0.26, 0.26]:
			for sz in [-0.26, 0.26]:
				_box(chair, Vector3(0.05, 0.46, 0.05), Vector3(sx, 0.23, sz), rattan)

func _build_tea_set() -> void:
	# Khamsina (small tea glass) with amber tea + metal teapot (barrad).
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.9, 0.95, 1.0, 0.35)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.15
	var tea_mat := _mat(Color(0.55, 0.22, 0.05), 0.25)
	var base := Vector3(1.72, TABLE_Y, -0.88)
	_cyl(self, 0.075, 0.055, 0.16, base + Vector3(0, 0.08, 0), glass_mat)
	_cyl(self, 0.066, 0.05, 0.12, base + Vector3(0, 0.065, 0), tea_mat)
	_cyl(self, 0.11, 0.11, 0.015, base + Vector3(0, 0.008, 0), _mat(Color(0.75, 0.72, 0.68), 0.35))
	var metal := _mat(Color(0.82, 0.80, 0.76), 0.28)
	metal.metallic = 0.35
	metal.metallic_specular = 1.0
	var pot := Vector3(-1.72, TABLE_Y, -0.88)
	_cyl(self, 0.10, 0.16, 0.24, pot + Vector3(0, 0.12, 0), metal)
	_cyl(self, 0.045, 0.07, 0.07, pot + Vector3(0, 0.275, 0), metal)
	var spout := _cyl(self, 0.018, 0.032, 0.24, pot + Vector3(0.17, 0.17, 0), metal)
	spout.rotation.z = -0.9
	var handle := _cyl(self, 0.016, 0.016, 0.2, pot + Vector3(-0.17, 0.16, 0), _mat(Color(0.15, 0.12, 0.10)))
	handle.rotation.z = 0.5

func _build_lamp() -> void:
	# Hanging yellow lamp over the table.
	var cord := _cyl(self, 0.012, 0.012, 1.1, Vector3(0, 3.6, 0.1), _mat(Color(0.1, 0.1, 0.1)))
	cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp_parts.append(cord)
	var shade_mat := _mat(Color(0.18, 0.35, 0.28), 0.5)
	_lamp_parts.append(_cyl(self, 0.09, 0.42, 0.34, Vector3(0, 2.95, 0.1), shade_mat))
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.82, 0.45)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.75, 0.35)
	bulb_mat.emission_energy_multiplier = 2.2
	var bulb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.18
	sphere.material = bulb_mat
	bulb.mesh = sphere
	bulb.position = Vector3(0, 2.8, 0.1)
	add_child(bulb)
	_lamp_parts.append(bulb)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.78, 0.45)
	_lamp.light_energy = 1.6
	_lamp.omni_range = 7.0
	_lamp.position = Vector3(0, 2.75, 0.1)
	add_child(_lamp)

func _build_smoke() -> void:
	# Light drifting smoke; disabled on the weak-phone tier.
	_smoke = GPUParticles3D.new()
	_smoke.amount = 24
	_smoke.lifetime = 6.0
	_smoke.position = Vector3(0, 1.6, -0.6)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.15, 1, 0)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.14
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.8, 0.2, 0.8)
	_smoke.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	var sm := StandardMaterial3D.new()
	# Soft radial falloff so particles read as smoke, not squares.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 0.40))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.add_point(0.55, Color(1.0, 1.0, 1.0, 0.16))
	var smoke_tex := GradientTexture2D.new()
	smoke_tex.gradient = gradient
	smoke_tex.width = 128
	smoke_tex.height = 128
	smoke_tex.fill = GradientTexture2D.FILL_RADIAL
	smoke_tex.fill_from = Vector2(0.5, 0.5)
	smoke_tex.fill_to = Vector2(1.0, 0.5)
	sm.albedo_texture = smoke_tex
	sm.albedo_color = Color(0.85, 0.82, 0.78, 0.10)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = sm
	_smoke.draw_pass_1 = quad
	add_child(_smoke)
