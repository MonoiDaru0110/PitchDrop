extends Node3D
class_name BlackHole3D
## Raytraced gravitational-lensing black hole evaporating via Hawking radiation.

signal approach_finished

@export_range(0.0, 1.0) var experiment_progress: float = 0.0:
	set(value):
		experiment_progress = clampf(value, 0.0, 1.0)
		if is_node_ready():
			_update_visuals()

var speed_multiplier: float = 1.0

var _time: float = 0.0
var _tri_time: float = 0.0
var _spin_accum: float = 0.0
var _base_cam_pos: Vector3
var _base_cam_rot: Vector3
var _base_cam_fov: float = 61.9
var _approach_active: bool = false
var _approach_elapsed: float = 0.0
var _approach_brake_duration: float = 1.15
var _approach_hold_duration: float = 2.00
var _approach_duration: float = 4.80
var _warp_entry_flash: MeshInstance3D
var _warp_entry_flash_mat: StandardMaterial3D
var _approach_audio_player: AudioStreamPlayer
var _approach_sfx_stream: AudioStreamWAV
var _bh_roar_player: AudioStreamPlayer
var _bh_roar_stream: AudioStreamWAV
var _world_env: Environment

var _bh_mat: ShaderMaterial
var _bh_glow_mat: ShaderMaterial
var _starfield_mat: StandardMaterial3D
var _hawking_mat: StandardMaterial3D
var _hawking_phases: PackedFloat32Array = PackedFloat32Array()
var _hawking_dirs: Array[Vector3] = []

var _prism_triangles: MultiMeshInstance3D
var _prism_lines: MeshInstance3D
var _prism_line_mesh: ImmediateMesh
var _tri_base_pos: Array[Vector3] = []
var _tri_drift_dir: Array[Vector3] = []
var _tri_rot_axis: Array[Vector3] = []
var _tri_phases: PackedFloat32Array = PackedFloat32Array()
var _tri_speeds: PackedFloat32Array = PackedFloat32Array()
var _tri_scales: PackedFloat32Array = PackedFloat32Array()

var _facility_counts: Dictionary = {}
var _penrose_nodes: MultiMeshInstance3D
var _penrose_drops: MultiMeshInstance3D
var _penrose_anchors: Array[Vector3] = []
var _penrose_drop_phases: PackedFloat32Array = PackedFloat32Array()

@onready var _camera: Camera3D = %Camera3D
@onready var _bh_quad: MeshInstance3D = %BlackHoleQuad
@onready var _bh_glow_quad: MeshInstance3D = %BlackHoleGlowQuad
@onready var _starfield: MultiMeshInstance3D = %Starfield
@onready var _hawking_stream: MultiMeshInstance3D = %HawkingStream


func _ready() -> void:
	_camera.look_at(Vector3.ZERO, Vector3.UP)
	_base_cam_pos = _camera.position
	_base_cam_rot = _camera.rotation
	_base_cam_fov = _camera.fov
	_bh_mat = _bh_quad.get_surface_override_material(0) as ShaderMaterial
	_bh_glow_mat = _bh_glow_quad.get_surface_override_material(0) as ShaderMaterial
	_starfield_mat = _starfield.material_override as StandardMaterial3D
	_hawking_mat = _hawking_stream.material_override as StandardMaterial3D
	var env_node := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node != null:
		_world_env = env_node.environment
	_populate_starfield()
	_init_hawking_stream()
	_init_prism_triangles()
	_init_penrose_emitters()
	_update_visuals()


func set_facility_count(facility_id: String, count: int) -> void:
	_facility_counts[facility_id] = count


func make_camera_current() -> void:
	if _camera != null:
		_camera.make_current()
	var env_node := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node != null and get_viewport() != null and get_viewport().world_3d != null:
		get_viewport().world_3d.environment = env_node.environment


func get_camera_global_transform() -> Transform3D:
	return _camera.global_transform if _camera != null else Transform3D.IDENTITY


func get_camera_fov() -> float:
	return _camera.fov if _camera != null else 61.9
	set_roar_active(true)


func set_roar_active(active: bool) -> void:
	if active:
		_ensure_bh_roar_audio()
		if _bh_roar_player != null and not _bh_roar_player.playing:
			_bh_roar_player.play()
	else:
		if _bh_roar_player != null and _bh_roar_player.playing:
			_bh_roar_player.stop()


func start_approach_from_warp(hold_duration: float = 2.00, approach_duration: float = 4.80) -> void:
	_approach_active = true
	_approach_elapsed = 0.0
	_approach_brake_duration = 1.15
	_approach_hold_duration = maxf(0.0, hold_duration)
	_approach_duration = maxf(0.1, approach_duration)
	if _camera != null:
		_camera.position = _base_cam_pos + Vector3(0.0, 0.45, 35.0)
		_camera.rotation = _base_cam_rot
		_camera.fov = 94.0
	_ensure_warp_entry_flash()
	if _warp_entry_flash != null and _warp_entry_flash_mat != null:
		_warp_entry_flash.visible = true
		_warp_entry_flash_mat.albedo_color = Color(0.92, 0.98, 1.0, 1.0)
	# warp_sound.mp3 continues seamlessly from main.gd through whiteout recovery and approach


func reset_approach() -> void:
	_approach_active = false
	_approach_elapsed = 0.0
	if _warp_entry_flash != null:
		_warp_entry_flash.visible = false
	if _approach_audio_player != null:
		_approach_audio_player.stop()
	if _camera != null:
		_camera.position = _base_cam_pos
		_camera.rotation = _base_cam_rot
		_camera.fov = _base_cam_fov


func _ensure_approach_audio() -> void:
	if _approach_audio_player == null:
		_approach_audio_player = AudioStreamPlayer.new()
		_approach_audio_player.bus = &"Cinematic"
		_approach_audio_player.volume_db = -8.0
		_approach_sfx_stream = _generate_warp_arrival_sfx()
		_approach_audio_player.stream = _approach_sfx_stream
		add_child(_approach_audio_player)


func _ensure_bh_roar_audio() -> void:
	if _bh_roar_player == null:
		_bh_roar_player = AudioStreamPlayer.new()
		_bh_roar_player.bus = &"Cinematic"
		_bh_roar_player.volume_db = -10.5
		_bh_roar_stream = _generate_bh_roar_loop()
		_bh_roar_player.stream = _bh_roar_stream
		add_child(_bh_roar_player)


func _generate_bh_roar_loop() -> AudioStreamWAV:
	var sample_rate := 22050
	var duration := 12.0
	var sample_count := int(sample_rate * duration)
	var fade_samples := int(sample_rate * 0.8)
	var raw_samples := PackedFloat32Array()
	raw_samples.resize(sample_count + fade_samples)

	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var lp1 := 0.0
	var lp2 := 0.0
	var lp_roll_a := 0.0
	var lp_roll_b := 0.0
	var lp_pitch := 0.0
	var phase_a := 0.0
	var phase_b := 0.0

	for i in range(raw_samples.size()):
		var raw_n := rng.randf_range(-1.0, 1.0)
		# Pure 2-stage low-pass rumble (no high-pass grit -> zero white-noise hiss)
		lp1 = lerpf(lp1, raw_n, 0.028)
		lp2 = lerpf(lp2, lp1, 0.036)

		# Smooth aperiodic rolling turbulence (using smooth squared / tanh curves -> no sharp abs/clamp corners)
		lp_roll_a = lerpf(lp_roll_a, rng.randf_range(-1.0, 1.0), 0.008)
		lp_roll_b = lerpf(lp_roll_b, rng.randf_range(-1.0, 1.0), 0.016)
		var gogo := 0.65 + 0.65 * tanh(lp_roll_a * lp_roll_a * 16.0 + lp_roll_b * lp_roll_b * 10.0)

		# Non-tonal drifting sub-bass weight
		lp_pitch = lerpf(lp_pitch, rng.randf_range(-1.0, 1.0), 0.0025)
		var f_drift := 64.0 + tanh(lp_pitch * 2.5) * 28.0
		phase_a += TAU * f_drift / float(sample_rate)
		phase_b += TAU * (f_drift * 1.41) / float(sample_rate)
		var s_body := (sin(phase_a) * 0.24 + sin(phase_b) * 0.14) * gogo

		var s_roar := lp2 * 4.8 * gogo
		raw_samples[i] = tanh((s_roar + s_body) * 1.15)

	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var val := raw_samples[i]
		if i < fade_samples:
			var w := float(i) / float(fade_samples)
			val = lerpf(raw_samples[sample_count + i], raw_samples[i], w)
		var s16 := int(round(clampf(val, -1.0, 1.0) * 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	wav.data = data
	return wav


func _generate_warp_arrival_sfx() -> AudioStreamWAV:
	var sample_rate := 22050
	var duration := 7.95
	var sample_count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)

	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	var phase_sub := 0.0
	var phase_whine := 0.0
	var phase_drone := 0.0
	var lp_noise := 0.0
	var lp_space_a := 0.0
	var lp_space_b := 0.0

	for i in range(sample_count):
		var t := float(i) / float(sample_rate)

		# 1. Warp-exit boom & turbine spin-down (0.0 -> 1.15s)
		var brake_t := clampf(t / 1.15, 0.0, 1.0)
		var boom_freq := lerpf(145.0, 36.0, 1.0 - pow(1.0 - brake_t, 3.0))
		var whine_freq := lerpf(380.0, 58.0, 1.0 - pow(1.0 - brake_t, 2.2))
		phase_sub += TAU * boom_freq / float(sample_rate)
		phase_whine += TAU * whine_freq / float(sample_rate)

		var boom_env := exp(-t * 2.1)
		var whine_env := exp(-t * 1.65) * (1.0 - smoothstep(0.95, 1.5, t))
		var raw_n := rng.randf_range(-1.0, 1.0)
		lp_noise = lerpf(lp_noise, raw_n, lerpf(0.32, 0.04, brake_t))
		var air_env := exp(-t * 2.8)

		# 2. Deep Black Hole gravitational drone settling in after braking (1.0 -> 7.95s)
		phase_drone += TAU * 42.0 / float(sample_rate)
		var drone_in := smoothstep(0.4, 2.2, t)
		var drone_out := 1.0 - smoothstep(6.2, duration, t)
		var drone_env := drone_in * drone_out

		var s_boom := sin(phase_sub) * boom_env * 0.58
		var s_whine := sin(phase_whine) * whine_env * 0.24
		var s_air := lp_noise * air_env * 0.42
		var s_drone := (sin(phase_drone) * 0.34 + sin(phase_drone * 1.5) * 0.14) * drone_env

		# Deep cosmic brown noise continuing through arrival, hold, and approach
		var space_raw := rng.randf_range(-1.0, 1.0)
		lp_space_a = lerpf(lp_space_a, space_raw, 0.018)
		lp_space_b = lerpf(lp_space_b, lp_space_a, 0.032)
		var space_swell := 0.72 + 0.28 * sin(TAU * 0.24 * t + 1.4) * cos(TAU * 0.15 * t)
		var space_fade := 1.0 - smoothstep(6.6, duration, t)
		var s_space := lp_space_b * 0.65 * space_swell * space_fade

		var sample := clampf(s_boom + s_whine + s_air + s_drone + s_space, -1.0, 1.0)
		var s16 := int(round(sample * 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav


func _ensure_warp_entry_flash() -> void:
	if _warp_entry_flash == null and _camera != null:
		var qm := QuadMesh.new()
		qm.size = Vector2(4.0, 3.0)
		_warp_entry_flash_mat = StandardMaterial3D.new()
		_warp_entry_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_warp_entry_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_warp_entry_flash_mat.albedo_color = Color(0.92, 0.98, 1.0, 0.0)

		_warp_entry_flash = MeshInstance3D.new()
		_warp_entry_flash.mesh = qm
		_warp_entry_flash.position = Vector3(0.0, 0.0, -0.4)
		_warp_entry_flash.material_override = _warp_entry_flash_mat
		_warp_entry_flash.visible = false
		_camera.add_child(_warp_entry_flash)


func _process(delta: float) -> void:
	_time += delta
	# Slow breathing sway + subtle continuous gravitational micro-vibration (both freeze to stillness at heat-death)
	var motion_fade := 1.0 - smoothstep(0.84, 0.99, experiment_progress)
	var sway_x := (sin(_time * 0.14) * 0.075 + sin(_time * 0.31) * 0.025) * motion_fade
	var sway_y := (cos(_time * 0.12) * 0.055 + sin(_time * 0.27) * 0.018) * motion_fade
	var rot_x := sin(_time * 0.10) * 0.012 * motion_fade
	var rot_y := cos(_time * 0.09) * 0.014 * motion_fade
	var rot_z := sin(_time * 0.07) * 0.008 * motion_fade

	var vib_fade := 1.0 - smoothstep(0.92, 1.0, experiment_progress)
	var vib_amp := lerpf(0.014, 0.028, clampf(experiment_progress / 0.90, 0.0, 1.0)) * vib_fade
	var vib_x := (sin(_time * 43.0) * 0.6 + sin(_time * 71.0) * 0.4) * vib_amp
	var vib_y := (cos(_time * 37.0) * 0.6 + cos(_time * 63.0) * 0.4) * vib_amp
	var vib_r := sin(_time * 53.0) * vib_amp * 0.12

	if _approach_active:
		_approach_elapsed += delta
		if _warp_entry_flash != null and _warp_entry_flash_mat != null:
			# Hold full whiteout across warp_sound's silence (93.5s -> 96.0s = 2.5s), clearing as the post-silence sound hits
			var flash_a := 1.0 - smoothstep(2.50, 3.05, _approach_elapsed)
			_warp_entry_flash.visible = flash_a > 0.005
			_warp_entry_flash_mat.albedo_color = Color(0.92, 0.98, 1.0, flash_a)
		const WHITEOUT_HOLD := 2.50
		var motion_elapsed := maxf(0.0, _approach_elapsed - WHITEOUT_HOLD)
		var warp_exit_pos := _base_cam_pos + Vector3(0.0, 0.45, 35.0)
		var brake_stop_pos := _base_cam_pos + Vector3(0.0, 0.16, 15.0)
		var brake_end := _approach_brake_duration
		var hold_end := brake_end + _approach_hold_duration

		var drift_t := motion_elapsed
		var drift_raw_pos := Vector3(sin(drift_t * 2.1) * 0.42, cos(drift_t * 1.7) * 0.28, 0.0)
		var drift_raw_rot := Vector3(cos(drift_t * 1.8) * 0.022, sin(drift_t * 2.0) * 0.028, sin(drift_t * 1.5) * 0.032)

		if motion_elapsed < brake_end:
			# Beat 1: High-speed warp exit -> sudden braking, seamlessly handing off into floating sway
			var bt := clampf(motion_elapsed / brake_end, 0.0, 1.0)
			var brake_k := 1.0 - pow(1.0 - bt, 4.0)
			var jolt_env := 1.0 - smoothstep(0.0, 0.95, bt)
			var jolt := jolt_env * sin(motion_elapsed * 28.0) * 0.032
			var jolt_v := jolt_env * cos(motion_elapsed * 23.0) * 0.022
			var drift_in := smoothstep(0.20, 1.0, bt)
			_camera.position = warp_exit_pos.lerp(brake_stop_pos, brake_k) + drift_raw_pos * drift_in + Vector3(sway_x + jolt, sway_y + jolt_v, 0.0)
			_camera.rotation = _base_cam_rot + drift_raw_rot * drift_in + Vector3(rot_x + jolt_v * 0.45, rot_y, rot_z + jolt * 0.55)
			_camera.fov = lerpf(94.0, _base_cam_fov, brake_k)
		elif motion_elapsed < hold_end:
			# Beat 2: Continuous floating sway looking at the black hole after braking
			var hold_t := motion_elapsed - brake_end
			var hold_u := clampf(hold_t / maxf(_approach_hold_duration, 0.01), 0.0, 1.0)
			var drift_out := 1.0 - smoothstep(0.65, 1.0, hold_u)
			_camera.position = brake_stop_pos + drift_raw_pos * drift_out + Vector3(sway_x + vib_x, sway_y + vib_y, 0.0)
			_camera.rotation = _base_cam_rot + drift_raw_rot * drift_out + Vector3(rot_x, rot_y, rot_z + vib_r)
			_camera.fov = _base_cam_fov
		else:
			# Beat 3: Curved detour approach banking around the black hole into final framing
			var move_t := clampf((motion_elapsed - hold_end) / _approach_duration, 0.0, 1.0)
			var ease_k := smoothstep(0.0, 1.0, move_t)
			var arc := sin(ease_k * PI)
			var detour_offset := Vector3(arc * 3.2, arc * 0.65, 0.0)
			var cam_pos := brake_stop_pos.lerp(_base_cam_pos, ease_k) + detour_offset
			_camera.position = cam_pos + Vector3(sway_x + vib_x, sway_y + vib_y, 0.0)
			var track_yaw := atan2(detour_offset.x, maxf(cam_pos.z, 1.0))
			var track_pitch := -atan2(detour_offset.y, maxf(cam_pos.z, 1.0)) * 0.65
			var bank_roll := -arc * 0.045
			_camera.rotation = _base_cam_rot + Vector3(rot_x + track_pitch, rot_y + track_yaw, rot_z + vib_r + bank_roll)
			_camera.fov = _base_cam_fov
			if move_t >= 1.0:
				_approach_active = false
				_camera.fov = _base_cam_fov
				approach_finished.emit()
	else:
		_camera.position = _base_cam_pos + Vector3(sway_x + vib_x, sway_y + vib_y, 0.0)
		_camera.rotation = _base_cam_rot + Vector3(rot_x, rot_y, rot_z + vib_r)
	_bh_quad.look_at(_camera.global_position, Vector3.UP)
	_bh_glow_quad.look_at(_camera.global_position, Vector3.UP)

	var eff_spin := minf(speed_multiplier, 200.0)
	_spin_accum += delta * (1.2 + log(1.0 + eff_spin) * 0.85)
	if _bh_mat != null:
		_bh_mat.set_shader_parameter("spin_time", _spin_accum)
		_bh_mat.set_shader_parameter("bh_center", global_position)
	if _bh_glow_mat != null:
		_bh_glow_mat.set_shader_parameter("spin_time", _spin_accum)

	if _starfield != null:
		_starfield.rotation.y -= delta * 0.016

	if _bh_roar_player != null and visible:
		var evap_fade := 1.0 - smoothstep(0.84, 1.0, experiment_progress)
		var approach_gain := 1.0
		if _approach_active:
			var dist_progress := clampf((maxf(0.0, _approach_elapsed - 2.50) - _approach_brake_duration) / maxf(_approach_hold_duration + _approach_duration, 0.1), 0.0, 1.0)
			approach_gain = lerpf(0.18, 1.0, smoothstep(0.0, 1.0, dist_progress))
		var total_gain := evap_fade * approach_gain
		_bh_roar_player.volume_db = -10.5 + linear_to_db(maxf(total_gain, 0.001))
		if total_gain <= 0.005 and _bh_roar_player.playing:
			_bh_roar_player.stop()

	_update_hawking_stream(delta, eff_spin)
	_update_prism_triangles(delta)
	_update_penrose_emitters(delta)


func _populate_starfield() -> void:
	var count := 360
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.14, 0.14)
	mm.mesh = box
	mm.instance_count = count

	if _starfield_mat != null:
		_starfield_mat.vertex_color_use_as_albedo = true

	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	for i in range(count):
		var theta := rng.randf_range(0.0, TAU)
		var phi := acos(rng.randf_range(-1.0, 1.0))
		var dir := Vector3(
			sin(phi) * cos(theta),
			cos(phi),
			sin(phi) * sin(theta)
		)
		var dist := rng.randf_range(44.0, 58.0)
		var s := rng.randf_range(0.50, 1.45)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), dir * dist))
		var roll := rng.randf()
		var col := Color(0.86, 0.90, 0.98)
		if roll >= 0.74 and roll < 0.84:
			col = Color(0.68, 0.84, 1.0)
		elif roll >= 0.84 and roll < 0.93:
			col = Color(1.0, 0.90, 0.70)
		elif roll >= 0.93:
			col = Color(1.0, 0.75, 0.62)
		mm.set_instance_color(i, col)

	_starfield.multimesh = mm


func _init_hawking_stream() -> void:
	var count := 180
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3(0.038, 0.038, 0.038)
	mm.mesh = box
	mm.instance_count = count
	mm.visible_instance_count = 18

	_hawking_phases.resize(count)
	_hawking_dirs.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = 31415
	for i in range(count):
		_hawking_phases[i] = rng.randf()
		var dir := Vector3(
			rng.randf_range(-1.0, 1.0),
			rng.randf_range(-0.65, 0.65),
			rng.randf_range(-1.0, 1.0)
		).normalized()
		_hawking_dirs.append(dir)

	_hawking_stream.multimesh = mm


func _update_hawking_stream(delta: float, eff_spin: float) -> void:
	var mm := _hawking_stream.multimesh
	if mm == null:
		return

	var p := experiment_progress
	var alive := p < 1.0
	_hawking_stream.visible = alive
	if not alive:
		return

	var core_scale := lerpf(1.0, 0.14, clampf(p / 0.90, 0.0, 1.0))
	var active_count := int(lerpf(18.0, float(_hawking_phases.size()), pow(clampf(p / 0.92, 0.0, 1.0), 1.15)))
	mm.visible_instance_count = clampi(active_count, 1, _hawking_phases.size())

	var fade := 1.0 - smoothstep(0.90, 1.0, p)
	if _hawking_mat != null:
		_hawking_mat.albedo_color = Color(0.92, 0.86, 1.0, fade)

	var rate := delta * (0.28 + log(1.0 + eff_spin) * 0.22) * (1.0 + p * 1.8)
	for i in range(mm.visible_instance_count):
		var ph := fposmod(_hawking_phases[i] + rate, 1.0)
		_hawking_phases[i] = ph
		var dist := lerpf(0.55 * core_scale, 3.8, ph)
		var s := (1.0 - ph) * lerpf(0.85, 1.65, p) * fade
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), _hawking_dirs[i] * dist))


func _update_visuals() -> void:
	var p := experiment_progress
	var star_fade := 1.0 - smoothstep(0.35, 0.92, p)
	_starfield.visible = star_fade > 0.005
	if _starfield_mat != null:
		_starfield_mat.albedo_color = Color(1.0, 1.0, 1.0, star_fade)
	if _world_env != null:
		var void_t := smoothstep(0.70, 0.98, p)
		_world_env.background_color = Color(0.012, 0.014, 0.022, 1.0).lerp(Color(0.0, 0.0, 0.0, 1.0), void_t)

	if p >= 1.0:
		_bh_quad.visible = false
		_bh_glow_quad.visible = false
		return

	_bh_quad.visible = true
	_bh_glow_quad.visible = true
	var shrink_t := smoothstep(0.0, 0.94, p)
	var bh_scale := lerpf(1.0, 0.12, shrink_t)
	if p > 0.90:
		var end_t := (p - 0.90) / 0.10
		bh_scale = lerpf(bh_scale, 0.02, end_t * end_t)

	var fade := 1.0 - smoothstep(0.88, 1.0, p)

	if _bh_mat != null:
		_bh_quad.scale = Vector3.ONE * maxf(bh_scale, 0.28)
		_bh_mat.set_shader_parameter("bh_scale", bh_scale)
		_bh_mat.set_shader_parameter("evap_progress", p)
		_bh_mat.set_shader_parameter("intensity", lerpf(1.0, 1.75, clampf(p / 0.90, 0.0, 1.0)) * fade)
	if _bh_glow_mat != null:
		_bh_glow_mat.set_shader_parameter("bh_scale", bh_scale)
		_bh_glow_mat.set_shader_parameter("evap_progress", p)
		_bh_glow_mat.set_shader_parameter("intensity", lerpf(0.95, 1.65, clampf(p / 0.90, 0.0, 1.0)) * fade)


func _init_prism_triangles() -> void:
	var count := 96
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := 0.042
	for v_idx in range(3):
		var a := float(v_idx) * (TAU / 3.0) + PI * 0.5
		st.add_vertex(Vector3(cos(a) * r, sin(a) * r, 0.0))
	var tri_mesh := st.commit()

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tri_mesh
	mm.instance_count = count

	var rng := RandomNumberGenerator.new()
	rng.seed = 4192
	_tri_base_pos.clear()
	_tri_drift_dir.clear()
	_tri_rot_axis.clear()
	_tri_phases.resize(count)
	_tri_speeds.resize(count)
	_tri_scales.resize(count)

	for i in range(count):
		_tri_base_pos.append(Vector3(
			rng.randf_range(-6.8, 6.8),
			rng.randf_range(-4.5, 4.5),
			rng.randf_range(-3.5, 2.3)
		))
		_tri_drift_dir.append(Vector3(
			rng.randf_range(-0.22, 0.22),
			rng.randf_range(0.06, 0.26),
			rng.randf_range(-0.14, 0.14)
		))
		_tri_rot_axis.append(Vector3(
			rng.randf_range(-1.0, 1.0),
			rng.randf_range(-1.0, 1.0),
			rng.randf_range(-1.0, 1.0)
		).normalized())
		_tri_phases[i] = rng.randf()
		_tri_speeds[i] = rng.randf_range(0.24, 0.48)
		if rng.randf() < 0.22:
			_tri_scales[i] = rng.randf_range(1.60, 2.20)
		else:
			_tri_scales[i] = rng.randf_range(0.45, 1.05)
		mm.set_instance_color(i, Color(1.0, 1.0, 1.0, 0.0))

	_prism_triangles = MultiMeshInstance3D.new()
	_prism_triangles.multimesh = mm
	_prism_triangles.material_override = mat
	_prism_triangles.visible = false
	add_child(_prism_triangles)

	_prism_line_mesh = ImmediateMesh.new()
	var line_mat := StandardMaterial3D.new()
	line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.vertex_color_use_as_albedo = true
	line_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	_prism_lines = MeshInstance3D.new()
	_prism_lines.mesh = _prism_line_mesh
	_prism_lines.material_override = line_mat
	_prism_lines.visible = false
	add_child(_prism_lines)


func _update_prism_triangles(delta: float) -> void:
	if _prism_triangles == null or _prism_triangles.multimesh == null:
		return

	var post_settle := lerpf(1.0, 0.42, smoothstep(0.92, 1.0, experiment_progress))
	var appearance := smoothstep(0.35, 0.92, experiment_progress) * post_settle
	if appearance <= 0.005:
		_prism_triangles.visible = false
		if _prism_lines != null:
			_prism_lines.visible = false
		return

	_prism_triangles.visible = true
	var time_slow := lerpf(1.0, 0.55, smoothstep(0.70, 1.0, experiment_progress))
	var dt := delta * time_slow
	_tri_time += dt
	var mm := _prism_triangles.multimesh
	var total := _tri_phases.size()
	var active_count := clampi(int(lerpf(0.0, float(total), appearance)), 0, total)
	mm.visible_instance_count = active_count

	var active_positions: Array[Vector3] = []
	var active_alphas: PackedFloat32Array = PackedFloat32Array()
	active_positions.resize(active_count)
	active_alphas.resize(active_count)

	for i in range(active_count):
		var ph := fposmod(_tri_phases[i] + dt * _tri_speeds[i], 1.0)
		_tri_phases[i] = ph
		var life_alpha := sin(ph * PI)
		var alpha := clampf(pow(life_alpha, 1.4) * appearance * 0.95, 0.0, 1.0)
		var pos := _tri_base_pos[i] + _tri_drift_dir[i] * ((ph - 0.5) * 1.6)
		pos.x += sin(_tri_time * 0.45 + float(i)) * 0.14
		pos.y += cos(_tri_time * 0.38 + float(i) * 1.3) * 0.12
		var rot := Basis(_tri_rot_axis[i], _tri_time * (0.32 + _tri_speeds[i] * 0.55) + float(i))
		var s := _tri_scales[i] * (0.35 + 0.65 * life_alpha)
		mm.set_instance_transform(i, Transform3D(rot.scaled(Vector3.ONE * s), pos))
		mm.set_instance_color(i, Color(1.0, 1.0, 1.0, alpha))
		active_positions[i] = pos
		active_alphas[i] = alpha

	_update_prism_lines(active_positions, active_alphas)


func _update_prism_lines(positions: Array[Vector3], alphas: PackedFloat32Array) -> void:
	if _prism_lines == null or _prism_line_mesh == null:
		return
	_prism_line_mesh.clear_surfaces()
	var n := positions.size()
	if n < 2:
		_prism_lines.visible = false
		return

	var max_dist := 2.1
	var has_lines := false
	for i in range(n):
		var a_i := alphas[i]
		if a_i <= 0.04:
			continue
		var p_i := positions[i]
		var best_j := -1
		var best_dist := max_dist
		for j in range(i + 1, n):
			if alphas[j] <= 0.04:
				continue
			var dist := p_i.distance_to(positions[j])
			if dist < best_dist:
				best_dist = dist
				best_j = j
		if best_j >= 0:
			var dist_alpha := 1.0 - smoothstep(max_dist * 0.45, max_dist, best_dist)
			var line_alpha := minf(a_i, alphas[best_j]) * dist_alpha * 0.55
			if line_alpha > 0.01:
				if not has_lines:
					_prism_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
					has_lines = true
				var col := Color(1.0, 1.0, 1.0, line_alpha)
				_prism_line_mesh.surface_set_color(col)
				_prism_line_mesh.surface_add_vertex(p_i)
				_prism_line_mesh.surface_set_color(col)
				_prism_line_mesh.surface_add_vertex(positions[best_j])

	if has_lines:
		_prism_line_mesh.surface_end()
	_prism_lines.visible = has_lines


func _init_penrose_emitters() -> void:
	var max_emitters := 8
	var drops_per_emitter := 8
	var rng := RandomNumberGenerator.new()
	rng.seed = 202612

	_penrose_anchors.clear()
	for i in range(max_emitters):
		var angle := (TAU / float(max_emitters)) * float(i) + rng.randf_range(-0.18, 0.18)
		var rad := rng.randf_range(1.65, 2.25)
		var z_off := rng.randf_range(0.55, 0.95)
		_penrose_anchors.append(Vector3(cos(angle) * rad, sin(angle) * rad * 0.62, z_off))

	_penrose_nodes = MultiMeshInstance3D.new()
	var node_mat := StandardMaterial3D.new()
	node_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	node_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	node_mat.vertex_color_use_as_albedo = true
	_penrose_nodes.material_override = node_mat

	var node_mm := MultiMesh.new()
	node_mm.transform_format = MultiMesh.TRANSFORM_3D
	node_mm.use_colors = true
	var node_mesh := BoxMesh.new()
	node_mesh.size = Vector3(0.055, 0.055, 0.055)
	node_mm.mesh = node_mesh
	node_mm.instance_count = max_emitters
	node_mm.visible_instance_count = 0
	_penrose_nodes.multimesh = node_mm
	add_child(_penrose_nodes)

	_penrose_drops = MultiMeshInstance3D.new()
	_penrose_drops.material_override = node_mat

	var drop_mm := MultiMesh.new()
	drop_mm.transform_format = MultiMesh.TRANSFORM_3D
	drop_mm.use_colors = true
	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.028, 0.028, 0.028)
	drop_mm.mesh = drop_mesh
	var total_drops := max_emitters * drops_per_emitter
	drop_mm.instance_count = total_drops
	drop_mm.visible_instance_count = 0
	_penrose_drops.multimesh = drop_mm
	add_child(_penrose_drops)

	_penrose_drop_phases.resize(total_drops)
	for i in range(total_drops):
		_penrose_drop_phases[i] = float(i % drops_per_emitter) / float(drops_per_emitter)


func _update_penrose_emitters(delta: float) -> void:
	if _penrose_nodes == null or _penrose_drops == null:
		return
	var penrose_count: int = int(_facility_counts.get("penrose_gen", 0))
	var fade := 1.0 - smoothstep(0.88, 0.99, experiment_progress)
	var active_emitters := mini(_penrose_anchors.size(), penrose_count) if (penrose_count > 0 and fade > 0.01) else 0
	_penrose_nodes.visible = active_emitters > 0
	_penrose_drops.visible = active_emitters > 0
	if active_emitters <= 0:
		return

	var node_mm := _penrose_nodes.multimesh
	var drop_mm := _penrose_drops.multimesh
	node_mm.visible_instance_count = active_emitters
	var drops_per_emitter := 8
	drop_mm.visible_instance_count = active_emitters * drops_per_emitter

	var core_scale := lerpf(1.0, 0.16, clampf(experiment_progress / 0.90, 0.0, 1.0))
	for e in range(active_emitters):
		var anchor := _penrose_anchors[e]
		var bob := Vector3(sin(_time * 0.9 + float(e) * 1.7) * 0.04, cos(_time * 1.1 + float(e) * 2.3) * 0.04, 0.0)
		var emitter_pos := anchor + bob
		var pulse := 0.85 + 0.25 * sin(_time * 2.6 + float(e) * 1.3)
		node_mm.set_instance_transform(e, Transform3D(Basis.from_scale(Vector3.ONE * pulse), emitter_pos))
		node_mm.set_instance_color(e, Color(0.65, 0.88, 1.0, 0.85 * fade))

		var tangent := Vector3(-emitter_pos.y, emitter_pos.x, 0.0).normalized()
		for d in range(drops_per_emitter):
			var idx := e * drops_per_emitter + d
			var ph := fposmod(_penrose_drop_phases[idx] + delta * 0.42, 1.0)
			_penrose_drop_phases[idx] = ph
			var ease_in := ph * ph
			var target := tangent * (0.38 * core_scale) + Vector3(0.0, 0.0, 0.12)
			var pos := emitter_pos.lerp(target, ease_in) + tangent * sin(ph * PI) * 0.22
			var s := lerpf(1.0, 0.35, ph) * fade
			var col := Color(0.55, 0.86, 1.0, sin(ph * PI) * 0.9 * fade)
			if ph > 0.68:
				col = Color(1.0, 0.78, 0.38, sin(ph * PI) * fade)
			drop_mm.set_instance_transform(idx, Transform3D(Basis.from_scale(Vector3.ONE * s), pos))
			drop_mm.set_instance_color(idx, col)
