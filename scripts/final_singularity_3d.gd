extends Node3D
class_name FinalSingularity3D
## Final singularity formation: converging white light, spacetime grid funnel, droplet pinch-off, and whiteout.

signal drop_ready
signal sequence_finished

var whiteout_amount: float = 0.0
var speed_blur_amount: float = 0.0

var _active: bool = false
var _released: bool = false
var _drop_ready_emitted: bool = false
var _elapsed: float = 0.0
var _target_elapsed: float = 0.0
var _time: float = 0.0
var _click_momentum: float = 0.0
var _spawn_accum: float = 0.0
var _particle_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _start_cam_transform: Transform3D = Transform3D.IDENTITY
var _has_start_cam: bool = false
var _start_cam_fov: float = 61.9

# Stage timings (seconds)
const T_CONVERGE_END := 6.5
const T_STRETCH_END := 11.8
const T_CATCHUP_END := 12.6
const T_PAUSE_END := 13.4
const T_ACCEL_END := 19.6
const T_WHITEOUT_END := 21.6

var _particles: MultiMeshInstance3D
var _cp_active: Array[bool] = []
var _cp_t: PackedFloat32Array = PackedFloat32Array()
var _cp_dur: PackedFloat32Array = PackedFloat32Array()
var _cp_angle: PackedFloat32Array = PackedFloat32Array()
var _cp_speed: PackedFloat32Array = PackedFloat32Array()
var _cp_start_r: PackedFloat32Array = PackedFloat32Array()
var _cp_start_y: PackedFloat32Array = PackedFloat32Array()
var _cp_sink_mode: Array[bool] = []

var _ambient_particles: MultiMeshInstance3D
var _ambient_lines: MeshInstance3D
var _ambient_line_mesh: ImmediateMesh
var _ambient_base_pos: Array[Vector3] = []
var _ambient_phases: PackedFloat32Array = PackedFloat32Array()

var _grid_lines: MeshInstance3D
var _grid_line_mesh: ImmediateMesh
var _grid_line_mat: StandardMaterial3D

var _funnel_surface: MeshInstance3D
var _funnel_surface_mesh: ImmediateMesh
var _funnel_surface_mat: StandardMaterial3D

var _core_orb: MeshInstance3D
var _core_mat: StandardMaterial3D
var _droplet_mesh_inst: MeshInstance3D
var _droplet_imm: ImmediateMesh
var _droplet_mat: StandardMaterial3D
var _glow_halo: MeshInstance3D
var _glow_halo_mat: ShaderMaterial
var _rise_sfx_player: AudioStreamPlayer
var _rise_sfx_started: bool = false
var _falling_sfx_player: AudioStreamPlayer
var _sing_sfx_players: Array[AudioStreamPlayer] = []
var _sing_sfx_active_idx: int = 0
var _sing_sfx_xfading: bool = false
var _sing_sfx_xfade_t: float = 0.0
var _sing_sfx_playing: bool = false

@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	_init_particles()
	_init_ambient_particles()
	_init_spacetime_grid()
	_init_core_and_droplet()
	_init_rise_sfx()
	reset()


func _init_rise_sfx() -> void:
	_rise_sfx_player = AudioStreamPlayer.new()
	_rise_sfx_player.bus = &"Cinematic"
	_rise_sfx_player.volume_db = -80.0
	var stream := load("res://assets/audio/sfx/last_scene_rise_and_reverb_ver2.mp3") as AudioStream
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false
	_rise_sfx_player.stream = stream
	add_child(_rise_sfx_player)

	var fall_bus_name := "FallingSFX"
	var fall_bus_idx := AudioServer.get_bus_index(fall_bus_name)
	if fall_bus_idx == -1:
		fall_bus_idx = AudioServer.bus_count
		AudioServer.add_bus(fall_bus_idx)
		AudioServer.set_bus_name(fall_bus_idx, fall_bus_name)
		var send_target := "Cinematic" if AudioServer.get_bus_index("Cinematic") != -1 else "Master"
		AudioServer.set_bus_send(fall_bus_idx, send_target)
		var fall_lpf := AudioEffectLowPassFilter.new()
		fall_lpf.cutoff_hz = 1800.0
		fall_lpf.resonance = 0.45
		AudioServer.add_bus_effect(fall_bus_idx, fall_lpf)

	_falling_sfx_player = AudioStreamPlayer.new()
	_falling_sfx_player.bus = fall_bus_name
	_falling_sfx_player.volume_db = -80.0
	var fall_stream := load("res://assets/audio/sfx/last_scene_falling.mp3") as AudioStream
	if fall_stream is AudioStreamMP3:
		(fall_stream as AudioStreamMP3).loop = true
	_falling_sfx_player.stream = fall_stream
	add_child(_falling_sfx_player)

	var sing_stream := load("res://assets/audio/sfx/singrality_sound.mp3") as AudioStream
	if sing_stream is AudioStreamMP3:
		(sing_stream as AudioStreamMP3).loop = false
	_sing_sfx_players.clear()
	for _i in range(2):
		var sp := AudioStreamPlayer.new()
		sp.bus = &"Cinematic"
		sp.volume_db = -80.0
		sp.stream = sing_stream
		add_child(sp)
		_sing_sfx_players.append(sp)


func make_camera_current() -> void:
	if _camera != null:
		_camera.make_current()
	var env_node := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node != null and get_viewport() != null and get_viewport().world_3d != null:
		get_viewport().world_3d.environment = env_node.environment


func start_sequence(start_cam_transform: Transform3D = Transform3D.IDENTITY, start_cam_fov: float = -1.0) -> void:
	reset()
	if start_cam_fov > 0.0:
		_has_start_cam = true
		_start_cam_transform = start_cam_transform
		_start_cam_fov = start_cam_fov
		if _camera != null:
			_camera.global_transform = _start_cam_transform
			_camera.fov = _start_cam_fov
	else:
		_has_start_cam = false
	_active = true
	_released = false
	_drop_ready_emitted = false
	_elapsed = 0.0
	_target_elapsed = T_CONVERGE_END * 0.05
	_click_momentum = 0.65
	_spawn_accum = 0.0
	for _k in range(4):
		_spawn_click_particle(false)
	_start_singularity_sfx(0.0)


func add_compression_pulse() -> void:
	if not _active or _released:
		return
	var in_sink := _elapsed >= T_CONVERGE_END
	_click_momentum = minf(2.6, _click_momentum + 0.65)
	for _k in range(3):
		_spawn_click_particle(in_sink)
	var step := (T_PAUSE_END - T_CONVERGE_END * 0.05) / 180.0
	_target_elapsed = minf(T_PAUSE_END, _target_elapsed + step)


func release_droplet() -> void:
	if _released:
		return
	_released = true
	_rise_sfx_started = false
	if _falling_sfx_player != null and _falling_sfx_player.stream != null:
		_falling_sfx_player.pitch_scale = 0.74
		_falling_sfx_player.volume_db = -80.0
		_falling_sfx_player.play()


func jump_to_drop_ready() -> void:
	reset()
	_active = true
	_released = false
	_drop_ready_emitted = true
	_elapsed = T_PAUSE_END
	_target_elapsed = T_PAUSE_END
	_update_particles(0.0)
	_update_ambient_particles()
	_update_spacetime_grid()
	_update_core_and_droplet()
	_update_camera()
	_start_singularity_sfx(1.0)


func reset() -> void:
	_active = false
	_released = false
	_drop_ready_emitted = false
	_elapsed = 0.0
	_target_elapsed = 0.0
	_click_momentum = 0.0
	_spawn_accum = 0.0
	for i in range(_cp_active.size()):
		_cp_active[i] = false
	whiteout_amount = 0.0
	speed_blur_amount = 0.0
	_rise_sfx_started = false
	if _rise_sfx_player != null:
		_rise_sfx_player.stop()
		_rise_sfx_player.volume_db = -80.0
	if _falling_sfx_player != null:
		_falling_sfx_player.stop()
		_falling_sfx_player.volume_db = -80.0
	_stop_singularity_sfx()
	if _camera != null:
		_camera.position = Vector3(0.0, -0.15, 3.9)
		_camera.look_at(Vector3.ZERO, Vector3.UP)
		_camera.fov = 61.9
	_has_start_cam = false
	if _core_orb != null:
		_core_orb.visible = false
	if _droplet_mesh_inst != null:
		_droplet_mesh_inst.visible = false
	if _glow_halo != null:
		_glow_halo.visible = false
	if _grid_lines != null:
		_grid_lines.visible = false
	if _funnel_surface != null:
		_funnel_surface.visible = false
	if _particles != null:
		_particles.visible = false
	if _ambient_particles != null:
		_ambient_particles.visible = false
	if _ambient_lines != null:
		_ambient_lines.visible = false


func _start_singularity_sfx(initial_gain: float) -> void:
	if _sing_sfx_players.size() < 2 or _sing_sfx_players[0].stream == null:
		return
	_stop_singularity_sfx()
	_sing_sfx_active_idx = 0
	_sing_sfx_xfading = false
	_sing_sfx_xfade_t = 0.0
	_sing_sfx_playing = true
	var p0 := _sing_sfx_players[0]
	p0.volume_db = -22.0 + linear_to_db(maxf(initial_gain, 0.0001))
	p0.play(0.0)


func _stop_singularity_sfx() -> void:
	_sing_sfx_playing = false
	_sing_sfx_xfading = false
	_sing_sfx_xfade_t = 0.0
	for sp in _sing_sfx_players:
		if sp != null:
			sp.stop()
			sp.volume_db = -80.0


func _update_singularity_sfx(delta: float) -> void:
	if not _sing_sfx_playing or _sing_sfx_players.size() < 2:
		return
	var gather_t := clampf(_elapsed / T_CONVERGE_END, 0.0, 1.0)
	var core_t := smoothstep(0.055, 0.90, gather_t)
	var funnel_t := clampf((_elapsed - T_CONVERGE_END) / (T_PAUSE_END - T_CONVERGE_END), 0.0, 1.0)
	var fall_fade := 1.0
	if _released and _elapsed >= T_PAUSE_END:
		var accel_now := clampf((_elapsed - T_PAUSE_END) / (T_WHITEOUT_END - T_PAUSE_END), 0.0, 1.0)
		fall_fade = 1.0 - smoothstep(0.0, 0.55, accel_now)
		if accel_now >= 0.55:
			_stop_singularity_sfx()
			return
	var master_gain := (lerpf(0.0, 0.85, core_t) + 0.15 * funnel_t) * fall_fade

	var active := _sing_sfx_players[_sing_sfx_active_idx]
	var standby_idx := 1 - _sing_sfx_active_idx
	var standby := _sing_sfx_players[standby_idx]
	var stream_len := active.stream.get_length() if active.stream != null else 0.0
	var xfade_dur := clampf(stream_len * 0.25, 0.35, 1.2)

	if not _sing_sfx_xfading and stream_len > xfade_dur * 1.5 and active.playing:
		if active.get_playback_position() >= stream_len - xfade_dur:
			_sing_sfx_xfading = true
			_sing_sfx_xfade_t = 0.0
			standby.volume_db = -80.0
			standby.play(0.0)

	if _sing_sfx_xfading:
		_sing_sfx_xfade_t = minf(1.0, _sing_sfx_xfade_t + delta / maxf(xfade_dur, 0.05))
		var out_gain := cos(_sing_sfx_xfade_t * PI * 0.5)
		var in_gain := sin(_sing_sfx_xfade_t * PI * 0.5)
		active.volume_db = -22.0 + linear_to_db(maxf(master_gain * out_gain, 0.0001))
		standby.volume_db = -22.0 + linear_to_db(maxf(master_gain * in_gain, 0.0001))
		if _sing_sfx_xfade_t >= 1.0:
			active.stop()
			active.volume_db = -80.0
			_sing_sfx_active_idx = standby_idx
			_sing_sfx_xfading = false
			_sing_sfx_xfade_t = 0.0
	else:
		active.volume_db = -22.0 + linear_to_db(maxf(master_gain, 0.0001))


func _process(delta: float) -> void:
	_time += delta
	if not _active:
		return

	if not _released:
		var desired := lerpf(_elapsed, _target_elapsed, minf(1.0, delta * 2.8))
		_elapsed = minf(desired, _elapsed + 0.28 * delta)
		if _target_elapsed >= T_PAUSE_END - 0.001 and _elapsed >= T_PAUSE_END - 0.08 and not _drop_ready_emitted:
			_elapsed = T_PAUSE_END
			_drop_ready_emitted = true
			drop_ready.emit()
	else:
		_elapsed += delta

	if not _released and _click_momentum > 0.01:
		_click_momentum = maxf(0.0, _click_momentum - delta * 0.95)
		_spawn_accum += delta * (_click_momentum * 24.0)
		while _spawn_accum >= 1.0:
			_spawn_accum -= 1.0
			_spawn_click_particle(_elapsed >= T_CONVERGE_END)
	_update_particles(delta)
	_update_ambient_particles()
	_update_spacetime_grid()
	_update_core_and_droplet()
	_update_camera()
	_update_singularity_sfx(delta)

	if _elapsed >= T_PAUSE_END:
		var accel_t := clampf((_elapsed - T_PAUSE_END) / (T_WHITEOUT_END - T_PAUSE_END), 0.0, 1.0)
		speed_blur_amount = pow(smoothstep(0.15, 1.0, accel_t), 1.6)
		if _released and _falling_sfx_player != null and _falling_sfx_player.playing:
			var fall_in := pow(clampf(accel_t / 0.28, 0.0, 1.0), 0.75)
			var fall_out := 1.0 - smoothstep(0.76, 1.0, accel_t)
			_falling_sfx_player.volume_db = -10.0 + linear_to_db(maxf(fall_in * fall_out, 0.0001))
			if accel_t >= 1.0:
				_falling_sfx_player.stop()
		if _released and _rise_sfx_player != null and _rise_sfx_player.stream != null:
			if not _rise_sfx_started and accel_t >= 0.62:
				_rise_sfx_started = true
				_rise_sfx_player.pitch_scale = 1.0
				_rise_sfx_player.volume_db = -80.0
				_rise_sfx_player.play()
			if _rise_sfx_started and _rise_sfx_player.playing:
				var vol_lin := clampf((accel_t - 0.62) / 0.04, 0.0, 1.0)
				_rise_sfx_player.volume_db = -2.0 + linear_to_db(maxf(vol_lin, 0.0001))
	else:
		speed_blur_amount = 0.0

	if _elapsed >= T_ACCEL_END:
		var wt := clampf((_elapsed - T_ACCEL_END) / (T_WHITEOUT_END - T_ACCEL_END), 0.0, 1.0)
		whiteout_amount = pow(wt, 2.4)
		if wt >= 1.0:
			_active = false
			sequence_finished.emit()
	else:
		whiteout_amount = 0.0


func _init_particles() -> void:
	var count := 200
	_particles = MultiMeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	_particles.material_override = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(0.032, 0.032, 0.032)
	mm.mesh = box
	mm.instance_count = count
	_particles.multimesh = mm
	add_child(_particles)

	_cp_active.resize(count)
	_cp_t.resize(count)
	_cp_dur.resize(count)
	_cp_angle.resize(count)
	_cp_speed.resize(count)
	_cp_start_r.resize(count)
	_cp_start_y.resize(count)
	_cp_sink_mode.resize(count)
	for i in range(count):
		_cp_active[i] = false
	_particle_rng.seed = 20261209


func _spawn_click_particle(sink_mode: bool) -> void:
	for i in range(_cp_active.size()):
		if not _cp_active[i]:
			_cp_active[i] = true
			_cp_t[i] = 0.0
			_cp_sink_mode[i] = sink_mode
			_cp_angle[i] = _particle_rng.randf_range(0.0, TAU)
			_cp_speed[i] = _particle_rng.randf_range(0.70, 1.35)
			if sink_mode:
				_cp_dur[i] = _particle_rng.randf_range(1.25, 1.85)
				_cp_start_r[i] = _particle_rng.randf_range(1.4, 3.2)
				_cp_start_y[i] = _particle_rng.randf_range(0.25, 1.55)
			else:
				_cp_dur[i] = _particle_rng.randf_range(1.05, 1.65)
				_cp_start_r[i] = _particle_rng.randf_range(1.6, 4.2)
				_cp_start_y[i] = _particle_rng.randf_range(-1.2, 1.7)
			return


func _update_particles(delta: float) -> void:
	if _particles == null:
		return
	var fade_after := 1.0 - smoothstep(T_PAUSE_END, T_PAUSE_END + 0.8, _elapsed) if _released else 1.0
	_particles.visible = fade_after > 0.01
	if not _particles.visible:
		return

	var mm := _particles.multimesh
	var depth := _get_funnel_depth()
	var sink_y := _get_funnel_center_y()
	for i in range(mm.instance_count):
		if not _cp_active[i]:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			mm.set_instance_color(i, Color(0, 0, 0, 0))
			continue
		_cp_t[i] += delta / maxf(_cp_dur[i], 0.1)
		if _cp_t[i] >= 1.0:
			_cp_active[i] = false
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			mm.set_instance_color(i, Color(0, 0, 0, 0))
			continue
		var t := _cp_t[i]
		_cp_angle[i] -= delta * (0.75 + t * 1.85) * _cp_speed[i]
		var r := lerpf(_cp_start_r[i], 0.02, pow(t, 1.38))
		var h: float
		if _cp_sink_mode[i]:
			var funnel_y := _eval_funnel_y(r, depth)
			h = lerpf(_cp_start_y[i], funnel_y, smoothstep(0.04, 0.48, t))
			h = lerpf(h, sink_y, smoothstep(0.78, 1.0, t))
		else:
			h = lerpf(_cp_start_y[i], sink_y, pow(t, 1.45))
		var pos := Vector3(cos(_cp_angle[i]) * r, h, sin(_cp_angle[i]) * r)
		var s := lerpf(0.65, 1.15, sin(t * PI)) * fade_after
		var alpha := clampf(smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.84, 1.0, t)) * fade_after, 0.0, 1.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), pos))
		mm.set_instance_color(i, Color(0.96, 0.98, 1.0, alpha))


func _init_ambient_particles() -> void:
	var count := 750
	_ambient_particles = MultiMeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	_ambient_particles.material_override = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(0.022, 0.022, 0.022)
	mm.mesh = box
	mm.instance_count = count
	_ambient_particles.multimesh = mm
	add_child(_ambient_particles)

	_ambient_base_pos.clear()
	_ambient_phases.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 445566
	for i in range(count):
		var ang := rng.randf_range(0.0, TAU)
		var rad := rng.randf_range(0.45, 3.6)
		var y := rng.randf_range(-280.0, 3.2)
		_ambient_base_pos.append(Vector3(cos(ang) * rad, y, sin(ang) * rad))
		_ambient_phases[i] = rng.randf_range(0.0, TAU)

	_ambient_line_mesh = ImmediateMesh.new()
	_ambient_lines = MeshInstance3D.new()
	_ambient_lines.mesh = _ambient_line_mesh
	var line_mat := StandardMaterial3D.new()
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	line_mat.vertex_color_use_as_albedo = true
	_ambient_lines.material_override = line_mat
	add_child(_ambient_lines)


func _update_ambient_particles() -> void:
	if _ambient_particles == null:
		return
	var ambient_fade := smoothstep(T_CONVERGE_END * 0.35, T_CONVERGE_END, _elapsed)
	if ambient_fade <= 0.005:
		_ambient_particles.visible = false
		if _ambient_lines != null:
			_ambient_lines.visible = false
		return
	_ambient_particles.visible = true
	var mm := _ambient_particles.multimesh
	var accel_t := clampf((_elapsed - T_PAUSE_END) / (T_WHITEOUT_END - T_PAUSE_END), 0.0, 1.0)
	var streak_y := 1.0 + pow(accel_t, 2.5) * 42.0
	var cam_y := _camera.position.y if _camera != null else 0.0
	var near_positions: Array[Vector3] = []
	var near_alphas: PackedFloat32Array = PackedFloat32Array()

	for i in range(mm.instance_count):
		var base := _ambient_base_pos[i]
		var drift := Vector3(sin(_time * 0.4 + _ambient_phases[i]) * 0.06, cos(_time * 0.35 + _ambient_phases[i]) * 0.06, 0.0)
		var pos := base + drift
		var alpha := clampf(0.35 + 0.30 * sin(_time * 1.4 + _ambient_phases[i]), 0.1, 0.85) * ambient_fade
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.0, streak_y, 1.0)), pos))
		mm.set_instance_color(i, Color(0.88, 0.94, 1.0, alpha))
		if absf(pos.y - cam_y) < 11.0:
			near_positions.append(pos)
			near_alphas.append(alpha)

	if _ambient_lines == null or _ambient_line_mesh == null:
		return
	_ambient_line_mesh.clear_surfaces()
	var has_lines := false
	var max_dist := 1.75
	var n := near_positions.size()
	for i in range(n):
		var p_i := near_positions[i]
		var best_j := -1
		var best_dist := max_dist
		for j in range(i + 1, n):
			var dist := p_i.distance_to(near_positions[j])
			if dist < best_dist:
				best_dist = dist
				best_j = j
		if best_j >= 0:
			var dist_alpha := 1.0 - smoothstep(max_dist * 0.40, max_dist, best_dist)
			var line_alpha := minf(near_alphas[i], near_alphas[best_j]) * dist_alpha * 0.55
			if line_alpha > 0.01:
				if not has_lines:
					_ambient_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
					has_lines = true
				var col := Color(0.85, 0.94, 1.0, line_alpha)
				_ambient_line_mesh.surface_set_color(col)
				_ambient_line_mesh.surface_add_vertex(p_i)
				_ambient_line_mesh.surface_set_color(col)
				_ambient_line_mesh.surface_add_vertex(near_positions[best_j])
	if has_lines:
		_ambient_line_mesh.surface_end()
	_ambient_lines.visible = has_lines


func _init_spacetime_grid() -> void:
	_funnel_surface_mesh = ImmediateMesh.new()
	_funnel_surface = MeshInstance3D.new()
	_funnel_surface.mesh = _funnel_surface_mesh
	_funnel_surface_mat = StandardMaterial3D.new()
	_funnel_surface_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_funnel_surface_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_funnel_surface_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_funnel_surface_mat.render_priority = -1
	_funnel_surface_mat.vertex_color_use_as_albedo = true
	_funnel_surface.material_override = _funnel_surface_mat
	add_child(_funnel_surface)

	_grid_line_mesh = ImmediateMesh.new()
	_grid_lines = MeshInstance3D.new()
	_grid_lines.mesh = _grid_line_mesh
	_grid_line_mat = StandardMaterial3D.new()
	_grid_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_grid_line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_grid_line_mat.render_priority = -1
	_grid_line_mat.vertex_color_use_as_albedo = true
	_grid_lines.material_override = _grid_line_mat
	add_child(_grid_lines)


func _get_funnel_depth() -> float:
	if _elapsed < T_CONVERGE_END:
		return 0.0
	var stretch_t := clampf((_elapsed - T_CONVERGE_END) / (T_STRETCH_END - T_CONVERGE_END), 0.0, 1.0)
	var stretch := smoothstep(0.0, 1.0, pow(stretch_t, 1.65))
	var depth := lerpf(0.0, 10.50, stretch)
	if _elapsed > T_PAUSE_END:
		var dt := _elapsed - T_PAUSE_END
		depth *= exp(-dt * 3.6) * cos(dt * 11.0)
	return depth


func _get_funnel_center_y() -> float:
	return -_get_funnel_depth()


func _eval_funnel_y(r: float, depth: float) -> float:
	if depth <= 0.0001:
		return 0.0
	var main_well := exp(-pow(r / 0.72, 1.35))
	var tip_pinch := 0.42 * exp(-pow(r / 0.20, 1.6))
	return -depth * ((main_well + tip_pinch) / 1.42)


func _update_spacetime_grid() -> void:
	var grid_t := smoothstep(0.10, 0.98, _elapsed / T_CONVERGE_END)
	if grid_t <= 0.005:
		_grid_lines.visible = false
		_funnel_surface.visible = false
		return

	_grid_lines.visible = true
	_funnel_surface.visible = true
	var depth := _get_funnel_depth()
	var n := 24
	var half_extent := 2.05
	var max_r := 2.05
	var reveal_front := lerpf(0.0, max_r * 1.4, grid_t)

	# Precompute (n+1) x (n+1) Cartesian grid positions & alphas
	var stride := n + 1
	var pts: Array[Vector3] = []
	var surf_alphas: PackedFloat32Array = PackedFloat32Array()
	var line_alphas: PackedFloat32Array = PackedFloat32Array()
	pts.resize(stride * stride)
	surf_alphas.resize(stride * stride)
	line_alphas.resize(stride * stride)

	for iz in range(stride):
		var z := lerpf(-half_extent, half_extent, float(iz) / float(n))
		for ix in range(stride):
			var x := lerpf(-half_extent, half_extent, float(ix) / float(n))
			var r := sqrt(x * x + z * z)
			var y := _eval_funnel_y(r, depth)
			var idx := iz * stride + ix
			pts[idx] = Vector3(x, y, z)
			var rad_reveal := clampf((reveal_front - r) / 0.85, 0.0, 1.0) * grid_t
			var edge_fade := 1.0 - smoothstep(max_r * 0.55, max_r, r)
			surf_alphas[idx] = edge_fade * rad_reveal * 0.24
			line_alphas[idx] = edge_fade * rad_reveal * 0.26

	# Funnel surface triangles
	_funnel_surface_mesh.clear_surfaces()
	var has_surf_verts := false
	for iz in range(n):
		for ix in range(n):
			var i00 := iz * stride + ix
			var i10 := iz * stride + (ix + 1)
			var i01 := (iz + 1) * stride + ix
			var i11 := (iz + 1) * stride + (ix + 1)
			var a00 := surf_alphas[i00]
			var a10 := surf_alphas[i10]
			var a01 := surf_alphas[i01]
			var a11 := surf_alphas[i11]
			if a00 <= 0.002 and a10 <= 0.002 and a01 <= 0.002 and a11 <= 0.002:
				continue
			if not has_surf_verts:
				_funnel_surface_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				has_surf_verts = true
			_funnel_surface_mesh.surface_set_color(Color(0.14, 0.17, 0.24, a00))
			_funnel_surface_mesh.surface_add_vertex(pts[i00])
			_funnel_surface_mesh.surface_set_color(Color(0.14, 0.17, 0.24, a10))
			_funnel_surface_mesh.surface_add_vertex(pts[i10])
			_funnel_surface_mesh.surface_set_color(Color(0.14, 0.17, 0.24, a11))
			_funnel_surface_mesh.surface_add_vertex(pts[i11])

			_funnel_surface_mesh.surface_set_color(Color(0.14, 0.17, 0.24, a00))
			_funnel_surface_mesh.surface_add_vertex(pts[i00])
			_funnel_surface_mesh.surface_set_color(Color(0.14, 0.17, 0.24, a11))
			_funnel_surface_mesh.surface_add_vertex(pts[i11])
			_funnel_surface_mesh.surface_set_color(Color(0.14, 0.17, 0.24, a01))
			_funnel_surface_mesh.surface_add_vertex(pts[i01])
	if has_surf_verts:
		_funnel_surface_mesh.surface_end()
	_funnel_surface.visible = has_surf_verts

	# Cartesian grid lines (every 2nd subdivision for clean spacing, curved smoothly across all steps)
	_grid_line_mesh.clear_surfaces()
	var has_line_verts := false
	var line_step := 2
	var y_off := Vector3(0.0, 0.004, 0.0)
	for iz in range(0, stride, line_step):
		for ix in range(n):
			var i0 := iz * stride + ix
			var i1 := iz * stride + (ix + 1)
			if line_alphas[i0] <= 0.002 and line_alphas[i1] <= 0.002:
				continue
			if not has_line_verts:
				_grid_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
				has_line_verts = true
			_grid_line_mesh.surface_set_color(Color(0.80, 0.87, 0.98, line_alphas[i0]))
			_grid_line_mesh.surface_add_vertex(pts[i0] + y_off)
			_grid_line_mesh.surface_set_color(Color(0.80, 0.87, 0.98, line_alphas[i1]))
			_grid_line_mesh.surface_add_vertex(pts[i1] + y_off)

	for ix in range(0, stride, line_step):
		for iz in range(n):
			var i0 := iz * stride + ix
			var i1 := (iz + 1) * stride + ix
			if line_alphas[i0] <= 0.002 and line_alphas[i1] <= 0.002:
				continue
			if not has_line_verts:
				_grid_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
				has_line_verts = true
			_grid_line_mesh.surface_set_color(Color(0.80, 0.87, 0.98, line_alphas[i0]))
			_grid_line_mesh.surface_add_vertex(pts[i0] + y_off)
			_grid_line_mesh.surface_set_color(Color(0.80, 0.87, 0.98, line_alphas[i1]))
			_grid_line_mesh.surface_add_vertex(pts[i1] + y_off)
	if has_line_verts:
		_grid_line_mesh.surface_end()
	_grid_lines.visible = has_line_verts


func _init_core_and_droplet() -> void:
	_core_mat = StandardMaterial3D.new()
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_core_mat.render_priority = 2
	_core_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)

	var core_sphere := SphereMesh.new()
	core_sphere.radius = 0.045
	core_sphere.height = 0.090
	core_sphere.radial_segments = 12
	core_sphere.rings = 8
	_core_orb = MeshInstance3D.new()
	_core_orb.mesh = core_sphere
	_core_orb.material_override = _core_mat
	add_child(_core_orb)

	_droplet_mat = StandardMaterial3D.new()
	_droplet_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_droplet_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_droplet_mat.render_priority = 2
	_droplet_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)

	_droplet_imm = ImmediateMesh.new()
	_droplet_mesh_inst = MeshInstance3D.new()
	_droplet_mesh_inst.mesh = _droplet_imm
	_droplet_mesh_inst.material_override = _droplet_mat
	add_child(_droplet_mesh_inst)

	var glow_shader := Shader.new()
	glow_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled;
uniform float intensity = 1.0;
uniform float time_sec = 0.0;
uniform float blur_stretch = 0.0;
void vertex() {
	MODELVIEW_MATRIX = mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		VIEW_MATRIX * MODEL_MATRIX[3]
	);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	vec2 p_core = vec2(p.x * 1.75, p.y * 3.00);
	p_core.y /= (1.0 + blur_stretch * 1.45);
	float r = length(p_core);
	float core = exp(-r * r * 26.0) * 1.45;
	float bloom = exp(-r * 3.0) * 0.72;
	vec2 p_corona = vec2(p.x * 1.05, p.y * 1.98);
	p_corona.y /= (1.0 + blur_stretch * 0.85);
	float corona = exp(-length(p_corona) * 1.45) * 0.58 * smoothstep(1.0, 0.06, length(vec2(p.x, p.y * 1.58)));
	float beam_flicker = 0.72 + 0.14 * sin(time_sec * 28.0) + 0.10 * sin(time_sec * 47.0 + 1.1) + 0.07 * sin(time_sec * 73.0 + 2.4) + 0.05 * sin(time_sec * 16.0 + 0.4);
	float ray_v = exp(-abs(p.x) * 24.0) * exp(-pow(abs(p.y) * 1.35, 1.45)) * (1.10 + blur_stretch * 0.90) * beam_flicker * smoothstep(1.0, 0.45, abs(p.y));
	float ray_root = exp(-abs(p.x) * 34.0) * exp(-abs(p.y) * 4.4) * 1.15;
	float shimmer = 0.92 + 0.08 * sin(time_sec * 6.5 + atan(p_core.y, p_core.x) * 4.0);
	float raw_val = (core + bloom + corona + ray_v) * shimmer * intensity;
	float val = clamp(raw_val, 0.0, 1.0);
	float white_hot = smoothstep(0.35, 1.05, (core + ray_root) * intensity);
	vec3 corona_col = vec3(0.05, 0.22, 0.88);
	vec3 mid_col = vec3(0.26, 0.68, 1.0);
	vec3 glow_col = mix(corona_col, mid_col, smoothstep(0.06, 0.52, raw_val));
	ALBEDO = mix(glow_col, vec3(1.0, 1.0, 1.0), white_hot);
	ALPHA = val * smoothstep(1.0, 0.78, abs(p.x)) * smoothstep(1.0, 0.55, abs(p.y));
}
"""
	_glow_halo_mat = ShaderMaterial.new()
	_glow_halo_mat.render_priority = 3
	_glow_halo_mat.shader = glow_shader
	_glow_halo_mat.set_shader_parameter("intensity", 0.0)
	_glow_halo_mat.set_shader_parameter("time_sec", 0.0)
	_glow_halo_mat.set_shader_parameter("blur_stretch", 0.0)

	var halo_quad := QuadMesh.new()
	halo_quad.size = Vector2(4.6, 7.6)
	_glow_halo = MeshInstance3D.new()
	_glow_halo.mesh = halo_quad
	_glow_halo.material_override = _glow_halo_mat
	add_child(_glow_halo)


func _get_droplet_y() -> float:
	var swell := smoothstep(T_CONVERGE_END + 1.0, T_STRETCH_END, _elapsed)
	if _elapsed <= T_PAUSE_END:
		return _get_funnel_center_y() - 0.16 * swell
	var t_drop := clampf((_elapsed - T_PAUSE_END) / (T_WHITEOUT_END - T_PAUSE_END), 0.0, 1.0)
	# Strictly monotonic acceleration from pinch-off to whiteout (never decelerates)
	var fall_dist := t_drop * 64.0 + pow(t_drop, 2.0) * 48.0 + pow(t_drop, 3.2) * 115.0
	return -10.50 - 0.16 - fall_dist


func _update_core_and_droplet() -> void:
	var gather_t := clampf(_elapsed / T_CONVERGE_END, 0.0, 1.0)
	var funnel_t := clampf((_elapsed - T_CONVERGE_END) / (T_PAUSE_END - T_CONVERGE_END), 0.0, 1.0)
	var drop_t := clampf((_elapsed - T_PAUSE_END) / (T_WHITEOUT_END - T_PAUSE_END), 0.0, 1.0)

	var funnel_y := _get_funnel_center_y()
	var core_t := smoothstep(0.055, 0.90, gather_t)
	_core_orb.visible = (_elapsed < T_PAUSE_END + 0.2) and (core_t > 0.005)
	if _core_orb.visible:
		var pulse := 1.0 + 0.06 * sin(_time * 8.0)
		var core_s := lerpf(0.04, 0.85, core_t) * pulse
		_core_orb.scale = Vector3.ONE * core_s
		_core_orb.position = Vector3(0.0, funnel_y, 0.0)
		var core_fade := 1.0 - smoothstep(T_STRETCH_END, T_PAUSE_END + 0.2, _elapsed)
		_core_mat.albedo_color = Color(1.0, 1.0, 1.0, clampf(core_t * 0.95, 0.0, 0.85) * core_fade)

	# Droplet forms as a teardrop at the funnel tip, holds taut, pinches off, and relaxes into a sphere
	var show_drop := _elapsed >= T_CONVERGE_END + 1.0
	_droplet_mesh_inst.visible = show_drop
	_glow_halo.visible = true
	_glow_halo_mat.set_shader_parameter("time_sec", _time)
	if show_drop:
		var swell := smoothstep(T_CONVERGE_END + 1.0, T_STRETCH_END, _elapsed)
		var drop_y := _get_droplet_y()
		var teardrop_factor := 1.0 - smoothstep(0.04, 0.26, drop_t)
		var tension_tremble := 0.0
		if _elapsed >= T_STRETCH_END and _elapsed < T_PAUSE_END:
			tension_tremble = sin(_time * 28.0) * 0.03
		var wobble := 1.0 + tension_tremble + (sin(drop_t * 36.0) * exp(-drop_t * 12.0) * 0.14 if _elapsed > T_PAUSE_END else 0.0)
		var base_rad := lerpf(0.038, 0.105, swell)
		_rebuild_droplet_mesh(base_rad, teardrop_factor, wobble)
		_droplet_mesh_inst.position = Vector3(0.0, drop_y, 0.0)
		_droplet_mesh_inst.scale = Vector3.ONE

		var base_glow := lerpf(0.65, 0.88, funnel_t)
		var glow_t := clampf((drop_t - 0.42) / 0.58, 0.0, 1.0)
		var glow_boost := pow(glow_t, 3.2)
		_glow_halo.position = Vector3(0.0, drop_y, 0.0)
		var halo_s := lerpf(0.72, 0.90, funnel_t) + glow_boost * 4.8
		_glow_halo.scale = Vector3.ONE * halo_s
		_glow_halo_mat.set_shader_parameter("intensity", base_glow + glow_boost * 5.0)
		_glow_halo_mat.set_shader_parameter("blur_stretch", speed_blur_amount)
	else:
		var gather_glow := smoothstep(0.055, 0.90, gather_t)
		_glow_halo.visible = gather_glow > 0.005
		_glow_halo.position = Vector3(0.0, funnel_y, 0.0)
		_glow_halo.scale = Vector3.ONE * lerpf(0.16, 0.72, gather_glow)
		_glow_halo_mat.set_shader_parameter("intensity", lerpf(0.0, 0.65, pow(gather_glow, 1.15)))
		_glow_halo_mat.set_shader_parameter("blur_stretch", 0.0)


func _rebuild_droplet_mesh(base_rad: float, teardrop_factor: float, wobble: float) -> void:
	if _droplet_imm == null:
		return
	var rings := 18
	var segs := 24
	var ring_r: PackedFloat32Array = PackedFloat32Array()
	var ring_y: PackedFloat32Array = PackedFloat32Array()
	ring_r.resize(rings + 1)
	ring_y.resize(rings + 1)

	for ri in range(rings + 1):
		var theta := PI * float(ri) / float(rings)
		var r_sph := sin(theta) * base_rad
		var y_sph := -cos(theta) * base_rad
		var upper_t := 1.0 - cos(theta * 0.5)
		var r_tear := sin(theta) * pow(cos(theta * 0.5), 0.78) * 1.28 * base_rad
		var y_tear := (-cos(theta) * 1.10 + pow(upper_t, 2.1) * 1.45) * base_rad
		ring_r[ri] = lerpf(r_sph, r_tear, teardrop_factor) / sqrt(maxf(wobble, 0.5))
		ring_y[ri] = lerpf(y_sph, y_tear, teardrop_factor) * wobble

	_droplet_imm.clear_surfaces()
	_droplet_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for ri in range(rings):
		var r0 := ring_r[ri]
		var r1 := ring_r[ri + 1]
		var y0 := ring_y[ri]
		var y1 := ring_y[ri + 1]
		for si in range(segs):
			var a0 := (TAU / float(segs)) * float(si)
			var a1 := (TAU / float(segs)) * float(si + 1)
			var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p01 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p10 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			_droplet_imm.surface_add_vertex(p00)
			_droplet_imm.surface_add_vertex(p11)
			_droplet_imm.surface_add_vertex(p10)
			_droplet_imm.surface_add_vertex(p00)
			_droplet_imm.surface_add_vertex(p01)
			_droplet_imm.surface_add_vertex(p11)
	_droplet_imm.surface_end()


func _update_camera() -> void:
	if _camera == null:
		return
	var p1 := smoothstep(0.0, T_CONVERGE_END, _elapsed)
	var catch_t := clampf((_elapsed - T_CONVERGE_END) / (T_CATCHUP_END - T_CONVERGE_END), 0.0, 1.0)
	var cam_lag := smoothstep(0.0, 1.0, pow(catch_t, 2.2))
	var p_accel := clampf((_elapsed - T_PAUSE_END) / (T_WHITEOUT_END - T_PAUSE_END), 0.0, 1.0)

	var light_y := _get_droplet_y()
	var pos_a := Vector3(0.0, -0.15, 3.9)
	var pos_b := Vector3(0.70, 1.25, 3.70)
	var pause_pos := Vector3(0.45, -10.66 + 0.35, 3.20)
	var pause_look := Vector3(0.0, -10.66, 0.0)

	var cam_pos := pos_a.lerp(pos_b, p1)
	var look_target := Vector3.ZERO
	var fov := lerpf(_start_cam_fov if _has_start_cam else 61.9, 58.0, p1)

	if _elapsed < T_CONVERGE_END and _has_start_cam:
		var target_b := Transform3D(Basis.looking_at((Vector3.ZERO - pos_b).normalized(), Vector3.UP), pos_b)
		_camera.global_transform = _start_cam_transform.interpolate_with(target_b, p1)
		_camera.fov = fov
		return

	if _elapsed >= T_CONVERGE_END and _elapsed < T_CATCHUP_END:
		# Funnel stretches down faster than the camera, which then catches up by T_CATCHUP_END
		cam_pos = pos_b.lerp(pause_pos, cam_lag)
		look_target = Vector3.ZERO.lerp(pause_look, cam_lag)
		fov = lerpf(58.0, 54.0, cam_lag)
	elif _elapsed >= T_CATCHUP_END and _elapsed < T_PAUSE_END:
		# Tense beat before pinch-off
		cam_pos = pause_pos
		look_target = pause_look
		fov = 54.0
	elif _elapsed >= T_PAUSE_END:
		# Briefly lag behind, then dive fast to re-frame the droplet and ease parabolically into center
		var catch_u := clampf((p_accel - 0.015) / 0.38, 0.0, 1.0)
		var catch_drop := 1.0 - pow(1.0 - catch_u, 3.4)
		var track_x := lerpf(0.45, 0.18, smoothstep(0.0, 0.85, p_accel))
		var track_y_off := lerpf(0.35, 0.12, smoothstep(0.0, 0.65, p_accel))
		var track_z := lerpf(3.20, 2.20, smoothstep(0.0, 0.90, p_accel))
		var target_cam := Vector3(track_x, light_y + track_y_off, track_z)
		cam_pos = pause_pos.lerp(target_cam, catch_drop)
		look_target = pause_look.lerp(Vector3(0.0, light_y, 0.0), catch_drop)
		fov = 54.0 + pow(p_accel, 1.4) * 14.0

		var shake_amp := pow(p_accel, 2.0) * 0.11
		cam_pos += Vector3(
			sin(_time * 57.0) * shake_amp + sin(_time * 103.0) * shake_amp * 0.45,
			cos(_time * 63.0) * shake_amp * 0.85 + cos(_time * 111.0) * shake_amp * 0.35,
			sin(_time * 41.0) * shake_amp * 0.30
		)

	_camera.position = cam_pos
	_camera.look_at(look_target, Vector3.UP)
	_camera.fov = fov
