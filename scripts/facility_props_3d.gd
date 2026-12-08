extends Node3D
class_name FacilityProps3D
## Manages the 6 low-poly 3D facility props and their speed-capped animations.

# Effective speed caps so animations stay readable even at astronomical multipliers
const SPEED_CAPS := {
	"hourglass": 1800.0,      # min 0.10s per 180s flip cycle
	"wall_clock": 180000.0,   # max 50 rev/s on minute hand
	"sundial": 864000.0,      # min 0.10s per 24h day-night cycle
	"calendar": 129600000.0,  # min 0.02s per 30d month tear-off
	"orrery": 315360000.0,    # min 0.10s per 1y Earth orbit
	"atomic_clock": 3153600000.0, # min 0.10s per 10y resonator cycle
}

const HOURGLASS_CYCLE := 180.0
const WALL_CLOCK_MIN_CYCLE := 3600.0
const WALL_CLOCK_HOUR_CYCLE := 43200.0
const SUNDIAL_CYCLE := 86400.0
const CALENDAR_CYCLE := 2592000.0
const ORRERY_YEAR := 31536000.0
const ATOMIC_CLOCK_CYCLE := 315360000.0

var speed_multiplier: float = 1.0

var _sim_times := {
	"hourglass": 0.0,
	"wall_clock": 0.0,
	"sundial": 0.0,
	"calendar": 0.0,
	"orrery": 0.0,
	"atomic_clock": 0.0,
}
const MAX_PROPS := {
	"hourglass": 10,
	"wall_clock": 10,
	"sundial": 10,
	"calendar": 10,
	"orrery": 10,
	"atomic_clock": 10,
}

var _counts := {
	"hourglass": 0,
	"wall_clock": 0,
	"sundial": 0,
	"calendar": 0,
	"orrery": 0,
	"atomic_clock": 0,
}

# Prop instance arrays (each element is a Dictionary holding root + animated node refs)
var _props := {
	"hourglass": [],
	"wall_clock": [],
	"sundial": [],
	"calendar": [],
	"orrery": [],
	"atomic_clock": [],
}

var _orrery_periods: Array[float] = [
	ORRERY_YEAR * 0.24,
	ORRERY_YEAR * 0.62,
	ORRERY_YEAR * 1.00,
	ORRERY_YEAR * 1.88,
]

# Shared materials
var _mat_brass: StandardMaterial3D
var _mat_dark_metal: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _mat_sand: StandardMaterial3D
var _mat_paper: StandardMaterial3D
var _mat_wall_white: StandardMaterial3D
var _mat_orange_accent: StandardMaterial3D
var _mat_shadow_bar: StandardMaterial3D


func _ready() -> void:
	_init_materials()
	_build_hourglass()
	_build_wall_clock()
	_build_sundial()
	_build_calendar()
	_build_orrery()
	_build_atomic_clock()
	_apply_visibility()


func set_facility_owned(facility_id: String, owned: bool) -> void:
	set_facility_count(facility_id, 1 if owned else 0)


func set_facility_count(facility_id: String, count: int) -> void:
	if _counts.has(facility_id):
		var max_c: int = MAX_PROPS[facility_id]
		_counts[facility_id] = clampi(count, 0, max_c)
		_apply_visibility()


func attach_calendars_to_door(door_hinge: Node3D) -> void:
	if door_hinge == null:
		return
	var cal_list: Array = _props["calendar"]
	for i in range(mini(5, cal_list.size())):
		var root: Node3D = cal_list[i]["root"]
		if root != null:
			var world_pos := root.global_position
			var world_scale := root.scale
			var world_rot := root.rotation
			if root.get_parent() != null:
				root.get_parent().remove_child(root)
			door_hinge.add_child(root)
			root.global_position = world_pos
			root.scale = world_scale
			root.rotation = world_rot


func _apply_visibility() -> void:
	for key in _props.keys():
		var visible_count: int = _counts[key]
		var list: Array = _props[key]
		for i in range(list.size()):
			var root: Node3D = list[i]["root"]
			if root != null:
				root.visible = i < visible_count


func _process(delta: float) -> void:
	for key in _sim_times.keys():
		if _counts[key] > 0:
			var eff_speed := minf(speed_multiplier, SPEED_CAPS[key])
			_sim_times[key] += delta * eff_speed

	if _counts["hourglass"] > 0:
		_animate_hourglass()
	if _counts["wall_clock"] > 0:
		_animate_wall_clock()
	if _counts["sundial"] > 0:
		_animate_sundial()
	if _counts["calendar"] > 0:
		_animate_calendar()
	if _counts["orrery"] > 0:
		_animate_orrery()
	if _counts["atomic_clock"] > 0:
		_animate_atomic_clock()


func _init_materials() -> void:
	_mat_brass = _make_mat(Color(0.55, 0.44, 0.24), 0.55, 0.45)
	_mat_dark_metal = _make_mat(Color(0.16, 0.18, 0.22), 0.35, 0.65)
	_mat_sand = _make_mat(Color(0.84, 0.72, 0.48), 0.0, 0.90)
	_mat_paper = _make_mat(Color(0.88, 0.89, 0.91), 0.0, 0.85)
	_mat_wall_white = _make_mat(Color(0.96, 0.97, 0.98), 0.0, 0.85)
	_mat_wall_white.emission_enabled = true
	_mat_wall_white.emission = Color(0.88, 0.90, 0.94)
	_mat_wall_white.emission_energy_multiplier = 0.28
	_mat_orange_accent = _make_mat(Color(1.0, 0.52, 0.14), 0.1, 0.4)
	_mat_orange_accent.emission_enabled = true
	_mat_orange_accent.emission = Color(1.0, 0.52, 0.14)
	_mat_orange_accent.emission_energy_multiplier = 1.4

	_mat_glass = StandardMaterial3D.new()
	_mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_glass.albedo_color = Color(0.76, 0.84, 0.92, 0.24)
	_mat_glass.roughness = 0.12
	_mat_glass.disable_receive_shadows = true

	_mat_shadow_bar = StandardMaterial3D.new()
	_mat_shadow_bar.albedo_color = Color(0.05, 0.06, 0.08, 1.0)
	_mat_shadow_bar.roughness = 0.95
	_mat_shadow_bar.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _make_mat(col: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metallic
	m.roughness = roughness
	return m


# --- 1. HOURGLASS (Table left-front, up to 5) ---
func _build_hourglass() -> void:
	_props["hourglass"].clear()
	var placements := [
		{"pos": Vector3(-0.36, 0.01, 0.96), "scale": 1.00, "phase": 0.00},
		{"pos": Vector3(-0.84, 0.01, 1.08), "scale": 0.92, "phase": 0.23},
		{"pos": Vector3(-1.26, 0.01, 0.76), "scale": 0.96, "phase": 0.51},
		{"pos": Vector3(-1.62, 0.01, 1.12), "scale": 0.88, "phase": 0.74},
		{"pos": Vector3(-0.78, 0.01, 0.56), "scale": 0.90, "phase": 0.39},
		# Off-screen / behind LeftPanel
		{"pos": Vector3(-2.12, 0.01, 0.92), "scale": 0.94, "phase": 0.11},
		{"pos": Vector3(-2.54, 0.01, 1.18), "scale": 0.86, "phase": 0.63},
		{"pos": Vector3(-2.98, 0.01, 0.84), "scale": 0.92, "phase": 0.82},
		{"pos": Vector3(-2.42, 0.01, 0.48), "scale": 0.88, "phase": 0.31},
		{"pos": Vector3(-3.06, 0.01, 1.24), "scale": 0.84, "phase": 0.47},
	]
	for cfg in placements:
		_props["hourglass"].append(_create_hourglass_instance(cfg["pos"], cfg["scale"], cfg["phase"]))


func _create_hourglass_instance(pos: Vector3, s: float, phase: float) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	add_child(root)

	var body := Node3D.new()
	body.position = Vector3(0.0, 0.30, 0.0)
	root.add_child(body)

	# Top & bottom caps
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.19
	cap_mesh.bottom_radius = 0.19
	cap_mesh.height = 0.04
	cap_mesh.radial_segments = 8
	_add_mesh(body, cap_mesh, _mat_brass, Vector3(0, 0.28, 0))
	_add_mesh(body, cap_mesh, _mat_brass, Vector3(0, -0.28, 0))

	# 4 corner pillars
	var rod_mesh := CylinderMesh.new()
	rod_mesh.top_radius = 0.014
	rod_mesh.bottom_radius = 0.014
	rod_mesh.height = 0.56
	rod_mesh.radial_segments = 6
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_mesh(body, rod_mesh, _mat_brass, Vector3(sx * 0.12, 0.0, sz * 0.12))

	# Glass cones
	var top_glass := CylinderMesh.new()
	top_glass.top_radius = 0.15
	top_glass.bottom_radius = 0.02
	top_glass.height = 0.26
	top_glass.radial_segments = 8
	var tg := _add_mesh(body, top_glass, _mat_glass, Vector3(0, 0.13, 0))
	tg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var bot_glass := CylinderMesh.new()
	bot_glass.top_radius = 0.02
	bot_glass.bottom_radius = 0.15
	bot_glass.height = 0.26
	bot_glass.radial_segments = 8
	var bg := _add_mesh(body, bot_glass, _mat_glass, Vector3(0, -0.13, 0))
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Sand volumes
	var top_sand_mesh := CylinderMesh.new()
	top_sand_mesh.top_radius = 0.12
	top_sand_mesh.bottom_radius = 0.015
	top_sand_mesh.height = 0.20
	top_sand_mesh.radial_segments = 8
	var top_sand := _add_mesh(body, top_sand_mesh, _mat_sand, Vector3(0, 0.10, 0))

	var bot_sand_mesh := CylinderMesh.new()
	bot_sand_mesh.top_radius = 0.02
	bot_sand_mesh.bottom_radius = 0.13
	bot_sand_mesh.height = 0.20
	bot_sand_mesh.radial_segments = 8
	var bot_sand := _add_mesh(body, bot_sand_mesh, _mat_sand, Vector3(0, -0.26, 0))

	var stream_mesh := CylinderMesh.new()
	stream_mesh.top_radius = 0.008
	stream_mesh.bottom_radius = 0.008
	stream_mesh.height = 0.24
	stream_mesh.radial_segments = 6
	var stream := _add_mesh(body, stream_mesh, _mat_sand, Vector3(0, -0.12, 0))

	return {
		"root": root,
		"body": body,
		"top_sand": top_sand,
		"bot_sand": bot_sand,
		"stream": stream,
		"phase": phase,
	}


func _animate_hourglass() -> void:
	var base_t: float = _sim_times["hourglass"]
	var flip_sim_len := 0.85
	var drain_sim_len := HOURGLASS_CYCLE - flip_sim_len
	var list: Array = _props["hourglass"]

	for i in range(mini(_counts["hourglass"], list.size())):
		var inst: Dictionary = list[i]
		var t: float = base_t + float(inst["phase"]) * HOURGLASS_CYCLE
		var cycle_idx := int(floor(t / HOURGLASS_CYCLE))
		var local_t := fposmod(t, HOURGLASS_CYCLE)
		var base_flip := float(cycle_idx % 2) * PI
		var body: Node3D = inst["body"]
		var top_sand: MeshInstance3D = inst["top_sand"]
		var bot_sand: MeshInstance3D = inst["bot_sand"]
		var stream: MeshInstance3D = inst["stream"]

		if local_t < drain_sim_len:
			var drain := local_t / drain_sim_len
			body.position.y = 0.30
			body.rotation.z = base_flip

			var top_scale := maxf(0.02, 1.0 - drain)
			var bot_scale := maxf(0.02, drain)
			if cycle_idx % 2 == 0:
				top_sand.scale = Vector3(top_scale, top_scale, top_scale)
				top_sand.position.y = 0.10 * top_scale
				bot_sand.scale = Vector3(bot_scale, bot_scale, bot_scale)
				bot_sand.position.y = -0.26 + 0.10 * bot_scale
				stream.position.y = -0.12
			else:
				bot_sand.scale = Vector3(top_scale, top_scale, top_scale)
				bot_sand.position.y = -0.10 * top_scale
				top_sand.scale = Vector3(bot_scale, bot_scale, bot_scale)
				top_sand.position.y = 0.26 - 0.10 * bot_scale
				stream.position.y = 0.12
			stream.visible = true
		else:
			var flip_t := (local_t - drain_sim_len) / flip_sim_len
			stream.visible = false
			body.position.y = 0.30 + sin(flip_t * PI) * 0.22
			body.rotation.z = base_flip + flip_t * PI


# --- 2. WALL CLOCK (Back-left wall, overlapping allowed, up to 5) ---
func _build_wall_clock() -> void:
	_props["wall_clock"].clear()
	var placements := [
		{"pos": Vector3(-3.72, 1.72, -5.28), "scale": 1.02, "phase": 0.00},
		{"pos": Vector3(-3.08, 2.18, -5.22), "scale": 0.76, "phase": 0.18},
		{"pos": Vector3(-4.48, 2.42, -5.26), "scale": 0.94, "phase": 0.41},
		{"pos": Vector3(-4.12, 1.04, -5.20), "scale": 0.82, "phase": 0.67},
		{"pos": Vector3(-3.26, 1.18, -5.24), "scale": 0.66, "phase": 0.83},
		# Off-screen / behind LeftPanel (compact room X >= -6.05, below ceiling Y = 3.55)
		{"pos": Vector3(-5.25, 2.05, -5.28), "scale": 0.90, "phase": 0.09},
		{"pos": Vector3(-5.15, 0.95, -5.22), "scale": 0.82, "phase": 0.34},
		{"pos": Vector3(-5.98, 2.15, -3.65), "scale": 0.88, "rot_y": PI * 0.5, "phase": 0.56},
		{"pos": Vector3(-5.98, 1.25, -2.35), "scale": 0.84, "rot_y": PI * 0.5, "phase": 0.72},
		{"pos": Vector3(-5.98, 2.35, -1.10), "scale": 0.76, "rot_y": PI * 0.5, "phase": 0.91},
	]
	for cfg in placements:
		_props["wall_clock"].append(_create_wall_clock_instance(cfg["pos"], cfg["scale"], cfg.get("rot_y", 0.0), cfg["phase"]))


func _create_wall_clock_instance(pos: Vector3, s: float, rot_y: float, phase: float) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	root.rotation.y = rot_y
	add_child(root)

	var frame_mesh := CylinderMesh.new()
	frame_mesh.top_radius = 0.72
	frame_mesh.bottom_radius = 0.72
	frame_mesh.height = 0.10
	frame_mesh.radial_segments = 12
	var frame := _add_mesh(root, frame_mesh, _mat_dark_metal, Vector3.ZERO)
	frame.rotation.x = PI * 0.5

	var face_mesh := CylinderMesh.new()
	face_mesh.top_radius = 0.62
	face_mesh.bottom_radius = 0.62
	face_mesh.height = 0.04
	face_mesh.radial_segments = 12
	var face := _add_mesh(root, face_mesh, _mat_wall_white, Vector3(0, 0, 0.04))
	face.rotation.x = PI * 0.5

	var hour_pivot := Node3D.new()
	hour_pivot.position = Vector3(0, 0, 0.075)
	root.add_child(hour_pivot)
	var hour_mesh := BoxMesh.new()
	hour_mesh.size = Vector3(0.05, 0.34, 0.02)
	_add_mesh(hour_pivot, hour_mesh, _mat_dark_metal, Vector3(0, 0.14, 0))

	var min_pivot := Node3D.new()
	min_pivot.position = Vector3(0, 0, 0.095)
	root.add_child(min_pivot)
	var min_mesh := BoxMesh.new()
	min_mesh.size = Vector3(0.035, 0.50, 0.02)
	_add_mesh(min_pivot, min_mesh, _mat_orange_accent, Vector3(0, 0.21, 0))

	return {
		"root": root,
		"hour_pivot": hour_pivot,
		"min_pivot": min_pivot,
		"phase": phase,
	}


func _animate_wall_clock() -> void:
	var base_t: float = _sim_times["wall_clock"]
	var list: Array = _props["wall_clock"]
	for i in range(mini(_counts["wall_clock"], list.size())):
		var inst: Dictionary = list[i]
		var t: float = base_t + float(inst["phase"]) * WALL_CLOCK_HOUR_CYCLE
		(inst["min_pivot"] as Node3D).rotation.z = -TAU * (t / WALL_CLOCK_MIN_CYCLE)
		(inst["hour_pivot"] as Node3D).rotation.z = -TAU * (t / WALL_CLOCK_HOUR_CYCLE)


# --- 3. SUNDIAL (Table right-back, overlapping bases allowed, up to 5) ---
func _build_sundial() -> void:
	_props["sundial"].clear()
	var placements := [
		{"pos": Vector3(0.78, 0.010, -1.02), "scale": 1.00, "rot_y": 0.00, "phase": 0.00},
		{"pos": Vector3(1.26, 0.012, -0.78), "scale": 0.94, "rot_y": 0.25, "phase": 0.12},
		{"pos": Vector3(1.42, 0.014, -1.24), "scale": 0.96, "rot_y": -0.18, "phase": 0.28},
		{"pos": Vector3(1.88, 0.016, -0.96), "scale": 0.90, "rot_y": 0.14, "phase": 0.44},
		{"pos": Vector3(1.06, 0.018, -0.46), "scale": 0.88, "rot_y": -0.22, "phase": 0.62},
		# Off-screen / behind RightPanel
		{"pos": Vector3(2.38, 0.012, -1.12), "scale": 0.92, "rot_y": 0.34, "phase": 0.07},
		{"pos": Vector3(2.74, 0.014, -0.74), "scale": 0.86, "rot_y": -0.30, "phase": 0.21},
		{"pos": Vector3(2.22, 0.016, -0.35), "scale": 0.90, "rot_y": 0.11, "phase": 0.51},
		{"pos": Vector3(2.88, 0.018, -1.22), "scale": 0.84, "rot_y": -0.15, "phase": 0.77},
		{"pos": Vector3(2.96, 0.020, 0.15), "scale": 0.88, "rot_y": 0.42, "phase": 0.89},
	]
	for cfg in placements:
		_props["sundial"].append(_create_sundial_instance(cfg["pos"], cfg["scale"], cfg["rot_y"], cfg["phase"]))


func _create_sundial_instance(pos: Vector3, s: float, rot_y: float, phase: float) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	root.rotation.y = rot_y
	add_child(root)

	var disc_mesh := CylinderMesh.new()
	disc_mesh.top_radius = 0.30
	disc_mesh.bottom_radius = 0.32
	disc_mesh.height = 0.05
	disc_mesh.radial_segments = 12
	_add_mesh(root, disc_mesh, _mat_paper, Vector3(0, 0.025, 0))

	# Gnomon fin
	var gnomon_mesh := BoxMesh.new()
	gnomon_mesh.size = Vector3(0.025, 0.22, 0.22)
	var gnomon := _add_mesh(root, gnomon_mesh, _mat_brass, Vector3(0, 0.12, -0.02))
	gnomon.rotation.x = -0.35
	gnomon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Independent sun-shadow indicator on dial surface
	var shadow_pivot := Node3D.new()
	shadow_pivot.position = Vector3(0, 0.054, 0)
	root.add_child(shadow_pivot)

	var shadow_mesh := BoxMesh.new()
	shadow_mesh.size = Vector3(0.028, 0.006, 0.24)
	var shadow_bar := _add_mesh(shadow_pivot, shadow_mesh, _mat_shadow_bar, Vector3(0, 0, 0.12))
	shadow_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	return {
		"root": root,
		"shadow_pivot": shadow_pivot,
		"shadow_mesh": shadow_bar,
		"phase": phase,
	}


func _animate_sundial() -> void:
	var base_t: float = _sim_times["sundial"]
	var list: Array = _props["sundial"]
	for i in range(mini(_counts["sundial"], list.size())):
		var inst: Dictionary = list[i]
		var t: float = base_t + float(inst["phase"]) * SUNDIAL_CYCLE
		var p := fposmod(t, SUNDIAL_CYCLE) / SUNDIAL_CYCLE
		var shadow_pivot: Node3D = inst["shadow_pivot"]
		var shadow_mesh: MeshInstance3D = inst["shadow_mesh"]
		if p < 0.5:
			var day_t := p / 0.5
			shadow_mesh.visible = true
			shadow_pivot.rotation.y = lerpf(-1.8, 1.8, day_t)
			var len_scale := lerpf(1.05, 0.65, sin(day_t * PI))
			shadow_mesh.scale = Vector3(1.0, 1.0, len_scale)
			shadow_mesh.position.z = 0.12 * len_scale
		else:
			shadow_mesh.visible = false


# --- 4. CALENDAR (Mounted on the exit door, overlapping allowed, up to 5) ---
func _build_calendar() -> void:
	_props["calendar"].clear()
	var placements := [
		{"pos": Vector3(0.06, 1.48, -5.25), "scale": 0.74, "rot_z": -0.05, "phase": 0.00},
		{"pos": Vector3(0.48, 1.84, -5.21), "scale": 0.64, "rot_z": 0.08, "phase": 0.21},
		{"pos": Vector3(-0.22, 1.08, -5.23), "scale": 0.70, "rot_z": 0.06, "phase": 0.43},
		{"pos": Vector3(0.36, 0.78, -5.19), "scale": 0.62, "rot_z": -0.09, "phase": 0.67},
		{"pos": Vector3(-0.12, 1.85, -5.22), "scale": 0.58, "rot_z": -0.04, "phase": 0.84},
		# Off-screen / behind RightPanel on right back & side wall (compact room X <= 6.05)
		{"pos": Vector3(2.35, 1.95, -5.28), "scale": 0.86, "rot_z": 0.05, "rot_y": 0.0, "phase": 0.12},
		{"pos": Vector3(3.45, 1.15, -5.24), "scale": 0.78, "rot_z": -0.07, "rot_y": 0.0, "phase": 0.35},
		{"pos": Vector3(4.85, 2.15, -5.26), "scale": 0.88, "rot_z": 0.04, "rot_y": 0.0, "phase": 0.58},
		{"pos": Vector3(5.98, 1.55, -3.70), "scale": 0.82, "rot_z": -0.06, "rot_y": -PI * 0.5, "phase": 0.76},
		{"pos": Vector3(5.98, 2.10, -2.10), "scale": 0.86, "rot_z": 0.07, "rot_y": -PI * 0.5, "phase": 0.93},
	]
	for cfg in placements:
		_props["calendar"].append(_create_calendar_instance(cfg["pos"], cfg["scale"], cfg["rot_z"], cfg.get("rot_y", 0.0), cfg["phase"]))


func _create_calendar_instance(pos: Vector3, s: float, rot_z: float, rot_y: float, phase: float) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	root.rotation.y = rot_y
	root.rotation.z = rot_z
	add_child(root)

	var back_mesh := BoxMesh.new()
	back_mesh.size = Vector3(0.95, 1.24, 0.05)
	_add_mesh(root, back_mesh, _mat_dark_metal, Vector3.ZERO)

	var base_mat := _make_calendar_page_mat()
	var tear_mat := _make_calendar_page_mat()

	var base_page_mesh := QuadMesh.new()
	base_page_mesh.size = Vector2(0.86, 1.12)
	var base_page := _add_mesh(root, base_page_mesh, base_mat, Vector3(0, 0.0, 0.032))

	var tear_page_mesh := QuadMesh.new()
	tear_page_mesh.size = Vector2(0.86, 1.12)
	var tear_page := _add_mesh(root, tear_page_mesh, tear_mat, Vector3(0, 0.0, 0.042))

	var inst := {
		"root": root,
		"base_page": base_page,
		"tear_page": tear_page,
		"base_mat": base_mat,
		"tear_mat": tear_mat,
		"last_cycle": -1,
		"phase": phase,
	}
	_update_calendar_textures(inst, 0)
	return inst


func _make_calendar_page_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.96, 0.97, 0.98)
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.emission_enabled = true
	m.emission = Color(0.88, 0.90, 0.94)
	m.emission_energy_multiplier = 0.28
	return m


func _update_calendar_textures(inst: Dictionary, cycle_idx: int) -> void:
	if int(inst["last_cycle"]) == cycle_idx:
		return
	inst["last_cycle"] = cycle_idx
	var cur_month := (cycle_idx % 12) + 1
	var next_month := ((cycle_idx + 1) % 12) + 1
	var cur_tex := _create_calendar_page_texture(cur_month, cycle_idx * 7919 + 13)
	var next_tex := _create_calendar_page_texture(next_month, (cycle_idx + 1) * 7919 + 13)
	var tear_mat: StandardMaterial3D = inst["tear_mat"]
	var base_mat: StandardMaterial3D = inst["base_mat"]
	tear_mat.albedo_texture = cur_tex
	tear_mat.emission_texture = cur_tex
	base_mat.albedo_texture = next_tex
	base_mat.emission_texture = next_tex


func _create_calendar_page_texture(month_num: int, seed_val: int) -> ImageTexture:
	var w := 32
	var h := 42
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var header_palettes := [
		Color(0.95, 0.78, 0.80),
		Color(0.78, 0.88, 0.82),
		Color(0.78, 0.85, 0.95),
		Color(0.95, 0.88, 0.72),
		Color(0.86, 0.80, 0.94),
		Color(0.82, 0.90, 0.92),
	]
	var header_bg: Color = header_palettes[rng.randi() % header_palettes.size()]
	var paper_bg := Color(0.95, 0.96, 0.97)
	var grid_col := Color(0.80, 0.82, 0.85)
	var accent_red := Color(0.86, 0.22, 0.24)
	var ink_dark := Color(0.18, 0.20, 0.24)
	var dot_accent := Color(0.92, 0.48, 0.16)

	# Fill base backgrounds
	for y in range(h):
		for x in range(w):
			if y < 12:
				img.set_pixel(x, y, header_bg)
			else:
				img.set_pixel(x, y, paper_bg)

	# Subtle random decorative speckles in header band
	for i in range(10):
		var sx := rng.randi_range(12, w - 3)
		var sy := rng.randi_range(2, 9)
		img.set_pixel(sx, sy, Color(1.0, 1.0, 1.0, 1.0))

	# Month number in top-left (3x5 pixel digits)
	var month_str := str(month_num)
	var cursor_x := 3
	for ch_idx in range(month_str.length()):
		_draw_pixel_digit(img, cursor_x, 3, int(month_str[ch_idx]), accent_red)
		cursor_x += 4

	# Calendar grid (7 cols x 5 rows) in lower half
	var gx0 := 2
	var gy0 := 14
	var cell_w := 4
	var cell_h := 5
	for r in range(6):
		var gy := gy0 + r * cell_h
		for x in range(gx0, gx0 + 7 * cell_w + 1):
			img.set_pixel(x, gy, grid_col)
	for c in range(8):
		var gx := gx0 + c * cell_w
		for y in range(gy0, gy0 + 5 * cell_h + 1):
			img.set_pixel(gx, y, grid_col)

	# Month-specific day blocks (different start weekday & days count)
	var start_col := rng.randi_range(0, 6)
	var total_days := rng.randi_range(28, 31)
	for d in range(total_days):
		var idx := start_col + d
		var row := idx / 7
		var col := idx % 7
		if row >= 5:
			break
		var px := gx0 + col * cell_w + 1
		var py := gy0 + row * cell_h + 2
		var col_ink := accent_red if (col == 0 or rng.randf() < 0.08) else ink_dark
		img.set_pixel(px, py, col_ink)
		img.set_pixel(px + 1, py, col_ink)
		if rng.randf() < 0.16:
			img.set_pixel(px + 2, py + 1, dot_accent)

	return ImageTexture.create_from_image(img)


func _draw_pixel_digit(img: Image, ox: int, oy: int, digit: int, col: Color) -> void:
	const DIGITS := [
		[0b111, 0b101, 0b101, 0b101, 0b111], # 0
		[0b010, 0b110, 0b010, 0b010, 0b111], # 1
		[0b111, 0b001, 0b111, 0b100, 0b111], # 2
		[0b111, 0b001, 0b111, 0b001, 0b111], # 3
		[0b101, 0b101, 0b111, 0b001, 0b001], # 4
		[0b111, 0b100, 0b111, 0b001, 0b111], # 5
		[0b111, 0b100, 0b111, 0b101, 0b111], # 6
		[0b111, 0b001, 0b001, 0b010, 0b010], # 7
		[0b111, 0b101, 0b111, 0b101, 0b111], # 8
		[0b111, 0b101, 0b111, 0b001, 0b111], # 9
	]
	if digit < 0 or digit > 9:
		return
	var rows: Array = DIGITS[digit]
	for ry in range(5):
		var mask: int = rows[ry]
		for rx in range(3):
			if (mask & (1 << (2 - rx))) != 0:
				img.set_pixel(ox + rx, oy + ry, col)


func _animate_calendar() -> void:
	var base_t: float = _sim_times["calendar"]
	var list: Array = _props["calendar"]
	for i in range(mini(_counts["calendar"], list.size())):
		var inst: Dictionary = list[i]
		var t: float = base_t + float(inst["phase"]) * CALENDAR_CYCLE
		var cycle_idx := int(floor(t / CALENDAR_CYCLE))
		_update_calendar_textures(inst, cycle_idx)

		var tear_page: MeshInstance3D = inst["tear_page"]
		var p := fposmod(t, CALENDAR_CYCLE) / CALENDAR_CYCLE
		if p < 0.94:
			tear_page.visible = true
			tear_page.position = Vector3(0, 0.0, 0.042)
			tear_page.rotation = Vector3.ZERO
		else:
			var tear_t := (p - 0.94) / 0.06
			tear_page.visible = tear_t < 0.95
			tear_page.position = Vector3(0, -tear_t * tear_t * 2.2, 0.042 + tear_t * 0.45)
			tear_page.rotation.x = tear_t * 0.85
			tear_page.rotation.z = tear_t * 0.18


# --- 5. ORRERY (Table left-back, up to 3) ---
func _build_orrery() -> void:
	_props["orrery"].clear()
	var placements := [
		{"pos": Vector3(-1.40, 0.01, -0.94), "scale": 1.00, "phase": 0.00},
		{"pos": Vector3(-2.35, 0.01, -0.62), "scale": 0.85, "phase": 0.31},
		{"pos": Vector3(-1.62, 0.01, 0.05), "scale": 0.78, "phase": 0.64},
		# Off-screen / behind LeftPanel & RightPanel
		{"pos": Vector3(-2.95, 0.01, -1.18), "scale": 0.72, "phase": 0.14},
		{"pos": Vector3(-2.92, 0.01, -0.18), "scale": 0.68, "phase": 0.48},
		{"pos": Vector3(-2.15, 0.01, -1.26), "scale": 0.62, "phase": 0.77},
		{"pos": Vector3(2.28, 0.01, 0.65), "scale": 0.70, "phase": 0.22},
		{"pos": Vector3(2.92, 0.01, 0.98), "scale": 0.64, "phase": 0.55},
		{"pos": Vector3(1.72, 0.01, 1.02), "scale": 0.58, "phase": 0.86},
		{"pos": Vector3(2.42, 0.01, 1.24), "scale": 0.54, "phase": 0.93},
	]
	for cfg in placements:
		_props["orrery"].append(_create_orrery_instance(cfg["pos"], cfg["scale"], cfg["phase"]))


func _create_orrery_instance(pos: Vector3, s: float, phase: float) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	add_child(root)

	var orrery_base_mat := _make_mat(Color(0.14, 0.16, 0.20), 0.0, 0.90)
	var orrery_wire_mat := _make_mat(Color(0.56, 0.46, 0.30), 0.0, 0.85)

	# Drum plinth base
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.25
	base_mesh.bottom_radius = 0.27
	base_mesh.height = 0.08
	base_mesh.radial_segments = 12
	_add_mesh(root, base_mesh, orrery_base_mat, Vector3(0, 0.04, 0))

	# Central stepped spindle
	var collar_mesh := CylinderMesh.new()
	collar_mesh.top_radius = 0.055
	collar_mesh.bottom_radius = 0.075
	collar_mesh.height = 0.07
	collar_mesh.radial_segments = 8
	_add_mesh(root, collar_mesh, orrery_wire_mat, Vector3(0, 0.115, 0))

	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.024
	stem_mesh.bottom_radius = 0.036
	stem_mesh.height = 0.40
	stem_mesh.radial_segments = 8
	_add_mesh(root, stem_mesh, orrery_wire_mat, Vector3(0, 0.33, 0))

	# Central Sun at top of spindle
	var sun_pos := Vector3(0, 0.56, 0)
	var sun_mesh := SphereMesh.new()
	sun_mesh.radius = 0.075
	sun_mesh.height = 0.15
	sun_mesh.radial_segments = 8
	sun_mesh.rings = 4
	_add_mesh(root, sun_mesh, _mat_orange_accent, sun_pos)

	var radii := [0.18, 0.28, 0.39, 0.51]
	var arm_heights := [0.40, 0.34, 0.28, 0.22]
	var planet_heights := [0.54, 0.51, 0.58, 0.49]
	var planet_sizes := [0.026, 0.036, 0.040, 0.034]
	var planet_colors := [
		Color(0.72, 0.74, 0.78),
		Color(0.90, 0.82, 0.64),
		Color(0.28, 0.62, 0.84),
		Color(0.84, 0.42, 0.28),
	]

	var orbits: Array[Node3D] = []
	for i in range(4):
		var r: float = radii[i]
		var arm_y: float = arm_heights[i]
		var planet_y: float = planet_heights[i]
		var vert_len: float = planet_y - arm_y

		var orbit_pivot := Node3D.new()
		orbit_pivot.position = Vector3(0, arm_y, 0)
		orbit_pivot.rotation.y = float(i) * 1.35
		root.add_child(orbit_pivot)

		# Horizontal wire arm extending out from spindle
		var horiz_wire := BoxMesh.new()
		horiz_wire.size = Vector3(r, 0.011, 0.011)
		_add_mesh(orbit_pivot, horiz_wire, orrery_wire_mat, Vector3(r * 0.5, 0, 0))

		# 90-degree bent vertical wire rising to the planet
		var vert_wire := BoxMesh.new()
		vert_wire.size = Vector3(0.011, vert_len, 0.011)
		_add_mesh(orbit_pivot, vert_wire, orrery_wire_mat, Vector3(r, vert_len * 0.5, 0))

		# Planet sphere perched on the wire tip
		var p_mesh := SphereMesh.new()
		p_mesh.radius = planet_sizes[i]
		p_mesh.height = planet_sizes[i] * 2.0
		p_mesh.radial_segments = 8
		p_mesh.rings = 4
		_add_mesh(orbit_pivot, p_mesh, _make_mat(planet_colors[i], 0.0, 0.88), Vector3(r, vert_len, 0))
		orbits.append(orbit_pivot)

	return {
		"root": root,
		"orbits": orbits,
		"phase": phase,
	}


func _animate_orrery() -> void:
	var base_t: float = _sim_times["orrery"]
	var list: Array = _props["orrery"]
	for idx in range(mini(_counts["orrery"], list.size())):
		var inst: Dictionary = list[idx]
		var t: float = base_t + float(inst["phase"]) * ORRERY_YEAR
		var orbits: Array = inst["orbits"]
		for i in range(orbits.size()):
			(orbits[i] as Node3D).rotation.y = float(i) * 1.35 + TAU * (t / _orrery_periods[i])


# --- 6. ATOMIC CLOCK (Table right-front, up to 10) ---
func _build_atomic_clock() -> void:
	_props["atomic_clock"].clear()
	var placements := [
		{"pos": Vector3(0.58, 0.01, 0.88), "scale": 1.00, "rot_y": -0.24, "phase": 0.00},
		{"pos": Vector3(1.06, 0.01, 0.62), "scale": 0.92, "rot_y": -0.38, "phase": 0.21},
		{"pos": Vector3(1.18, 0.01, 1.08), "scale": 0.88, "rot_y": -0.15, "phase": 0.43},
		{"pos": Vector3(0.42, 0.01, 1.24), "scale": 0.84, "rot_y": -0.30, "phase": 0.67},
		{"pos": Vector3(1.56, 0.01, 0.78), "scale": 0.82, "rot_y": -0.45, "phase": 0.85},
		# Off-screen / behind RightPanel
		{"pos": Vector3(1.92, 0.01, 0.42), "scale": 0.80, "rot_y": -0.20, "phase": 0.12},
		{"pos": Vector3(2.26, 0.01, 0.26), "scale": 0.76, "rot_y": -0.35, "phase": 0.34},
		{"pos": Vector3(2.58, 0.01, 0.48), "scale": 0.74, "rot_y": -0.18, "phase": 0.56},
		{"pos": Vector3(2.14, 0.01, 0.14), "scale": 0.72, "rot_y": -0.40, "phase": 0.74},
		{"pos": Vector3(2.68, 0.01, 0.18), "scale": 0.70, "rot_y": -0.28, "phase": 0.91},
	]
	for cfg in placements:
		_props["atomic_clock"].append(_create_atomic_clock_instance(cfg["pos"], cfg["scale"], cfg["rot_y"], cfg["phase"]))


func _create_atomic_clock_instance(pos: Vector3, s: float, rot_y: float, phase: float) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * s
	root.rotation.y = rot_y
	add_child(root)

	# 4 small brass feet
	var foot_mesh := CylinderMesh.new()
	foot_mesh.top_radius = 0.022
	foot_mesh.bottom_radius = 0.026
	foot_mesh.height = 0.02
	foot_mesh.radial_segments = 8
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_mesh(root, foot_mesh, _mat_brass, Vector3(sx * 0.14, 0.01, sz * 0.10))

	# Dark-metal instrument chassis
	var chassis_mesh := BoxMesh.new()
	chassis_mesh.size = Vector3(0.36, 0.09, 0.26)
	_add_mesh(root, chassis_mesh, _mat_dark_metal, Vector3(0, 0.065, 0))

	# Front frequency indicator bar
	var led_mesh := BoxMesh.new()
	led_mesh.size = Vector3(0.18, 0.018, 0.012)
	_add_mesh(root, led_mesh, _mat_orange_accent, Vector3(0, 0.065, 0.132))

	# Brass lower & upper chamber flanges
	var flange_mesh := CylinderMesh.new()
	flange_mesh.top_radius = 0.135
	flange_mesh.bottom_radius = 0.145
	flange_mesh.height = 0.028
	flange_mesh.radial_segments = 16
	_add_mesh(root, flange_mesh, _mat_brass, Vector3(0, 0.124, 0))
	_add_mesh(root, flange_mesh, _mat_brass, Vector3(0, 0.486, 0))

	# Top cap finial
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.035
	cap_mesh.bottom_radius = 0.065
	cap_mesh.height = 0.036
	cap_mesh.radial_segments = 12
	_add_mesh(root, cap_mesh, _mat_dark_metal, Vector3(0, 0.518, 0))

	# Glass vacuum chamber
	var glass_mesh := CylinderMesh.new()
	glass_mesh.top_radius = 0.118
	glass_mesh.bottom_radius = 0.118
	glass_mesh.height = 0.334
	glass_mesh.radial_segments = 16
	var glass := _add_mesh(root, glass_mesh, _mat_glass, Vector3(0, 0.305, 0))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Central glowing cesium core
	var core_center := Vector3(0, 0.305, 0)
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.038
	core_mesh.height = 0.076
	core_mesh.radial_segments = 10
	core_mesh.rings = 5
	_add_mesh(root, core_mesh, _mat_orange_accent, core_center)

	# Crossed rotating resonator rings + electron nodes
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.072
	ring_mesh.outer_radius = 0.088
	ring_mesh.rings = 14
	ring_mesh.ring_segments = 6

	var node_mesh := SphereMesh.new()
	node_mesh.radius = 0.014
	node_mesh.height = 0.028
	node_mesh.radial_segments = 8
	node_mesh.rings = 4

	var ring_a_tilt := Node3D.new()
	ring_a_tilt.position = core_center
	ring_a_tilt.rotation = Vector3(0.58, 0.0, 0.42)
	root.add_child(ring_a_tilt)
	var ring_a := Node3D.new()
	ring_a_tilt.add_child(ring_a)
	_add_mesh(ring_a, ring_mesh, _mat_brass, Vector3.ZERO)
	_add_mesh(ring_a, node_mesh, _mat_wall_white, Vector3(0.080, 0, 0))
	_add_mesh(ring_a, node_mesh, _mat_wall_white, Vector3(-0.080, 0, 0))

	var ring_b_tilt := Node3D.new()
	ring_b_tilt.position = core_center
	ring_b_tilt.rotation = Vector3(-0.58, 0.0, -0.42)
	root.add_child(ring_b_tilt)
	var ring_b := Node3D.new()
	ring_b_tilt.add_child(ring_b)
	_add_mesh(ring_b, ring_mesh, _mat_brass, Vector3.ZERO)
	_add_mesh(ring_b, node_mesh, _mat_wall_white, Vector3(0, 0, 0.080))
	_add_mesh(ring_b, node_mesh, _mat_wall_white, Vector3(0, 0, -0.080))

	return {
		"root": root,
		"ring_a": ring_a,
		"ring_b": ring_b,
		"phase": phase,
	}


func _animate_atomic_clock() -> void:
	var base_t: float = _sim_times["atomic_clock"]
	var list: Array = _props["atomic_clock"]
	for i in range(mini(_counts["atomic_clock"], list.size())):
		var inst: Dictionary = list[i]
		var t: float = base_t + float(inst["phase"]) * ATOMIC_CLOCK_CYCLE
		(inst["ring_a"] as Node3D).rotation.y = TAU * (t / ATOMIC_CLOCK_CYCLE)
		(inst["ring_b"] as Node3D).rotation.y = -TAU * 1.5 * (t / ATOMIC_CLOCK_CYCLE)


func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	if mat != null:
		mi.set_surface_override_material(0, mat)
	parent.add_child(mi)
	return mi
