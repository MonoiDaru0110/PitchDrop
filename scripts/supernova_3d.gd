extends Node3D
class_name Supernova3D
## 3D scene: Radiant Sun -> Red Giant -> Supernova -> Ring-Nebula & Tiny White Dwarf.

@export_range(0.0, 1.0) var experiment_progress: float = 0.0:
	set(value):
		experiment_progress = clampf(value, 0.0, 1.0)
		if is_node_ready():
			_update_visuals()

var speed_multiplier: float = 1.0

var _time: float = 0.0
var _post_nebula_drift: float = 0.0
var _nebula_vel: float = 0.0
var _prev_nebula_base: float = 0.5
var _base_cam_pos: Vector3
var _base_cam_rot: Vector3
var _default_cam_pos: Vector3
var _default_cam_rot: Vector3
var _default_cam_fov: float = 61.9

var _star_mat: ShaderMaterial
var _glow_mat: ShaderMaterial
var _shock_mat: StandardMaterial3D
var _nebula_inner_mat: ShaderMaterial
var _nebula_outer_mat: ShaderMaterial
var _facility_props: SupernovaProps3D

@onready var _camera: Camera3D = %Camera3D
@onready var _star_mesh: MeshInstance3D = %StarMesh
@onready var _glow_halo: MeshInstance3D = %GlowHalo
@onready var _shock_mesh: MeshInstance3D = %ShockwaveMesh
@onready var _nebula_inner: MeshInstance3D = %NebulaInner
@onready var _nebula_outer: MeshInstance3D = %NebulaOuter
@onready var _star_light: OmniLight3D = %StarLight
@onready var _starfield: MultiMeshInstance3D = %Starfield


func _ready() -> void:
	_camera.look_at(Vector3.ZERO, Vector3.UP)
	_base_cam_pos = _camera.position
	_base_cam_rot = _camera.rotation
	_default_cam_pos = _base_cam_pos
	_default_cam_rot = _base_cam_rot
	_default_cam_fov = _camera.fov
	_init_materials()
	_populate_starfield()
	_facility_props = SupernovaProps3D.new()
	add_child(_facility_props)
	_update_visuals()


func set_facility_count(facility_id: String, count: int) -> void:
	if _facility_props != null:
		_facility_props.set_facility_count(facility_id, count)


func make_camera_current() -> void:
	if _camera != null:
		_camera.make_current()
	var env_node := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node != null and get_viewport() != null and get_viewport().world_3d != null:
		get_viewport().world_3d.environment = env_node.environment


func set_doorway_backdrop_mode(enabled: bool) -> void:
	if _starfield != null:
		_starfield.visible = not enabled


func adopt_viewpoint(rel_pos: Vector3, rot: Vector3, fov_deg: float) -> void:
	_base_cam_pos = rel_pos
	_base_cam_rot = rot
	if _camera != null:
		_camera.position = rel_pos
		_camera.rotation = rot
		_camera.fov = fov_deg


func reset_viewpoint() -> void:
	_base_cam_pos = _default_cam_pos
	_base_cam_rot = _default_cam_rot
	if _camera != null:
		_camera.position = _default_cam_pos
		_camera.rotation = _default_cam_rot
		_camera.fov = _default_cam_fov


func _process(delta: float) -> void:
	_time += delta
	var sway_x := sin(_time * 0.14) * 0.022 + sin(_time * 0.31) * 0.008
	var sway_y := cos(_time * 0.12) * 0.016 + sin(_time * 0.27) * 0.006
	var rot_x := sin(_time * 0.10) * 0.0060
	var rot_y := cos(_time * 0.09) * 0.0070
	var rot_z := sin(_time * 0.07) * 0.0040
	_camera.position = _base_cam_pos + Vector3(sway_x, sway_y, 0.0)
	_camera.rotation = _base_cam_rot + Vector3(rot_x, rot_y, rot_z)
	var active_cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	if active_cam != null:
		_glow_halo.look_at(active_cam.global_position, Vector3.UP)
	else:
		_glow_halo.look_at(_camera.global_position, Vector3.UP)

	var eff_spin := minf(speed_multiplier, 100.0)
	if _facility_props != null:
		_facility_props.speed_multiplier = speed_multiplier
	_star_mesh.rotation.y += delta * 0.18 * (1.0 + log(1.0 + eff_spin) * 0.25)
	_nebula_inner.rotation.y -= delta * 0.05
	_nebula_outer.rotation.z += delta * 0.03

	# Smooth deceleration after experiment completion (coasts gently instead of sudden slowdown)
	if experiment_progress >= 0.999:
		_nebula_vel = lerpf(_nebula_vel, 0.025, minf(1.0, delta * 0.45))
		_post_nebula_drift += delta * _nebula_vel
		_nebula_inner.scale = Vector3.ONE * (2.8 + _post_nebula_drift)
		_nebula_outer.scale = Vector3.ONE * (3.5 + _post_nebula_drift * 1.25)
		var fade_post := maxf(0.12, 0.22 - _post_nebula_drift * 0.012)
		if _nebula_inner_mat != null:
			_nebula_inner_mat.set_shader_parameter("opacity", fade_post)
		if _nebula_outer_mat != null:
			_nebula_outer_mat.set_shader_parameter("opacity", fade_post * 0.80)
	else:
		var target_base := _nebula_inner.scale.x if _nebula_inner.visible else 0.5
		if delta > 0.0001 and target_base > _prev_nebula_base:
			_nebula_vel = clampf((target_base - _prev_nebula_base) / delta, 0.05, 1.8)
		_prev_nebula_base = target_base
		if experiment_progress < 0.85:
			_post_nebula_drift = 0.0
	if _star_mat != null:
		_star_mat.set_shader_parameter("surface_time", _time)
	if _glow_mat != null:
		_glow_mat.set_shader_parameter("corona_time", _time)
	if _nebula_inner_mat != null:
		_nebula_inner_mat.set_shader_parameter("spin_time", _time)
	if _nebula_outer_mat != null:
		_nebula_outer_mat.set_shader_parameter("spin_time", _time * 0.8)


func _init_materials() -> void:
	_star_mat = _star_mesh.get_surface_override_material(0) as ShaderMaterial
	_glow_mat = _glow_halo.get_surface_override_material(0) as ShaderMaterial

	_shock_mat = StandardMaterial3D.new()
	_shock_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shock_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shock_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shock_mesh.set_surface_override_material(0, _shock_mat)

	_nebula_inner_mat = _nebula_inner.get_surface_override_material(0) as ShaderMaterial
	_nebula_outer_mat = _nebula_outer.get_surface_override_material(0) as ShaderMaterial


func _populate_starfield() -> void:
	var count := 160
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3(0.055, 0.055, 0.055)
	mm.mesh = box
	mm.instance_count = count

	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	for i in range(count):
		var dir := Vector3(
			rng.randf_range(-1.0, 1.0),
			rng.randf_range(-1.0, 1.0),
			rng.randf_range(-1.0, 1.0)
		).normalized()
		var dist := rng.randf_range(9.0, 16.0)
		var s := rng.randf_range(0.4, 1.3)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), dir * dist))

	_starfield.multimesh = mm


func _update_visuals() -> void:
	var p := experiment_progress

	if p < 0.84:
		# Phase 1: Radiant Sun -> Red Giant with intensifying white-hot core
		var t := p / 0.84
		var star_scale := lerpf(0.58, 1.80, t * t)
		var col := Color(1.0, 0.85, 0.36).lerp(Color(1.0, 0.24, 0.08), t)
		_star_mesh.scale = Vector3.ONE * star_scale
		if _star_mat != null:
			_star_mat.set_shader_parameter("rim_color", col * 1.15)
			_star_mat.set_shader_parameter("core_white", smoothstep(0.35, 1.0, t))
			_star_mat.set_shader_parameter("granulation", 0.55)

		_glow_halo.visible = true
		_glow_halo.scale = Vector3.ONE * (star_scale * 1.15)
		if _glow_mat != null:
			_glow_mat.set_shader_parameter("glow_color", col)
			_glow_mat.set_shader_parameter("intensity", lerpf(1.45, 1.95, t))
			_glow_mat.set_shader_parameter("spike_strength", 0.0)
			_glow_mat.set_shader_parameter("turbulence", 0.25)

		_shock_mesh.visible = false
		_nebula_inner.visible = false
		_nebula_outer.visible = false
		_star_light.light_color = col
		_star_light.light_energy = lerpf(2.5, 4.5, t)

	elif p < 0.96:
		# Phase 2: Supernova Flash & Nebula Birth
		var t := (p - 0.84) / 0.12
		var collapse := clampf(1.0 - t * 2.2, 0.0, 1.0)
		var star_scale := lerpf(0.045, 1.80, collapse)
		var col := Color(1.0, 0.35, 0.15).lerp(Color(0.88, 0.95, 1.0), clampf(t * 1.5, 0.0, 1.0))
		_star_mesh.scale = Vector3.ONE * star_scale
		if _star_mat != null:
			_star_mat.set_shader_parameter("rim_color", col * 1.3)
			_star_mat.set_shader_parameter("core_white", 1.0)
			_star_mat.set_shader_parameter("granulation", lerpf(0.4, 0.0, t))

		_glow_halo.visible = true
		_glow_halo.scale = Vector3.ONE * lerpf(1.9, 0.42, t)
		if _glow_mat != null:
			_glow_mat.set_shader_parameter("glow_color", Color(0.92, 0.96, 1.0))
			_glow_mat.set_shader_parameter("intensity", lerpf(3.0, 2.4, t))
			_glow_mat.set_shader_parameter("spike_strength", lerpf(0.1, 0.90, t))
			_glow_mat.set_shader_parameter("turbulence", lerpf(0.5, 0.12, t))

		_shock_mesh.visible = true
		_shock_mesh.scale = Vector3.ONE * lerpf(0.5, 4.4, t)
		_shock_mat.albedo_color = Color(0.95, 0.96, 1.0, (1.0 - t) * 0.70)

		_nebula_inner.visible = true
		_nebula_inner.scale = Vector3.ONE * lerpf(0.5, 2.4, t)
		_nebula_outer.visible = true
		_nebula_outer.scale = Vector3.ONE * lerpf(0.6, 3.0, t)
		if _nebula_inner_mat != null:
			_nebula_inner_mat.set_shader_parameter("opacity", t * 0.22)
		if _nebula_outer_mat != null:
			_nebula_outer_mat.set_shader_parameter("opacity", t * 0.18)

		_star_light.light_color = Color(0.92, 0.96, 1.0)
		_star_light.light_energy = lerpf(10.0, 4.5, t)

	else:
		# Phase 3: White Dwarf formed -> finishes immediately at p = 1.0
		var t := (p - 0.96) / 0.04
		_star_mesh.scale = Vector3.ONE * 0.045
		if _star_mat != null:
			_star_mat.set_shader_parameter("rim_color", Color(0.94, 0.98, 1.0) * 1.8)
			_star_mat.set_shader_parameter("core_white", 1.0)
			_star_mat.set_shader_parameter("granulation", 0.0)

		_glow_halo.visible = true
		_glow_halo.scale = Vector3.ONE * 0.44
		if _glow_mat != null:
			_glow_mat.set_shader_parameter("glow_color", Color(0.85, 0.95, 1.0))
			_glow_mat.set_shader_parameter("intensity", 3.2)
			_glow_mat.set_shader_parameter("spike_strength", 1.45)
			_glow_mat.set_shader_parameter("turbulence", 0.08)

		_shock_mesh.visible = false

		_nebula_inner.visible = true
		_nebula_inner.scale = Vector3.ONE * (lerpf(2.4, 2.8, t) + _post_nebula_drift)
		_nebula_outer.visible = true
		_nebula_outer.scale = Vector3.ONE * (lerpf(3.0, 3.5, t) + _post_nebula_drift * 1.25)
		if _nebula_inner_mat != null:
			_nebula_inner_mat.set_shader_parameter("opacity", lerpf(0.45, 0.30, t))
		if _nebula_outer_mat != null:
			_nebula_outer_mat.set_shader_parameter("opacity", lerpf(0.38, 0.24, t))

		_star_light.light_color = Color(0.82, 0.92, 1.0)
		_star_light.light_energy = 3.5
