extends Node3D
class_name PitchDrop3D
## Low-poly, low-texture 3D scene representing the pitch drop experiment.

signal exit_cutscene_finished
signal warp_cutscene_finished
signal intro_cutscene_finished

@export_range(0.0, 1.0) var drop_progress: float = 0.25:
	set(value):
		drop_progress = clampf(value, 0.0, 1.0)
		if is_node_ready():
			_update_drop_geometry()

@onready var _camera: Camera3D = %Camera3D
@onready var _pitch_neck: MeshInstance3D = %PitchNeck
@onready var _pitch_bulb: MeshInstance3D = %PitchBulb
@onready var _pitch_pool: MeshInstance3D = %PitchPool
@onready var _back_wall: MeshInstance3D = %BackWall
@onready var _table_floor: MeshInstance3D = %TableFloor
@onready var _room_floor: MeshInstance3D = %RoomFloor
@onready var _stand_base: MeshInstance3D = %StandBase
@onready var _stand_rod: MeshInstance3D = %StandRod
@onready var _clamp_arm: MeshInstance3D = %ClampArm
@onready var _facility_props: FacilityProps3D = %FacilityProps

var _cam_time: float = 0.0
var _base_cam_pos: Vector3
var _base_cam_rot: Vector3
var _start_cam_global_pos: Vector3
var _last_built_progress: float = -1.0
var _detached_mesh: ArrayMesh

var _door_hinge: Node3D
var _door_handle_pivot: Node3D
var _space_backdrop: Node3D
var _space_stars: MultiMeshInstance3D
var _star_base_pos: Array[Vector3] = []
var _star_scales: PackedFloat32Array = PackedFloat32Array()
var _orbit_debris: MultiMeshInstance3D
var _debris_base_pos: Array[Vector3] = []
var _debris_scales: PackedFloat32Array = PackedFloat32Array()
var _debris_speeds: PackedFloat32Array = PackedFloat32Array()
var _passing_rock: MeshInstance3D
var _orbit_time: float = 0.0
var _walk_dist: float = 0.0
var _walk_bob_weight: float = 0.0
var _prev_cam_xz: Vector2 = Vector2.ZERO
var _exit_cutscene_active: bool = false
var _exit_cutscene_completed: bool = false
var _exit_cutscene_t: float = 0.0
const EXIT_CUTSCENE_DURATION := 19.5

var _intro_cutscene_active: bool = false
var _intro_standing_active: bool = false
var _intro_standing_t: float = 0.0
const INTRO_STAND_DURATION := 5.10
var _intro_lay_pos: Vector3 = Vector3(0.12, -0.45, 3.85)
var _intro_lay_quat: Quaternion = Quaternion.IDENTITY
var _base_cam_quat: Quaternion = Quaternion.IDENTITY
var _idle_sway_blend: float = 1.0

var _warp_active: bool = false
var _warp_completed: bool = false
var _warp_t: float = 0.0
const WARP_CUTSCENE_DURATION := 9.2
var _room_visible: bool = true
var _warp_start_pos: Vector3 = Vector3.ZERO
var _warp_start_rot: Vector3 = Vector3.ZERO
var _warp_streaks: MultiMeshInstance3D
var _warp_streak_mat: StandardMaterial3D
var _warp_streak_positions: Array[Vector3] = []
var _warp_flash_quad: MeshInstance3D
var _warp_flash_mat: StandardMaterial3D
var _space_star_mat: StandardMaterial3D
var _warp_audio_player: AudioStreamPlayer
var _warp_sfx_stream: AudioStream
var _flyby_audio_player: AudioStreamPlayer
var _flyby_sfx_stream: AudioStream
var _flyby_sfx_triggered: bool = false
var _door_audio_player: AudioStreamPlayer
var _door_sfx_stream: AudioStream
var _door_sfx_triggered: bool = false
var _walking_audio_player: AudioStreamPlayer
var _walking_sfx_stream: AudioStream
var _brownnoise_audio_player: AudioStreamPlayer
var _brownnoise_stream: AudioStream
var _brownnoise_tween: Tween
var _brownnoise_base_db: float = -16.0


func set_facility_owned(facility_id: String, owned: bool) -> void:
	set_facility_count(facility_id, 1 if owned else 0)


func set_facility_count(facility_id: String, count: int) -> void:
	if _facility_props != null:
		_facility_props.set_facility_count(facility_id, count)


func set_speed_multiplier(speed: float) -> void:
	if _facility_props != null:
		_facility_props.speed_multiplier = speed


func make_camera_current() -> void:
	if _camera != null:
		_camera.make_current()
	var env_node := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node != null and get_viewport() != null and get_viewport().world_3d != null:
		get_viewport().world_3d.environment = env_node.environment


func _ready() -> void:
	_camera.look_at(Vector3(0.0, 0.85, 0.0), Vector3.UP)
	_base_cam_pos = _camera.position
	_base_cam_rot = _camera.rotation
	_base_cam_quat = _camera.quaternion
	_start_cam_global_pos = _camera.global_position
	prepare_intro_ceiling_pose()
	_detached_mesh = _create_revolved_mesh([
		Vector2(0.15, 0.0),
		Vector2(0.10, 0.035),
		Vector2(0.04, 0.078),
		Vector2(-0.02, 0.108),
		Vector2(-0.07, 0.104),
		Vector2(-0.11, 0.072),
		Vector2(-0.13, 0.0),
	], 10)
	_apply_low_res_textures()
	_build_exit_door()
	if _facility_props != null and _door_hinge != null:
		_facility_props.attach_calendars_to_door(_door_hinge)
	_update_drop_geometry()
	_setup_flyby_audio()
	_setup_door_audio()
	_setup_walking_audio()
	_setup_brownnoise_audio()
	_setup_warp_audio()


func start_exit_cutscene() -> void:
	if _exit_cutscene_active:
		return
	_exit_cutscene_active = true
	_exit_cutscene_completed = false
	_exit_cutscene_t = 0.0
	_flyby_sfx_triggered = false
	if _flyby_audio_player != null:
		_flyby_audio_player.stop()
	_door_sfx_triggered = false
	if _door_audio_player != null:
		_door_audio_player.stop()
	if _walking_audio_player != null:
		_walking_audio_player.stop()
	_orbit_time = 0.0
	_walk_dist = 0.0
	_walk_bob_weight = 0.0
	_prev_cam_xz = Vector2(_start_cam_global_pos.x, _start_cam_global_pos.z)
	if _space_backdrop != null:
		_space_backdrop.visible = true
	if _passing_rock != null:
		_passing_rock.visible = false


func jump_to_post_cutscene_state() -> void:
	_warp_active = false
	_warp_completed = false
	_warp_t = 0.0
	if _warp_streaks != null:
		_warp_streaks.visible = false
	if _warp_flash_quad != null:
		_warp_flash_quad.visible = false
	if _warp_audio_player != null:
		_warp_audio_player.stop()
	_flyby_sfx_triggered = false
	if _flyby_audio_player != null:
		_flyby_audio_player.stop()
	_door_sfx_triggered = false
	if _door_audio_player != null:
		_door_audio_player.stop()
	if _walking_audio_player != null:
		_walking_audio_player.stop()
	if _brownnoise_tween != null and _brownnoise_tween.is_running():
		_brownnoise_tween.kill()
	if _brownnoise_audio_player != null:
		_brownnoise_audio_player.stop()
	if _camera != null:
		_camera.fov = 56.5
	_exit_cutscene_active = true
	_exit_cutscene_completed = true
	_exit_cutscene_t = 1.0
	_orbit_time = 0.0
	_walk_dist = 0.0
	_walk_bob_weight = 0.0
	set_room_visible(false)
	if _door_hinge != null:
		_door_hinge.visible = true
	var env_node := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node != null and env_node.environment != null:
		env_node.environment.fog_density = 0.026
	if _space_backdrop != null:
		_space_backdrop.visible = true
	if _space_stars != null:
		_space_stars.visible = true
	if _space_star_mat != null:
		_space_star_mat.albedo_color.a = 1.0
	if _passing_rock != null:
		_passing_rock.visible = false
	_update_exit_cutscene(0.0)


func start_supernova_warp_cutscene() -> void:
	_exit_cutscene_active = false
	_warp_active = true
	_warp_completed = false
	_warp_t = 0.0
	_warp_start_pos = _camera.global_position
	_warp_start_rot = _camera.global_rotation
	_init_warp_effects()
	if _warp_streaks != null:
		_warp_streaks.visible = true
	if _warp_flash_quad != null:
		_warp_flash_quad.visible = false


func reset_exit_cutscene() -> void:
	_exit_cutscene_active = false
	_exit_cutscene_completed = false
	_exit_cutscene_t = 0.0
	_flyby_sfx_triggered = false
	if _flyby_audio_player != null:
		_flyby_audio_player.stop()
	_door_sfx_triggered = false
	if _door_audio_player != null:
		_door_audio_player.stop()
	if _walking_audio_player != null:
		_walking_audio_player.stop()
	if _brownnoise_tween != null and _brownnoise_tween.is_running():
		_brownnoise_tween.kill()
	if _brownnoise_audio_player != null:
		_brownnoise_audio_player.stop()
	_warp_active = false
	_warp_completed = false
	_warp_t = 0.0
	_orbit_time = 0.0
	set_room_visible(true)
	if _door_hinge != null:
		_door_hinge.visible = true
	if _warp_streaks != null:
		_warp_streaks.visible = false
	if _warp_flash_quad != null:
		_warp_flash_quad.visible = false
	if _warp_audio_player != null:
		_warp_audio_player.stop()
	_flyby_sfx_triggered = false
	if _flyby_audio_player != null:
		_flyby_audio_player.stop()
	_door_sfx_triggered = false
	if _door_audio_player != null:
		_door_audio_player.stop()
	if _walking_audio_player != null:
		_walking_audio_player.stop()
	if _brownnoise_tween != null and _brownnoise_tween.is_running():
		_brownnoise_tween.kill()
	if _brownnoise_audio_player != null:
		_brownnoise_audio_player.stop()
	var env_node := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node != null and env_node.environment != null:
		env_node.environment.fog_density = 0.026
	if _door_hinge != null:
		_door_hinge.rotation.y = 0.0
	if _door_handle_pivot != null:
		_door_handle_pivot.rotation.z = 0.0
	if _space_backdrop != null:
		_space_backdrop.visible = false
	if _space_stars != null:
		_space_stars.visible = true
	if _space_star_mat != null:
		_space_star_mat.albedo_color.a = 1.0
	if _passing_rock != null:
		_passing_rock.visible = false
	if _camera != null:
		_camera.fov = 56.5
		_camera.position = _base_cam_pos
		_camera.rotation = _base_cam_rot


func set_room_visible(show_room: bool) -> void:
	_room_visible = show_room
	var env_room := get_node_or_null("EnvironmentRoom")
	if env_room != null:
		for child in env_room.get_children():
			if child != _space_backdrop and child != _back_wall and child is Node3D:
				(child as Node3D).visible = show_room
	var apparatus := get_node_or_null("Apparatus") as Node3D
	if apparatus != null:
		apparatus.visible = show_room
	var lab_spot := get_node_or_null("LabSpotLight") as Light3D
	if lab_spot != null:
		lab_spot.visible = show_room
	var drop_light := get_node_or_null("DropHighlightLight") as Light3D
	if drop_light != null:
		drop_light.visible = show_room
	if _facility_props != null:
		_facility_props.visible = show_room


func get_door_hinge() -> Node3D:
	return _door_hinge


func get_camera_global_position() -> Vector3:
	return _camera.global_position if _camera != null else Vector3.ZERO


func get_camera_global_rotation() -> Vector3:
	return _camera.global_rotation if _camera != null else Vector3.ZERO


func get_camera_fov() -> float:
	return _camera.fov if _camera != null else 56.5


func _process(delta: float) -> void:
	_cam_time += delta
	if _warp_active:
		_update_warp_cutscene(delta)
		return
	if _exit_cutscene_active:
		_update_exit_cutscene(delta)
		return
	if _intro_cutscene_active:
		_update_intro_cutscene(delta)
		return

	_idle_sway_blend = minf(1.0, _idle_sway_blend + delta / 1.2)
	var sway_x := (sin(_cam_time * 0.14) * 0.014 + sin(_cam_time * 0.31) * 0.005) * _idle_sway_blend
	var sway_y := (cos(_cam_time * 0.12) * 0.010 + sin(_cam_time * 0.27) * 0.004) * _idle_sway_blend
	var rot_x := sin(_cam_time * 0.10) * 0.0045 * _idle_sway_blend
	var rot_y := cos(_cam_time * 0.09) * 0.0055 * _idle_sway_blend
	var rot_z := sin(_cam_time * 0.07) * 0.0030 * _idle_sway_blend
	_camera.position = _base_cam_pos + Vector3(sway_x, sway_y, 0.0)
	_camera.rotation = _base_cam_rot + Vector3(rot_x, rot_y, rot_z)


func prepare_intro_ceiling_pose() -> void:
	if _camera == null:
		return
	_intro_cutscene_active = true
	_intro_standing_active = false
	_intro_standing_t = 0.0
	_idle_sway_blend = 0.0
	_camera.position = _intro_lay_pos
	# Look nearly straight up at the ceiling, keeping the apparatus out of frame
	_camera.look_at(Vector3(0.05, 3.55, 2.45), Vector3.UP)
	_camera.rotate_object_local(Vector3.FORWARD, -0.14)
	_intro_lay_quat = _camera.quaternion


func start_intro_stand_up() -> void:
	if not _intro_cutscene_active:
		return
	_intro_standing_active = true
	_intro_standing_t = 0.0


func skip_intro_to_ready_pose() -> void:
	_intro_cutscene_active = false
	_intro_standing_active = false
	_intro_standing_t = 0.0
	_idle_sway_blend = 1.0
	if _camera != null:
		_camera.position = _base_cam_pos
		_camera.rotation = _base_cam_rot


func _update_intro_cutscene(delta: float) -> void:
	if _camera == null:
		return
	if not _intro_standing_active:
		var breath_y := sin(_cam_time * 1.15) * 0.008
		var breath_rx := cos(_cam_time * 1.05) * 0.006
		var breath_rz := sin(_cam_time * 0.72) * 0.005
		_camera.position = _intro_lay_pos + Vector3(0.0, breath_y, 0.0)
		_camera.quaternion = _intro_lay_quat * Quaternion.from_euler(Vector3(breath_rx, 0.0, breath_rz))
		return

	_intro_standing_t = minf(1.0, _intro_standing_t + delta / INTRO_STAND_DURATION)
	var u := _intro_standing_t
	var lift_t := smoothstep(0.08, 0.72, u)
	var look_t := smoothstep(0.10, 0.86, u)

	# Slight push-down before pushing oneself up from the floor, plus natural lateral sway
	var push_dip := -0.07 * sin(clampf(u / 0.18, 0.0, 1.0) * PI)
	var lateral_sway := sin(u * PI * 1.6) * 0.055 * (1.0 - smoothstep(0.74, 1.0, u))
	var pos := _intro_lay_pos.lerp(_base_cam_pos, lift_t)
	pos.y += push_dip
	pos.x += lateral_sway

	# Look around left then right as standing up before noticing and settling on the apparatus
	var scan_mask := smoothstep(0.08, 0.20, u) * (1.0 - smoothstep(0.76, 0.96, u))
	var left_peek := 0.46 * exp(-pow((u - 0.30) / 0.13, 2.0))
	var right_peek := -0.44 * exp(-pow((u - 0.58) / 0.13, 2.0))
	var yaw_offset := (left_peek + right_peek) * scan_mask
	var pitch_offset := 0.10 * scan_mask
	var roll_offset := -yaw_offset * 0.15

	var base_q := _intro_lay_quat.slerp(_base_cam_quat, look_t)
	var look_around_q := Quaternion.from_euler(Vector3(pitch_offset, yaw_offset, roll_offset))
	_camera.position = pos
	_camera.quaternion = base_q * look_around_q

	if u >= 1.0:
		_intro_cutscene_active = false
		_intro_standing_active = false
		_idle_sway_blend = 0.0
		_camera.position = _base_cam_pos
		_camera.quaternion = _base_cam_quat
		intro_cutscene_finished.emit()


func _update_exit_cutscene(delta: float) -> void:
	_exit_cutscene_t = minf(1.0, _exit_cutscene_t + delta / EXIT_CUTSCENE_DURATION)
	var u := _exit_cutscene_t

	# Phase 1 (0.00 -> 0.28): Walk around the right side of the table to the door, lowering gaze to the lever handle
	var pos_pts: Array[Vector3] = [
		_start_cam_global_pos,
		Vector3(3.65, 1.42, 2.35),
		Vector3(4.15, 1.35, -1.20),
		Vector3(1.55, 1.25, -2.65),
		Vector3(0.42, 1.05, -3.85),
	]
	var look_pts: Array[Vector3] = [
		Vector3(0.0, 0.85, 0.0),
		Vector3(1.60, 0.95, -1.60),
		Vector3(0.80, 1.05, -4.20),
		Vector3(0.50, 0.72, -5.28),
		Vector3(0.64, 0.25, -5.28),
	]

	var walk_u := clampf(u / 0.28, 0.0, 1.0)
	var cam_pos := _sample_catmull_rom(pos_pts, walk_u)
	var look_pos := _sample_catmull_rom(look_pts, walk_u)

	# Phase 2 (0.28 -> 0.41): Reach & turn the lever handle downward, then push door open
	var handle_down := smoothstep(0.285, 0.335, u)
	var handle_release := smoothstep(0.365, 0.415, u)
	if _door_handle_pivot != null:
		_door_handle_pivot.rotation.z = 0.68 * handle_down * (1.0 - handle_release)

	var door_t := smoothstep(0.325, 0.415, u)
	if _door_hinge != null:
		_door_hinge.rotation.y = -1.66 * door_t

	if u > 0.28:
		var t_grip := smoothstep(0.28, 0.33, u)       # lean in to grab & turn handle
		var t_step1 := smoothstep(0.39, 0.475, u)     # move to doorway center & walk forward looking at door exterior
		var t_recoil1 := smoothstep(0.495, 0.535, u)  # startled recoil after looking up/out
		var t_step2 := smoothstep(0.620, 0.690, u)    # 2nd attempt forward
		var t_flinch2 := smoothstep(0.705, 0.735, u)  # subtle flinch as giant rock appears
		var t_lean := smoothstep(0.750, 0.825, u)     # lean out at doorway

		var x := lerpf(0.42, 0.50, t_grip)
		x = lerpf(x, 0.15, t_step1)
		var y := lerpf(1.05, 0.94, t_grip) - 0.03 * handle_down * (1.0 - handle_release)
		y = lerpf(y, 1.16, t_step1)
		var z := -3.85
		z = lerpf(z, -4.18, t_grip)
		z = lerpf(z, -4.65, t_step1)
		z = lerpf(z, -2.75, t_recoil1)
		z = lerpf(z, -4.65, t_step2)
		z = lerpf(z, -4.20, t_flinch2)
		z = lerpf(z, -5.25, t_lean)
		cam_pos = Vector3(x, y, z)

	# Giant rock space debris crosses right in front of the doorway during 2nd approach (0.66 -> 0.78)
	if _passing_rock != null:
		if u >= 0.66 and u <= 0.78:
			var rock_t := (u - 0.66) / 0.12
			_passing_rock.visible = true
			_passing_rock.position = Vector3(lerpf(4.4, -4.4, rock_t), 0.55 + sin(rock_t * PI) * 0.08, -0.70)
			_passing_rock.rotation = Vector3(rock_t * 2.4, rock_t * 3.1, rock_t * 1.5)
		else:
			_passing_rock.visible = false
	_update_door_audio(u)
	_update_flyby_audio(u)
	_update_brownnoise_door_boost(u)

	# Gaze choreography:
	# 0.28..0.465: keep gaze down on the handle / lower door & threshold so space isn't seen yet
	# 0.465..0.505: lift gaze outward -> realize it's outer space -> shock1!
	var shock1 := exp(-pow((u - 0.502) / 0.008, 2.0))
	var shock2 := exp(-pow((u - 0.710) / 0.007, 2.0))
	var shock_roll := 0.0

	if u > 0.28:
		var follow_door := smoothstep(0.35, 0.44, u)
		var look_out := smoothstep(0.465, 0.505, u)
		var door_edge_look := Vector3(-0.35, 0.15, -5.45)
		var space_look := Vector3(0.15, 0.96, -11.50)
		look_pos = look_pos.lerp(door_edge_look, follow_door)
		look_pos = look_pos.lerp(space_look, look_out)

		# Shock 1: brief tremor on realizing it's outer space
		cam_pos.x += sin(u * 780.0) * 0.025 * shock1
		cam_pos.y += (-0.03 + cos(u * 680.0) * 0.020) * shock1
		look_pos.y += shock1 * 0.35
		look_pos.x -= shock1 * 0.20
		shock_roll += shock1 * 0.022 * sin(u * 360.0 + 0.6)

		# Shock 2: subtle momentary flinch as giant debris appears
		cam_pos.x += sin(u * 800.0) * 0.016 * shock2
		cam_pos.y += (-0.015 + cos(u * 700.0) * 0.012) * shock2
		look_pos.y += shock2 * 0.16
		shock_roll -= shock2 * 0.012 * sin(u * 380.0 + 0.4)

		# Track the giant debris passing from right to left (0.67 -> 0.81) and then look around (0.81 -> 1.00)
		if u > 0.66 and u <= 0.81:
			var track_in := smoothstep(0.67, 0.71, u)
			var track_sweep := smoothstep(0.67, 0.81, u)
			look_pos.x += lerpf(0.9, -2.8, track_sweep) * track_in
		elif u > 0.81:
			var scan_t := clampf((u - 0.81) / 0.17, 0.0, 1.0)
			var scan_offsets: Array[Vector3] = [
				Vector3(-2.8, 0.0, 0.0),
				Vector3(2.8, -0.6, 0.0),
				Vector3(0.4, 1.8, 0.0),
				Vector3(-0.9, -1.1, 0.0),
				Vector3(0.0, 0.0, 0.0),
			]
			look_pos += _sample_catmull_rom(scan_offsets, scan_t)

	# Distance-driven walking head-bob (vertical bounce, lateral weight shift, subtle roll)
	var cur_xz := Vector2(cam_pos.x, cam_pos.z)
	var step_dist := cur_xz.distance_to(_prev_cam_xz)
	_prev_cam_xz = cur_xz
	_walk_dist += step_dist
	var horiz_speed := step_dist / maxf(delta, 0.001)
	var target_bob_w := clampf((horiz_speed - 0.15) / 1.1, 0.0, 1.0)
	_walk_bob_weight = lerpf(_walk_bob_weight, target_bob_w, minf(1.0, delta * 10.0))
	_update_walking_audio(u)

	var step_phase := _walk_dist * 1.75
	cam_pos.y += sin(step_phase * 2.0) * 0.036 * _walk_bob_weight
	var walk_sway := sin(step_phase) * 0.020 * _walk_bob_weight
	var walk_roll := cos(step_phase) * 0.008 * _walk_bob_weight
	var forward_dir := (look_pos - cam_pos)
	forward_dir.y = 0.0
	if forward_dir.length_squared() > 0.0001:
		var right_dir := forward_dir.normalized().cross(Vector3.UP)
		cam_pos += right_dir * walk_sway

	# Gentle breathing sway once settled looking out into orbit
	if u > 0.96:
		var settle := (u - 0.96) / 0.04
		cam_pos.x += sin(_cam_time * 0.18) * 0.018 * settle
		cam_pos.y += cos(_cam_time * 0.15) * 0.012 * settle

	_camera.global_position = cam_pos
	_camera.look_at(look_pos, Vector3.UP)
	var total_roll := shock_roll + walk_roll
	if absf(total_roll) > 0.0001:
		_camera.rotate_object_local(Vector3.FORWARD, total_roll)

	# Background stars & debris orbit slowly relative to the Sun
	if u >= 0.29:
		_orbit_time += delta
		_update_space_orbit()

	if u >= 1.0 and not _exit_cutscene_completed:
		_exit_cutscene_completed = true
		exit_cutscene_finished.emit()


func _setup_brownnoise_audio() -> void:
	_brownnoise_stream = load("res://assets/audio/bgm/brownnoise.mp3") as AudioStream
	if _brownnoise_stream == null:
		return
	if _brownnoise_stream is AudioStreamMP3:
		(_brownnoise_stream as AudioStreamMP3).loop = true
	_brownnoise_audio_player = AudioStreamPlayer.new()
	_brownnoise_audio_player.bus = &"Cinematic"
	_brownnoise_audio_player.stream = _brownnoise_stream
	_brownnoise_audio_player.volume_db = -80.0
	add_child(_brownnoise_audio_player)


func start_exit_brownnoise_fade_in(duration: float = 1.6) -> void:
	if _brownnoise_audio_player == null or _brownnoise_stream == null:
		return
	if _brownnoise_tween != null and _brownnoise_tween.is_running():
		_brownnoise_tween.kill()
	_brownnoise_base_db = -10.0
	_brownnoise_audio_player.volume_db = -80.0
	_brownnoise_audio_player.play()
	_brownnoise_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_brownnoise_tween.tween_property(_brownnoise_audio_player, "volume_db", _brownnoise_base_db, duration)


func _setup_warp_audio() -> void:
	if _warp_audio_player != null:
		return
	_warp_sfx_stream = load("res://assets/audio/sfx/warp_sound.mp3") as AudioStream
	if _warp_sfx_stream == null:
		return
	_warp_audio_player = AudioStreamPlayer.new()
	_warp_audio_player.bus = &"Cinematic"
	_warp_audio_player.stream = _warp_sfx_stream
	_warp_audio_player.pitch_scale = 1.0
	_warp_audio_player.volume_db = 1.5
	add_child(_warp_audio_player)


func start_warp_sound_early() -> void:
	_setup_warp_audio()
	if _warp_audio_player == null or _warp_sfx_stream == null:
		return
	_warp_audio_player.pitch_scale = 1.0
	_warp_audio_player.volume_db = -24.0
	_warp_audio_player.play(84.6)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_warp_audio_player, "volume_db", 1.5, 0.90)


func start_warp_brownnoise_fade_in(duration: float = 1.6) -> void:
	if _brownnoise_audio_player == null or _brownnoise_stream == null:
		return
	if _brownnoise_tween != null and _brownnoise_tween.is_running():
		_brownnoise_tween.kill()
	_brownnoise_base_db = -8.0
	_brownnoise_audio_player.volume_db = -80.0
	_brownnoise_audio_player.play()
	_brownnoise_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_brownnoise_tween.tween_property(_brownnoise_audio_player, "volume_db", _brownnoise_base_db, duration)


func fade_out_exit_brownnoise(duration: float = 1.1) -> void:
	if _brownnoise_audio_player == null:
		return
	if _brownnoise_tween != null and _brownnoise_tween.is_running():
		_brownnoise_tween.kill()
	_brownnoise_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_brownnoise_tween.tween_property(_brownnoise_audio_player, "volume_db", -80.0, duration)
	_brownnoise_tween.tween_callback(func() -> void:
		if _brownnoise_audio_player != null:
			_brownnoise_audio_player.stop()
	)


func _update_brownnoise_door_boost(u: float) -> void:
	if _brownnoise_audio_player == null or not _brownnoise_audio_player.playing or _exit_cutscene_completed:
		return
	if u < 0.325:
		return
	# Once the door opens (0.325 -> 0.44), swell the low drone louder as space opens up
	if _brownnoise_tween != null and _brownnoise_tween.is_running():
		_brownnoise_tween.kill()
	var open_t := smoothstep(0.325, 0.44, u)
	_brownnoise_audio_player.volume_db = lerpf(_brownnoise_base_db, 1.5, open_t)


func _setup_walking_audio() -> void:
	_walking_sfx_stream = load("res://assets/audio/sfx/walking.mp3") as AudioStream
	if _walking_sfx_stream == null:
		return
	if _walking_sfx_stream is AudioStreamMP3:
		(_walking_sfx_stream as AudioStreamMP3).loop = true
	_walking_audio_player = AudioStreamPlayer.new()
	_walking_audio_player.bus = &"Cinematic"
	_walking_audio_player.stream = _walking_sfx_stream
	_walking_audio_player.pitch_scale = 0.95
	_walking_audio_player.volume_db = -80.0
	add_child(_walking_audio_player)


func _update_walking_audio(u: float) -> void:
	if _walking_audio_player == null or _walking_sfx_stream == null:
		return
	var in_recoil := (u >= 0.492 and u <= 0.560)
	if _exit_cutscene_completed or u >= 0.74 or (not in_recoil and _walk_bob_weight <= 0.05):
		if _walking_audio_player.playing and not _walking_audio_player.stream_paused:
			_walking_audio_player.stream_paused = true
		return
	if not _walking_audio_player.playing:
		_walking_audio_player.play()
	elif _walking_audio_player.stream_paused:
		_walking_audio_player.stream_paused = false

	if in_recoil:
		# Urgent, hurried footsteps when recoiling backward from outer space
		var recoil_env := smoothstep(0.492, 0.505, u) * (1.0 - smoothstep(0.532, 0.560, u))
		_walking_audio_player.pitch_scale = 1.28
		_walking_audio_player.volume_db = lerpf(-28.0, 1.5, recoil_env)
	elif u >= 0.58:
		# Cautious, quieter steps on the second approach
		var vol_t := smoothstep(0.05, 0.45, _walk_bob_weight)
		_walking_audio_player.pitch_scale = 0.90
		_walking_audio_player.volume_db = lerpf(-38.0, -7.5, vol_t)
	else:
		var vol_t := smoothstep(0.05, 0.45, _walk_bob_weight)
		_walking_audio_player.pitch_scale = 0.95
		_walking_audio_player.volume_db = lerpf(-38.0, -5.0, vol_t)


func _setup_door_audio() -> void:
	_door_sfx_stream = load("res://assets/audio/sfx/door_opening.mp3") as AudioStream
	if _door_sfx_stream == null:
		return
	_door_audio_player = AudioStreamPlayer.new()
	_door_audio_player.bus = &"Cinematic"
	_door_audio_player.stream = _door_sfx_stream
	_door_audio_player.pitch_scale = 0.72
	_door_audio_player.volume_db = -80.0
	add_child(_door_audio_player)


func _update_door_audio(u: float) -> void:
	if _door_audio_player == null or _door_sfx_stream == null:
		return
	if u < 0.265 or u > 0.54 or _exit_cutscene_completed:
		if _door_audio_player.playing:
			_door_audio_player.stop()
		return
	if not _door_sfx_triggered:
		_door_sfx_triggered = true
		_door_audio_player.volume_db = -3.0
		_door_audio_player.play()
	if u > 0.42:
		var fade_out := 1.0 - smoothstep(0.42, 0.54, u)
		_door_audio_player.volume_db = lerpf(-45.0, -3.0, fade_out)


func _setup_flyby_audio() -> void:
	_flyby_sfx_stream = load("res://assets/audio/sfx/meteor_flyby.mp3") as AudioStream
	if _flyby_sfx_stream == null:
		return
	_flyby_audio_player = AudioStreamPlayer.new()
	_flyby_audio_player.bus = &"Cinematic"
	_flyby_audio_player.stream = _flyby_sfx_stream
	_flyby_audio_player.volume_db = -80.0
	add_child(_flyby_audio_player)


func _update_flyby_audio(u: float) -> void:
	if _flyby_audio_player == null or _flyby_sfx_stream == null:
		return
	if u < 0.61 or u > 0.88 or _exit_cutscene_completed:
		if _flyby_audio_player.playing:
			_flyby_audio_player.stop()
		return
	if not _flyby_sfx_triggered:
		_flyby_sfx_triggered = true
		var total_len := _flyby_sfx_stream.get_length()
		var from_pos := clampf(total_len * 0.25, 0.0, maxf(total_len - 5.5, 0.0))
		_flyby_audio_player.volume_db = -42.0
		_flyby_audio_player.play(from_pos)
	var fade_in := smoothstep(0.61, 0.70, u)
	var fade_out := 1.0 - smoothstep(0.75, 0.88, u)
	var env := clampf(fade_in * fade_out, 0.0, 1.0)
	_flyby_audio_player.volume_db = lerpf(-42.0, -3.0, env)


func _init_warp_effects() -> void:
	if _warp_streaks == null and _camera != null:
		var count := 200
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var box := BoxMesh.new()
		box.size = Vector3(0.024, 0.024, 1.0)
		mm.mesh = box
		mm.instance_count = count

		_warp_streak_mat = StandardMaterial3D.new()
		_warp_streak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_warp_streak_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_warp_streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_warp_streak_mat.vertex_color_use_as_albedo = true
		_warp_streak_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.0)

		_warp_streak_positions.clear()
		var rng := RandomNumberGenerator.new()
		rng.seed = 24601
		for i in range(count):
			var ang := rng.randf_range(0.0, TAU)
			var rad := rng.randf_range(0.55, 3.80)
			var z := rng.randf_range(-24.0, 0.5)
			_warp_streak_positions.append(Vector3(cos(ang) * rad, sin(ang) * rad, z))
			mm.set_instance_color(i, _pick_star_tint(rng))

		_warp_streaks = MultiMeshInstance3D.new()
		_warp_streaks.multimesh = mm
		_warp_streaks.material_override = _warp_streak_mat
		_warp_streaks.visible = false
		_camera.add_child(_warp_streaks)

	if _warp_flash_quad == null and _camera != null:
		var qm := QuadMesh.new()
		qm.size = Vector2(4.0, 3.0)
		_warp_flash_mat = StandardMaterial3D.new()
		_warp_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_warp_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_warp_flash_mat.albedo_color = Color(0.88, 0.96, 1.0, 0.0)

		_warp_flash_quad = MeshInstance3D.new()
		_warp_flash_quad.mesh = qm
		_warp_flash_quad.position = Vector3(0.0, 0.0, -0.4)
		_warp_flash_quad.material_override = _warp_flash_mat
		_warp_flash_quad.visible = false
		_camera.add_child(_warp_flash_quad)

	if _warp_audio_player == null:
		_setup_warp_audio()


func _update_warp_cutscene(delta: float) -> void:
	_warp_t = minf(1.0, _warp_t + delta / WARP_CUTSCENE_DURATION)
	var u := _warp_t

	# 1. Turn away from the Sun (0.00 -> 0.16) and hold still (0.16 -> 0.25)
	var turn_t := smoothstep(0.0, 0.16, u)
	var target_rot := _warp_start_rot + Vector3(0.14, 1.42, -0.06) * turn_t
	_camera.global_rotation = target_rot

	if u >= 0.14:
		if _back_wall != null:
			_back_wall.visible = false
		if _door_hinge != null:
			_door_hinge.visible = false

	if _space_stars != null and _space_star_mat != null:
		var sky_alpha := 1.0 - smoothstep(0.25, 0.58, u)
		_space_star_mat.albedo_color.a = sky_alpha
		_space_stars.visible = sky_alpha > 0.01

	# 2. Accelerate forward (0.25 -> 0.92) into longer Star Trek warp streaks
	var accel_t := clampf((u - 0.25) / 0.67, 0.0, 1.0)
	var warp_speed := pow(accel_t, 2.0) * 62.0
	var cam_forward := -_camera.global_transform.basis.z
	_camera.global_position += cam_forward * (warp_speed * 0.14 * delta)
	_camera.fov = lerpf(56.5, 78.0, smoothstep(0.12, 0.80, accel_t))

	if _warp_streaks != null and _warp_streaks.multimesh != null:
		var streak_alpha := smoothstep(0.10, 0.40, accel_t) * (1.0 - smoothstep(0.90, 0.97, u))
		_warp_streak_mat.albedo_color = Color(1.0, 1.0, 1.0, streak_alpha * 0.85)
		var streak_len := lerpf(0.06, 12.0, smoothstep(0.15, 0.80, accel_t))
		var mm := _warp_streaks.multimesh
		var step_z := warp_speed * delta
		for i in range(_warp_streak_positions.size()):
			var p := _warp_streak_positions[i]
			p.z += step_z
			if p.z > 1.0:
				p.z -= 25.0
			_warp_streak_positions[i] = p
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, streak_len)), p))

	# 3. Warp exit whiteout (0.84 -> 1.00): builds smoothly to 100% opaque whiteout at the exact moment warp_sound drops into silence
	if _warp_flash_quad != null and _warp_flash_mat != null:
		var flash_a := smoothstep(0.84, 1.00, u)
		_warp_flash_quad.visible = flash_a > 0.005
		_warp_flash_mat.albedo_color = Color(0.92, 0.98, 1.0, flash_a)

	_orbit_time += delta
	_update_space_orbit()

	if u >= 1.0 and not _warp_completed:
		_warp_completed = true
		warp_cutscene_finished.emit()


func _update_space_orbit() -> void:
	var sun_local := Vector3(0.0, 0.62, -5.85)
	if _space_stars != null and _space_stars.multimesh != null:
		var mm := _space_stars.multimesh
		var sky_rot := Basis(Vector3.UP, -_orbit_time * 0.016)
		for i in range(_star_base_pos.size()):
			var p := sun_local + sky_rot * _star_base_pos[i]
			# Only clip behind back wall while the lab room is visible; show full 360° celestial sphere in space
			if _room_visible and p.z > -0.25:
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), p))
			else:
				var sc := _star_scales[i]
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * sc), p))

	if _orbit_debris != null and _orbit_debris.multimesh != null:
		var dmm := _orbit_debris.multimesh
		for i in range(_debris_base_pos.size()):
			var base_p := _debris_base_pos[i]
			var spd := _debris_speeds[i]
			var x := fposmod(base_p.x - _orbit_time * spd + 8.0, 16.0) - 8.0
			var pos := Vector3(x, base_p.y, base_p.z)
			var rot := Basis(Vector3(0.4, 1.0, 0.3).normalized(), _orbit_time * 0.16 + float(i))
			var sc := _debris_scales[i]
			dmm.set_instance_transform(i, Transform3D(rot.scaled(Vector3.ONE * sc), pos))


func _sample_catmull_rom(pts: Array[Vector3], t: float) -> Vector3:
	var n := pts.size()
	if n == 0:
		return Vector3.ZERO
	if n == 1 or t <= 0.0:
		return pts[0]
	if t >= 1.0:
		return pts[n - 1]
	var scaled := t * float(n - 1)
	var idx := mini(int(floor(scaled)), n - 2)
	var f := scaled - float(idx)
	var p0 := pts[maxi(idx - 1, 0)]
	var p1 := pts[idx]
	var p2 := pts[idx + 1]
	var p3 := pts[mini(idx + 2, n - 1)]
	var f2 := f * f
	var f3 := f2 * f
	return 0.5 * (
		(2.0 * p1) +
		(-p0 + p2) * f +
		(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f2 +
		(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f3
	)


func _build_exit_door() -> void:
	var env_room := get_node_or_null("EnvironmentRoom")
	if env_room == null:
		return

	# Split BackWall around the doorway opening (X in [-0.57, +0.87], Y in [-1.70, +2.24]) and enclose a compact room (X in [-6.05, +6.05], Y in [-1.70, +3.55])
	if _back_wall != null:
		var wall_mat := _back_wall.get_active_material(0)
		_back_wall.visible = false
		var left_wall := BoxMesh.new()
		left_wall.size = Vector3(5.78, 5.4, 0.3)
		_add_door_part(env_room, left_wall, wall_mat, Vector3(-3.46, 1.0, -5.5))
		var right_wall := BoxMesh.new()
		right_wall.size = Vector3(5.48, 5.4, 0.3)
		_add_door_part(env_room, right_wall, wall_mat, Vector3(3.61, 1.0, -5.5))
		var top_wall := BoxMesh.new()
		top_wall.size = Vector3(1.44, 1.46, 0.3)
		_add_door_part(env_room, top_wall, wall_mat, Vector3(0.15, 2.97, -5.5))
		var side_wall_mesh := BoxMesh.new()
		side_wall_mesh.size = Vector3(0.3, 5.6, 15.0)
		_add_door_part(env_room, side_wall_mesh, wall_mat, Vector3(-6.2, 1.0, 2.0))
		_add_door_part(env_room, side_wall_mesh, wall_mat, Vector3(6.2, 1.0, 2.0))
		var ceiling_mesh := BoxMesh.new()
		ceiling_mesh.size = Vector3(13.0, 0.3, 15.0)
		_add_door_part(env_room, ceiling_mesh, wall_mat, Vector3(0.0, 3.70, 2.0))
	if _room_floor != null:
		_room_floor.scale.x = 0.72
		# Keep floor strictly inside the room (back edge flush at Z = -5.35) so no platform protrudes into space
		_room_floor.position.z = 1.65

	_build_ceiling_bulb(env_room)

	var door_root := Node3D.new()
	door_root.name = "ExitDoor"
	# Positioned clearly to the right of the pitch drop apparatus on the back wall
	door_root.position = Vector3(0.15, -1.70, -5.34)
	env_room.add_child(door_root)

	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.13, 0.15, 0.18)
	frame_mat.roughness = 0.75

	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.21, 0.24, 0.28)
	leaf_mat.roughness = 0.65

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.10, 0.14, 0.18)
	glass_mat.roughness = 0.25
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(0.08, 0.12, 0.16)
	glass_mat.emission_energy_multiplier = 0.25

	var sign_mat := StandardMaterial3D.new()
	sign_mat.albedo_color = Color(0.18, 0.56, 0.36)
	sign_mat.roughness = 0.40
	sign_mat.emission_enabled = true
	sign_mat.emission = Color(0.20, 0.72, 0.44)
	sign_mat.emission_energy_multiplier = 0.65

	# Outer door frame (left/right jambs + lintel)
	var jamb_mesh := BoxMesh.new()
	jamb_mesh.size = Vector3(0.12, 4.05, 0.10)
	_add_door_part(door_root, jamb_mesh, frame_mat, Vector3(-0.78, 2.025, 0.03))
	_add_door_part(door_root, jamb_mesh, frame_mat, Vector3(0.78, 2.025, 0.03))

	var lintel_mesh := BoxMesh.new()
	lintel_mesh.size = Vector3(1.68, 0.12, 0.10)
	_add_door_part(door_root, lintel_mesh, frame_mat, Vector3(0.0, 4.00, 0.03))

	# Hinged door leaf (pivots around left edge X = -0.72)
	_door_hinge = Node3D.new()
	_door_hinge.name = "DoorHinge"
	_door_hinge.position = Vector3(-0.72, 0.0, 0.015)
	door_root.add_child(_door_hinge)

	var leaf_mesh := BoxMesh.new()
	leaf_mesh.size = Vector3(1.44, 3.94, 0.06)
	_add_door_part(_door_hinge, leaf_mesh, leaf_mat, Vector3(0.72, 1.97, 0.0))

	# Upper observation window
	var win_frame_mesh := BoxMesh.new()
	win_frame_mesh.size = Vector3(0.54, 0.72, 0.03)
	_add_door_part(_door_hinge, win_frame_mesh, frame_mat, Vector3(0.72, 3.05, 0.03))
	var win_mesh := BoxMesh.new()
	win_mesh.size = Vector3(0.44, 0.62, 0.02)
	_add_door_part(_door_hinge, win_mesh, glass_mat, Vector3(0.72, 3.05, 0.04))

	# Turnable lever handle on the right (latch) side of the door
	var plate_mesh := BoxMesh.new()
	plate_mesh.size = Vector3(0.10, 0.24, 0.025)
	_add_door_part(_door_hinge, plate_mesh, frame_mat, Vector3(1.24, 1.95, 0.035))

	_door_handle_pivot = Node3D.new()
	_door_handle_pivot.name = "DoorHandlePivot"
	_door_handle_pivot.position = Vector3(1.24, 1.95, 0.04)
	_door_hinge.add_child(_door_handle_pivot)

	var handle_mat := StandardMaterial3D.new()
	handle_mat.albedo_color = Color(0.70, 0.74, 0.80)
	handle_mat.metallic = 0.65
	handle_mat.roughness = 0.35

	var spindle_mesh := BoxMesh.new()
	spindle_mesh.size = Vector3(0.035, 0.035, 0.07)
	_add_door_part(_door_handle_pivot, spindle_mesh, handle_mat, Vector3(0.0, 0.0, 0.035))

	var lever_mesh := BoxMesh.new()
	lever_mesh.size = Vector3(0.19, 0.032, 0.032)
	_add_door_part(_door_handle_pivot, lever_mesh, handle_mat, Vector3(-0.08, 0.0, 0.065))

	# Dim green EXIT sign above the door
	var sign_box := BoxMesh.new()
	sign_box.size = Vector3(0.62, 0.22, 0.08)
	_add_door_part(door_root, sign_box, frame_mat, Vector3(0.0, 4.24, 0.04))
	var sign_face := BoxMesh.new()
	sign_face.size = Vector3(0.54, 0.15, 0.02)
	_add_door_part(door_root, sign_face, sign_mat, Vector3(0.0, 4.24, 0.085))

	# Outer space void & starfield revealed outside the doorway
	_space_backdrop = Node3D.new()
	_space_backdrop.name = "OuterSpaceBackdrop"
	_space_backdrop.position = Vector3(0.15, 0.5, -5.65)
	_space_backdrop.visible = false
	env_room.add_child(_space_backdrop)

	var void_mat := StandardMaterial3D.new()
	void_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	void_mat.albedo_color = Color(0.015, 0.02, 0.032)
	var void_quad := QuadMesh.new()
	void_quad.size = Vector2(140.0, 90.0)
	_add_door_part(_space_backdrop, void_quad, void_mat, Vector3(0.0, 0.0, -27.0))

	# 3D celestial sphere of stars rotating around the Sun
	_space_star_mat = StandardMaterial3D.new()
	_space_star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_space_star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_space_star_mat.vertex_color_use_as_albedo = true
	_space_star_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var star_mesh := BoxMesh.new()
	star_mesh.size = Vector3(0.07, 0.07, 0.07)
	mm.mesh = star_mesh
	mm.instance_count = 640
	_star_base_pos.clear()
	_star_scales.resize(640)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9021
	for i in range(640):
		var theta := rng.randf_range(0.0, TAU)
		var phi := acos(rng.randf_range(-1.0, 1.0))
		var r_sky := rng.randf_range(16.5, 19.5)
		var sp := Vector3(
			sin(phi) * cos(theta) * r_sky,
			cos(phi) * r_sky,
			sin(phi) * sin(theta) * r_sky
		)
		var sc := rng.randf_range(0.55, 1.65)
		_star_base_pos.append(sp)
		_star_scales[i] = sc
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), sp))
		mm.set_instance_color(i, _pick_star_tint(rng))
	_space_stars = MultiMeshInstance3D.new()
	_space_stars.multimesh = mm
	_space_stars.material_override = _space_star_mat
	_space_backdrop.add_child(_space_stars)

	# Space debris moving strictly laterally between the doorway and the Sun
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.42, 0.38, 0.35)
	rock_mat.roughness = 0.88
	var rock_mesh := _create_rock_mesh(412, 1.0)

	var debris_count := 14
	var dmm := MultiMesh.new()
	dmm.transform_format = MultiMesh.TRANSFORM_3D
	dmm.mesh = rock_mesh
	dmm.instance_count = debris_count
	_debris_base_pos.clear()
	_debris_scales.resize(debris_count)
	_debris_speeds.resize(debris_count)
	for i in range(debris_count):
		var dx := rng.randf_range(-8.0, 8.0)
		var dy := rng.randf_range(-0.6, 2.0)
		var dz := rng.randf_range(-5.0, -0.85)
		var dscale := rng.randf_range(0.08, 0.18)
		var dspeed := rng.randf_range(0.24, 0.40)
		_debris_base_pos.append(Vector3(dx, dy, dz))
		_debris_scales[i] = dscale
		_debris_speeds[i] = dspeed
		dmm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * dscale), Vector3(dx, dy, dz)))
	_orbit_debris = MultiMeshInstance3D.new()
	_orbit_debris.multimesh = dmm
	_orbit_debris.material_override = rock_mat
	_space_backdrop.add_child(_orbit_debris)
	_update_space_orbit()

	# Giant asteroid rock that passes right outside the doorway when opened
	var giant_mesh := _create_rock_mesh(887, 0.72)
	_passing_rock = MeshInstance3D.new()
	_passing_rock.mesh = giant_mesh
	_passing_rock.set_surface_override_material(0, rock_mat)
	_passing_rock.visible = false
	_space_backdrop.add_child(_passing_rock)


func _pick_star_tint(rng: RandomNumberGenerator) -> Color:
	var roll := rng.randf()
	if roll < 0.74:
		return Color(0.95, 0.97, 1.0)
	elif roll < 0.84:
		return Color(0.70, 0.85, 1.0)
	elif roll < 0.93:
		return Color(1.0, 0.91, 0.70)
	return Color(1.0, 0.75, 0.62)


func _create_rock_mesh(seed_val: int, radius: float) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 1.75
	sphere.radial_segments = 7
	sphere.rings = 4
	var st := SurfaceTool.new()
	st.create_from(sphere, 0)
	var arr := st.commit_to_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	# Perturb identical vertex positions identically so seams stay watertight
	var offsets: Dictionary = {}
	for i in range(verts.size()):
		var v := verts[i]
		var key := "%d_%d_%d" % [int(round(v.x * 1000.0)), int(round(v.y * 1000.0)), int(round(v.z * 1000.0))]
		if not offsets.has(key):
			offsets[key] = rng.randf_range(0.76, 1.24)
		verts[i] = v * float(offsets[key])
	arr[Mesh.ARRAY_VERTEX] = verts
	var out_mesh := ArrayMesh.new()
	out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.clear()
	st.create_from(out_mesh, 0)
	st.generate_normals()
	return st.commit()


func _build_ceiling_bulb(env_room: Node) -> void:
	var bulb_root := Node3D.new()
	bulb_root.name = "DummyCeilingBulb"
	bulb_root.position = Vector3(0.0, 3.55, 0.0)
	env_room.add_child(bulb_root)

	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.14, 0.16, 0.19)
	metal_mat.metallic = 0.4
	metal_mat.roughness = 0.65

	# Hanging cord from ceiling (Y = 3.55 down to 2.90)
	var cord_mesh := CylinderMesh.new()
	cord_mesh.top_radius = 0.016
	cord_mesh.bottom_radius = 0.016
	cord_mesh.height = 0.65
	cord_mesh.radial_segments = 6
	_add_door_part(bulb_root, cord_mesh, metal_mat, Vector3(0.0, -0.325, 0.0))

	# Lamp shade / socket
	var shade_mesh := CylinderMesh.new()
	shade_mesh.top_radius = 0.055
	shade_mesh.bottom_radius = 0.21
	shade_mesh.height = 0.13
	shade_mesh.radial_segments = 8
	_add_door_part(bulb_root, shade_mesh, metal_mat, Vector3(0.0, -0.68, 0.0))

	# Bright incandescent unshaded low-poly bulb (no Light3D, does not affect scene lighting)
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb_mat.albedo_color = Color(1.85, 1.75, 1.48)
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.095
	bulb_mesh.height = 0.19
	bulb_mesh.radial_segments = 8
	bulb_mesh.rings = 4
	var bulb_mi := MeshInstance3D.new()
	bulb_mi.mesh = bulb_mesh
	bulb_mi.position = Vector3(0.0, -0.78, 0.0)
	bulb_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bulb_mi.set_surface_override_material(0, bulb_mat)
	bulb_root.add_child(bulb_mi)

	# Tight, clean additive halo hugging the bulb
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var dx := (float(x) + 0.5) / 32.0 - 1.0
			var dy := (float(y) + 0.5) / 32.0 - 1.0
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(exp(-d * 5.2) * (1.0 - smoothstep(0.45, 1.0, d)) * 0.75, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.96, 0.82, a))
	var glow_tex := ImageTexture.create_from_image(img)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	halo_mat.no_depth_test = false
	halo_mat.albedo_color = Color(1.15, 1.08, 0.85, 1.0)
	halo_mat.albedo_texture = glow_tex
	var halo_quad := QuadMesh.new()
	halo_quad.size = Vector2(0.46, 0.46)
	var halo_mi := MeshInstance3D.new()
	halo_mi.mesh = halo_quad
	halo_mi.position = Vector3(0.0, -0.78, 0.0)
	halo_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo_mi.set_surface_override_material(0, halo_mat)
	bulb_root.add_child(halo_mi)

	# Wide soft room fill from the overhead pendant so walls & corners fall off naturally
	var room_fill := OmniLight3D.new()
	room_fill.name = "OverheadRoomFill"
	room_fill.position = Vector3(0.0, -0.85, 0.25)
	room_fill.light_color = Color(0.96, 0.91, 0.80)
	room_fill.light_energy = 2.6
	room_fill.omni_range = 10.5
	room_fill.omni_attenuation = 1.35
	room_fill.shadow_enabled = false
	bulb_root.add_child(room_fill)

	# Subtle green EXIT sign spill light above the door
	var exit_fill := OmniLight3D.new()
	exit_fill.name = "ExitSignFill"
	exit_fill.position = Vector3(0.15, 2.54, -5.05)
	exit_fill.light_color = Color(0.22, 0.72, 0.46)
	exit_fill.light_energy = 0.55
	exit_fill.omni_range = 2.6
	exit_fill.omni_attenuation = 1.6
	exit_fill.shadow_enabled = false
	env_room.add_child(exit_fill)


func _add_door_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.set_surface_override_material(0, mat)
	parent.add_child(mi)


func _create_revolved_mesh(profile: Array[Vector2], radial_segments: int) -> ArrayMesh:

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in range(profile.size() - 1):
		var y0 := profile[i].x
		var r0 := profile[i].y
		var y1 := profile[i + 1].x
		var r1 := profile[i + 1].y

		for seg in range(radial_segments):
			var a0 := TAU * float(seg) / float(radial_segments)
			var a1 := TAU * float(seg + 1) / float(radial_segments)

			var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p01 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p10 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)

			if r0 <= 0.0001:
				st.add_vertex(p00)
				st.add_vertex(p10)
				st.add_vertex(p11)
			elif r1 <= 0.0001:
				st.add_vertex(p00)
				st.add_vertex(p01)
				st.add_vertex(p10)
			else:
				st.add_vertex(p00)
				st.add_vertex(p10)
				st.add_vertex(p11)

				st.add_vertex(p00)
				st.add_vertex(p11)
				st.add_vertex(p01)

	st.index()
	st.generate_normals()
	return st.commit()


func _create_room_ao_material(tex: Texture2D, uv_scale: Vector2, roughness_val: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
uniform sampler2D albedo_tex : filter_nearest, repeat_enable;
uniform vec2 uv_scale = vec2(6.0, 3.0);
uniform float roughness_val = 0.95;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 base = texture(albedo_tex, UV * uv_scale).rgb;
	float dx = min(abs(world_pos.x + 6.05), abs(6.05 - world_pos.x));
	float dy = min(abs(world_pos.y + 1.70), abs(3.55 - world_pos.y));
	float dz = abs(world_pos.z + 5.35);
	float ao_xy = smoothstep(0.0, 1.35, max(dx, dy));
	float ao_xz = smoothstep(0.0, 1.50, max(dx, dz));
	float ao_yz = smoothstep(0.0, 1.15, max(dy, dz));
	float ao = mix(0.48, 1.0, ao_xy * ao_xz * ao_yz);
	ALBEDO = base * ao;
	ROUGHNESS = roughness_val;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("uv_scale", uv_scale)
	mat.set_shader_parameter("roughness_val", roughness_val)
	return mat


func _apply_low_res_textures() -> void:
	var wall_tex := _create_concrete_texture(96, 96, Color(0.62, 0.64, 0.65), true)
	var wall_mat := _create_room_ao_material(wall_tex, Vector2(6.0, 3.0), 0.95)
	_back_wall.set_surface_override_material(0, wall_mat)

	var table_mat := StandardMaterial3D.new()
	table_mat.albedo_texture = _create_wood_texture(64, 64, Color(0.38, 0.24, 0.14))
	table_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	table_mat.roughness = 0.78
	table_mat.uv1_scale = Vector3(4.0, 2.2, 1.0)
	_table_floor.set_surface_override_material(0, table_mat)

	var floor_tex := _create_concrete_texture(64, 64, Color(0.32, 0.33, 0.35), false)
	var room_floor_mat := _create_room_ao_material(floor_tex, Vector2(6.0, 5.0), 0.96)
	_room_floor.set_surface_override_material(0, room_floor_mat)

	var stand_mat := StandardMaterial3D.new()
	stand_mat.albedo_texture = _create_metal_texture(32, 32, Color(0.18, 0.20, 0.24))
	stand_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	stand_mat.metallic = 0.3
	stand_mat.roughness = 0.68
	_stand_base.set_surface_override_material(0, stand_mat)
	_stand_rod.set_surface_override_material(0, stand_mat)
	_clamp_arm.set_surface_override_material(0, stand_mat)


func _create_concrete_texture(w: int, h: int, base_color: Color, with_seams: bool) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4201 if with_seams else 7319

	for y in range(h):
		for x in range(w):
			var grain := rng.randf_range(-0.065, 0.065)
			var blotch := sin(float(x) * 0.22) * cos(float(y) * 0.19) * 0.025
			var v := grain + blotch

			if rng.randf() < 0.035:
				v -= 0.10

			if with_seams:
				if y == 0 or y == h / 2 or x == 0:
					v -= 0.11
				elif (x == w / 4 or x == (w * 3) / 4) and (y == h / 4 or y == (h * 3) / 4):
					v -= 0.14

			var c := Color(
				clampf(base_color.r + v, 0.0, 1.0),
				clampf(base_color.g + v, 0.0, 1.0),
				clampf(base_color.b + v, 0.0, 1.0),
				1.0
			)
			img.set_pixel(x, y, c)

	return ImageTexture.create_from_image(img)


func _create_metal_texture(w: int, h: int, base_color: Color) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984

	for y in range(h):
		var row_shift := rng.randf_range(-0.025, 0.025)
		for x in range(w):
			var v := row_shift + rng.randf_range(-0.03, 0.03)
			var c := Color(
				clampf(base_color.r + v, 0.0, 1.0),
				clampf(base_color.g + v, 0.0, 1.0),
				clampf(base_color.b + v, 0.0, 1.0),
				1.0
			)
			img.set_pixel(x, y, c)

	return ImageTexture.create_from_image(img)


func _create_wood_texture(w: int, h: int, base_color: Color) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5512

	for y in range(h):
		var is_plank_seam := (y % 16 == 0)
		var plank_shift := rng.randf_range(-0.035, 0.035) if (y % 16 == 1) else 0.0
		var grain_band := sin(float(y) * 0.65) * 0.022
		for x in range(w):
			var streak := sin(float(x) * 0.14 + float(y) * 0.45) * 0.022
			var noise := rng.randf_range(-0.025, 0.025)
			var v := plank_shift + grain_band + streak + noise
			if is_plank_seam:
				v -= 0.09
			var c := Color(
				clampf(base_color.r + v, 0.0, 1.0),
				clampf(base_color.g + v * 0.72, 0.0, 1.0),
				clampf(base_color.b + v * 0.45, 0.0, 1.0),
				1.0
			)
			img.set_pixel(x, y, c)

	return ImageTexture.create_from_image(img)


func _update_drop_geometry() -> void:
	var stem_bottom_y := 1.07
	var pool_top_y := 0.22

	if drop_progress < 0.94:
		var t := drop_progress / 0.94
		_pitch_neck.visible = false
		_pitch_bulb.scale = Vector3.ONE
		_pitch_bulb.position = Vector3(0.0, stem_bottom_y, 0.0)
		_pitch_pool.scale = Vector3(1.0, 1.0, 1.0)

		if absf(t - _last_built_progress) > 0.002 or _pitch_bulb.mesh == null:
			_last_built_progress = t
			var drop_len := lerpf(0.14, 0.54, t)
			var belly_r := lerpf(0.088, 0.135, t)
			var top_r := lerpf(0.068, 0.036, t)
			var belly_y := -drop_len + belly_r * 0.85

			# Single continuous teardrop silhouette: tapered top -> plump round bottom
			var profile: Array[Vector2] = [
				Vector2(0.0, top_r),
				Vector2(belly_y * 0.28, lerpf(top_r, belly_r, 0.12)),
				Vector2(belly_y * 0.56, lerpf(top_r, belly_r, 0.42)),
				Vector2(belly_y * 0.80, lerpf(top_r, belly_r, 0.80)),
				Vector2(belly_y, belly_r),
				Vector2(belly_y - belly_r * 0.42, belly_r * 0.90),
				Vector2(belly_y - belly_r * 0.74, belly_r * 0.58),
				Vector2(-drop_len, 0.0),
			]
			_pitch_bulb.mesh = _create_revolved_mesh(profile, 10)
	else:
		# Detach and fall as a clean teardrop into the beaker
		var fall_t := (drop_progress - 0.94) / 0.06
		_pitch_neck.visible = true
		var snap_len := lerpf(0.24, 0.03, clampf(fall_t * 2.5, 0.0, 1.0))
		_pitch_neck.scale = Vector3(0.70, snap_len, 0.70)
		_pitch_neck.position = Vector3(0.0, stem_bottom_y - snap_len * 0.5, 0.0)

		_pitch_bulb.mesh = _detached_mesh
		var start_y := stem_bottom_y - 0.42
		var fall_y := lerpf(start_y, pool_top_y, fall_t * fall_t)
		_pitch_bulb.scale = Vector3.ONE * 1.15
		_pitch_bulb.position = Vector3(0.0, fall_y, 0.0)
		_pitch_pool.scale = Vector3(1.0, lerpf(1.0, 1.35, fall_t), 1.0)
