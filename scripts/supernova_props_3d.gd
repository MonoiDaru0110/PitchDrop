extends Node3D
class_name SupernovaProps3D
## Manages the 6 low-poly 3D solar/cosmic facility props around the Sun in Supernova3D.

const CYCLES := {
	"solar_probe": 30.0,
	"artificial_comet": 80.0,
	"prominence_gen": 120.0,
	"dyson_belt": 240.0,
	"stellar_engine": 480.0,
	"time_machine": 180.0,
}

const MAX_PROPS := {
	"solar_probe": 8,
	"artificial_comet": 6,
	"prominence_gen": 6,
	"dyson_belt": 5,
	"stellar_engine": 4,
	"time_machine": 4,
}

const VISUAL_ENABLED := {
	"solar_probe": true,
	"artificial_comet": true,
	"prominence_gen": false,
	"dyson_belt": true,
	"stellar_engine": false,
	"time_machine": false,
}

var speed_multiplier: float = 1.0

var _sim_times := {
	"solar_probe": 0.0,
	"artificial_comet": 0.0,
	"prominence_gen": 0.0,
	"dyson_belt": 0.0,
	"stellar_engine": 0.0,
	"time_machine": 0.0,
}

var _counts := {
	"solar_probe": 0,
	"artificial_comet": 0,
	"prominence_gen": 0,
	"dyson_belt": 0,
	"stellar_engine": 0,
	"time_machine": 0,
}

var _props := {
	"solar_probe": [],
	"artificial_comet": [],
	"prominence_gen": [],
	"dyson_belt": [],
	"stellar_engine": [],
	"time_machine": [],
}

var _mat_gold: StandardMaterial3D
var _mat_dark_metal: StandardMaterial3D
var _mat_solar_panel: StandardMaterial3D
var _mat_ice: StandardMaterial3D
var _mat_ion_tail: StandardMaterial3D
var _mat_plasma: StandardMaterial3D
var _mat_prominence: StandardMaterial3D
var _mat_mirror: StandardMaterial3D
var _mat_temporal_cyan: StandardMaterial3D
var _mat_warp_flash: StandardMaterial3D


func _ready() -> void:
	_init_materials()
	_build_solar_probes()
	_build_artificial_comets()
	_build_prominence_gens()
	_build_dyson_spheres()
	_build_stellar_engines()
	_build_time_machines()
	_apply_visibility()


func set_facility_count(facility_id: String, count: int) -> void:
	if _counts.has(facility_id):
		if not bool(VISUAL_ENABLED.get(facility_id, false)):
			_counts[facility_id] = 0
		else:
			var max_c: int = MAX_PROPS[facility_id]
			_counts[facility_id] = clampi(count, 0, max_c)
		_apply_visibility()


func _apply_visibility() -> void:
	for key in _props.keys():
		var visible_count: int = _counts[key]
		var list: Array = _props[key]
		for i in range(list.size()):
			var root: Node3D = list[i]["root"]
			if root != null:
				root.visible = i < visible_count


func _process(delta: float) -> void:
	var eff_rate: float = 1.0 + log(1.0 + maxf(0.0, speed_multiplier)) * 0.35
	for key in _sim_times.keys():
		if _counts[key] > 0:
			_sim_times[key] += delta * eff_rate

	if _counts["solar_probe"] > 0:
		_animate_solar_probes()
	if _counts["artificial_comet"] > 0:
		_animate_artificial_comets()
	if _counts["prominence_gen"] > 0:
		_animate_prominence_gens()
	if _counts["dyson_belt"] > 0:
		_animate_dyson_spheres()
	if _counts["stellar_engine"] > 0:
		_animate_stellar_engines()
	if _counts["time_machine"] > 0:
		_animate_time_machines()


func _init_materials() -> void:
	_mat_gold = _make_mat(Color(0.95, 0.76, 0.28), 0.70, 0.32)
	_mat_dark_metal = _make_mat(Color(0.22, 0.25, 0.30), 0.45, 0.52)
	_mat_solar_panel = _make_mat(Color(0.18, 0.42, 0.78), 0.35, 0.30)
	_mat_ice = _make_mat(Color(0.85, 0.96, 1.0), 0.0, 0.40, Color(0.55, 0.85, 1.0), 0.90)

	_mat_ion_tail = StandardMaterial3D.new()
	_mat_ion_tail.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_ion_tail.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_ion_tail.albedo_color = Color(0.45, 0.84, 1.0, 0.58)

	_mat_plasma = _make_mat(Color(1.0, 0.48, 0.16), 0.0, 0.3, Color(1.0, 0.42, 0.12), 1.8)

	_mat_prominence = StandardMaterial3D.new()
	_mat_prominence.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_prominence.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_prominence.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_prominence.albedo_texture = _create_prominence_texture()
	_mat_prominence.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mat_prominence.albedo_color = Color(1.0, 0.92, 0.82, 0.92)

	_mat_mirror = _make_mat(Color(0.90, 0.92, 0.98), 0.85, 0.18)

	_mat_temporal_cyan = _make_mat(Color(0.36, 0.96, 1.0), 0.0, 0.2, Color(0.28, 0.92, 1.0), 2.2)

	_mat_warp_flash = StandardMaterial3D.new()
	_mat_warp_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_warp_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_warp_flash.albedo_color = Color(0.75, 0.98, 1.0, 0.85)


func _make_mat(
	col: Color,
	metallic: float,
	roughness: float,
	emit_col: Color = Color.BLACK,
	emit_energy: float = 0.0
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metallic
	m.roughness = roughness
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_energy
	return m


func _create_prominence_texture() -> ImageTexture:
	# Low-res 8x16 plasma arch texture (fiery core -> deep orange/red outer rim)
	var img := Image.create(8, 16, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4096
	for y in range(16):
		var v := float(y) / 15.0
		for x in range(8):
			var u := float(x) / 7.0
			var edge := 1.0 - absf(u * 2.0 - 1.0)
			var streak := 0.72 + 0.28 * rng.randf()
			var heat := clampf(edge * streak * (1.0 - v * 0.25), 0.0, 1.0)
			var col: Color
			if heat > 0.68:
				col = Color(1.0, 0.92, 0.56, 0.95)
			elif heat > 0.38:
				col = Color(1.0, 0.52, 0.14, 0.88)
			elif heat > 0.16:
				col = Color(0.90, 0.22, 0.08, 0.68)
			else:
				col = Color(0.65, 0.10, 0.04, 0.18)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	if mat != null:
		mi.set_surface_override_material(0, mat)
	parent.add_child(mi)
	return mi


# --- 1. SOLAR PROBE (Fastest: 30s orbit) ---
func _build_solar_probes() -> void:
	_props["solar_probe"].clear()
	var configs := [
		{"radius": 1.48, "tilt": Vector3(0.28, 0.0, 0.18), "phase": 0.00, "scale": 1.00},
		{"radius": 1.62, "tilt": Vector3(-0.35, 0.8, 0.24), "phase": 0.37, "scale": 0.94},
		{"radius": 1.54, "tilt": Vector3(0.42, 1.6, -0.30), "phase": 0.71, "scale": 0.92},
		{"radius": 1.75, "tilt": Vector3(-0.22, 2.4, -0.18), "phase": 0.19, "scale": 0.90},
		{"radius": 1.68, "tilt": Vector3(0.55, 0.5, -0.40), "phase": 0.54, "scale": 0.88},
		{"radius": 1.82, "tilt": Vector3(-0.48, 1.9, 0.32), "phase": 0.86, "scale": 0.86},
		{"radius": 1.42, "tilt": Vector3(0.15, 2.9, 0.45), "phase": 0.43, "scale": 0.84},
		{"radius": 1.88, "tilt": Vector3(-0.62, 0.3, -0.22), "phase": 0.63, "scale": 0.82},
	]
	for cfg in configs:
		var orbit_pivot := Node3D.new()
		orbit_pivot.rotation = cfg["tilt"]
		add_child(orbit_pivot)

		var craft := Node3D.new()
		craft.scale = Vector3.ONE * float(cfg["scale"])
		orbit_pivot.add_child(craft)

		var shield_mesh := CylinderMesh.new()
		shield_mesh.top_radius = 0.09
		shield_mesh.bottom_radius = 0.09
		shield_mesh.height = 0.02
		shield_mesh.radial_segments = 8
		var shield := _add_mesh(craft, shield_mesh, _mat_gold, Vector3(0, 0, -0.06))
		shield.rotation.x = PI * 0.5

		var body_mesh := BoxMesh.new()
		body_mesh.size = Vector3(0.06, 0.06, 0.11)
		_add_mesh(craft, body_mesh, _mat_dark_metal, Vector3(0, 0, 0.01))

		var wing_mesh := BoxMesh.new()
		wing_mesh.size = Vector3(0.28, 0.008, 0.055)
		_add_mesh(craft, wing_mesh, _mat_solar_panel, Vector3(0, 0, 0.02))

		var dish_mesh := CylinderMesh.new()
		dish_mesh.top_radius = 0.045
		dish_mesh.bottom_radius = 0.012
		dish_mesh.height = 0.03
		dish_mesh.radial_segments = 8
		var dish := _add_mesh(craft, dish_mesh, _mat_gold, Vector3(0, 0.03, 0.07))
		dish.rotation.x = PI * 0.35

		_props["solar_probe"].append({
			"root": orbit_pivot,
			"craft": craft,
			"radius": cfg["radius"],
			"phase": cfg["phase"],
		})


func _animate_solar_probes() -> void:
	var base_t: float = _sim_times["solar_probe"]
	var cycle: float = CYCLES["solar_probe"]
	var list: Array = _props["solar_probe"]
	for i in range(mini(_counts["solar_probe"], list.size())):
		var inst: Dictionary = list[i]
		var t: float = base_t + float(inst["phase"]) * cycle
		var ang: float = TAU * (t / cycle)
		var r: float = float(inst["radius"])
		var craft: Node3D = inst["craft"]
		craft.position = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		craft.look_at(global_position, Vector3.UP)


# --- 2. ARTIFICIAL COMET (2nd: high-eccentricity Keplerian orbits, ~95% off-screen, outside Dyson sphere, varied periods) ---
func _build_artificial_comets() -> void:
	_props["artificial_comet"].clear()
	var configs := [
		{"a": 11.5, "e": 0.78, "period": 55.0,  "tilt": Vector3(0.20, 0.35, 0.28),  "phase": 0.04, "scale": 1.10},
		{"a": 13.0, "e": 0.80, "period": 73.0,  "tilt": Vector3(-0.32, 1.45, -0.22), "phase": 0.28, "scale": 1.00},
		{"a": 12.2, "e": 0.77, "period": 94.0,  "tilt": Vector3(0.42, 2.55, 0.16),  "phase": 0.51, "scale": 0.95},
		{"a": 14.5, "e": 0.81, "period": 118.0, "tilt": Vector3(-0.18, 0.90, 0.40), "phase": 0.73, "scale": 0.92},
		{"a": 13.8, "e": 0.79, "period": 145.0, "tilt": Vector3(0.28, 3.15, -0.34), "phase": 0.16, "scale": 0.90},
		{"a": 15.5, "e": 0.82, "period": 179.0, "tilt": Vector3(-0.40, 2.05, 0.14), "phase": 0.62, "scale": 0.88},
	]
	for cfg in configs:
		var orbit_pivot := Node3D.new()
		orbit_pivot.rotation = cfg["tilt"]
		add_child(orbit_pivot)

		var comet := Node3D.new()
		comet.scale = Vector3.ONE * float(cfg["scale"])
		orbit_pivot.add_child(comet)

		var nuc_mesh := SphereMesh.new()
		nuc_mesh.radius = 0.075
		nuc_mesh.height = 0.15
		nuc_mesh.radial_segments = 8
		nuc_mesh.rings = 4
		_add_mesh(comet, nuc_mesh, _mat_ice, Vector3.ZERO)

		var tail_pivot := Node3D.new()
		comet.add_child(tail_pivot)

		var tail_mesh := CylinderMesh.new()
		tail_mesh.top_radius = 0.006
		tail_mesh.bottom_radius = 0.075
		tail_mesh.height = 0.85
		tail_mesh.radial_segments = 8
		var tail := _add_mesh(tail_pivot, tail_mesh, _mat_ion_tail, Vector3(0, 0, 0.44))
		tail.rotation.x = PI * 0.5

		_props["artificial_comet"].append({
			"root": orbit_pivot,
			"comet": comet,
			"tail_pivot": tail_pivot,
			"a": cfg["a"],
			"e": cfg["e"],
			"period": cfg["period"],
			"phase": cfg["phase"],
		})


func _animate_artificial_comets() -> void:
	var base_t: float = _sim_times["artificial_comet"]
	var list: Array = _props["artificial_comet"]
	for i in range(mini(_counts["artificial_comet"], list.size())):
		var inst: Dictionary = list[i]
		var period: float = float(inst["period"])
		var a: float = float(inst["a"])
		var e: float = float(inst["e"])
		var b: float = a * sqrt(maxf(0.01, 1.0 - e * e))
		var shift: float = a * e

		# Solve Kepler's equation M = E - e*sin(E) so comets whip past perihelion and linger off-screen (~95% of period)
		var mean_anom: float = fposmod(TAU * ((base_t / period) + float(inst["phase"])), TAU)
		var ecc_anom: float = mean_anom + e * sin(mean_anom)
		for _it in range(3):
			ecc_anom -= (ecc_anom - e * sin(ecc_anom) - mean_anom) / (1.0 - e * cos(ecc_anom))

		var comet: Node3D = inst["comet"]
		comet.position = Vector3(cos(ecc_anom) * a - shift, 0.0, sin(ecc_anom) * b)
		comet.look_at(global_position, Vector3.UP)
		var dist := comet.position.length()
		var tail_scale := clampf(4.2 / maxf(dist, 2.0), 0.35, 1.55)
		(inst["tail_pivot"] as Node3D).scale = Vector3(1.0, 1.0, tail_scale)


# --- 3. PROMINENCE (No device mesh — low-poly, low-tex solar prominence arches erupting from Sun) ---
func _build_prominence_gens() -> void:
	_props["prominence_gen"].clear()
	var configs := [
		{"rot": Vector3(0.0, 0.3, 0.25), "phase": 0.00, "scale": 1.00},
		{"rot": Vector3(0.35, 1.4, -0.40), "phase": 0.22, "scale": 0.92},
		{"rot": Vector3(-0.28, 2.6, 0.52), "phase": 0.45, "scale": 0.96},
		{"rot": Vector3(0.45, 3.8, -0.22), "phase": 0.67, "scale": 0.88},
		{"rot": Vector3(-0.42, 4.9, 0.34), "phase": 0.83, "scale": 0.94},
		{"rot": Vector3(0.18, 5.7, -0.58), "phase": 0.11, "scale": 0.90},
	]
	for cfg in configs:
		var root := Node3D.new()
		root.rotation = cfg["rot"]
		add_child(root)

		var arch := Node3D.new()
		arch.scale = Vector3.ONE * float(cfg["scale"])
		root.add_child(arch)

		# Low-poly segmented plasma arch anchored at solar limb (x ~ 0.40) arching outward
		var seg_mesh := BoxMesh.new()
		seg_mesh.size = Vector3(0.065, 0.095, 0.045)
		var seg_count := 8
		for s_idx in range(seg_count):
			var u := float(s_idx) / float(seg_count - 1)
			var theta := lerpf(-0.46, 0.46, u)
			var r_arch := 0.40 + sin(u * PI) * 0.44
			var seg_pos := Vector3(cos(theta) * r_arch, sin(theta) * r_arch, 0.0)
			var seg := _add_mesh(arch, seg_mesh, _mat_prominence, seg_pos)
			seg.rotation.z = theta

		_props["prominence_gen"].append({
			"root": root,
			"arch": arch,
			"base_rot": cfg["rot"],
			"base_scale": cfg["scale"],
			"phase": cfg["phase"],
		})


func _animate_prominence_gens() -> void:
	var base_t: float = _sim_times["prominence_gen"]
	var cycle: float = CYCLES["prominence_gen"]
	var list: Array = _props["prominence_gen"]
	for i in range(mini(_counts["prominence_gen"], list.size())):
		var inst: Dictionary = list[i]
		var t: float = base_t + float(inst["phase"]) * cycle
		var root: Node3D = inst["root"]
		var base_rot: Vector3 = inst["base_rot"]
		root.rotation.y = base_rot.y + TAU * (t / cycle)
		var erupt := 0.70 + 0.45 * (0.5 + 0.5 * sin(t * 0.85))
		var bs: float = float(inst["base_scale"])
		(inst["arch"] as Node3D).scale = Vector3(bs * erupt, bs * (0.85 + 0.25 * erupt), bs)


# --- 4. DYSON SPHERE (Partial shell segments building up from top & bottom around the Sun) ---
func _build_dyson_spheres() -> void:
	_props["dyson_belt"].clear()
	# Each owned level adds curved spherical shell bands/caps above and below the Sun
	var configs := [
		{"lat_deg": 62.0, "height_rad": 0.34, "radius": 2.02, "segments": 10, "phase": 0.00, "dir": 1.0},   # North polar cap
		{"lat_deg": -62.0, "height_rad": 0.34, "radius": 2.02, "segments": 10, "phase": 0.25, "dir": -1.0}, # South polar cap
		{"lat_deg": 32.0, "height_rad": 0.30, "radius": 2.10, "segments": 14, "phase": 0.50, "dir": 1.0},   # Upper mid-latitude shell
		{"lat_deg": -32.0, "height_rad": 0.30, "radius": 2.10, "segments": 14, "phase": 0.75, "dir": -1.0}, # Lower mid-latitude shell
		{"lat_deg": 0.0, "height_rad": 0.26, "radius": 2.18, "segments": 16, "phase": 0.12, "dir": 1.0},    # Equatorial lattice band
	]
	for cfg in configs:
		var shell_root := Node3D.new()
		shell_root.rotation = Vector3(0.22, 0.0, 0.14)
		add_child(shell_root)

		var spin_root := Node3D.new()
		shell_root.add_child(spin_root)

		var seg_count: int = int(cfg["segments"])
		var r: float = float(cfg["radius"])
		var lat_rad: float = deg_to_rad(float(cfg["lat_deg"]))
		var h_rad: float = float(cfg["height_rad"])
		var ring_r: float = cos(lat_rad) * r
		var ring_y: float = sin(lat_rad) * r
		var arc_w: float = (TAU * ring_r / float(seg_count)) * 0.82
		var arc_h: float = r * h_rad

		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(arc_w, arc_h, 0.025)
		var rib_mesh := BoxMesh.new()
		rib_mesh.size = Vector3(arc_w * 1.08, 0.028, 0.036)

		for s_idx in range(seg_count):
			var a := TAU * float(s_idx) / float(seg_count)
			var seg_holder := Node3D.new()
			seg_holder.position = Vector3(cos(a) * ring_r, ring_y, sin(a) * ring_r)
			seg_holder.rotation.y = -a + PI * 0.5
			seg_holder.rotate_object_local(Vector3.RIGHT, -lat_rad)
			spin_root.add_child(seg_holder)
			_add_mesh(seg_holder, panel_mesh, _mat_solar_panel, Vector3.ZERO)
			_add_mesh(seg_holder, rib_mesh, _mat_gold, Vector3(0, arc_h * 0.5, 0))
			_add_mesh(seg_holder, rib_mesh, _mat_gold, Vector3(0, -arc_h * 0.5, 0))

		_props["dyson_belt"].append({
			"root": shell_root,
			"spin": spin_root,
			"phase": cfg["phase"],
			"dir": cfg["dir"],
		})


func _animate_dyson_spheres() -> void:
	var base_t: float = _sim_times["dyson_belt"]
	var cycle: float = CYCLES["dyson_belt"]
	var list: Array = _props["dyson_belt"]
	for i in range(mini(_counts["dyson_belt"], list.size())):
		var inst: Dictionary = list[i]
		var t: float = base_t + float(inst["phase"]) * cycle
		(inst["spin"] as Node3D).rotation.y = float(inst["dir"]) * TAU * (t / cycle)


# --- 5. STELLAR ENGINE / SHKADOV THRUSTER (5th: 480s slow drift) ---
func _build_stellar_engines() -> void:
	_props["stellar_engine"].clear()
	var configs := [
		{"radius": 2.55, "tilt": Vector3(0.12, 0.0, 0.08), "phase": 0.08, "scale": 1.00},
		{"radius": 2.70, "tilt": Vector3(-0.22, 1.5, -0.18), "phase": 0.34, "scale": 0.92},
		{"radius": 2.62, "tilt": Vector3(0.30, 3.1, 0.20), "phase": 0.61, "scale": 0.88},
		{"radius": 2.78, "tilt": Vector3(-0.15, 4.7, -0.25), "phase": 0.85, "scale": 0.84},
	]
	for cfg in configs:
		var orbit_pivot := Node3D.new()
		orbit_pivot.rotation = cfg["tilt"]
		add_child(orbit_pivot)

		var eng := Node3D.new()
		eng.scale = Vector3.ONE * float(cfg["scale"])
		orbit_pivot.add_child(eng)

		var plate_mesh := BoxMesh.new()
		plate_mesh.size = Vector3(0.18, 0.42, 0.025)
		for p_idx in range(-3, 4):
			var ang := float(p_idx) * 0.22
			var px := sin(ang) * 0.42
			var pz := (1.0 - cos(ang)) * 0.38
			var plate := _add_mesh(eng, plate_mesh, _mat_mirror, Vector3(px, 0, pz))
			plate.rotation.y = -ang

		var spine_mesh := BoxMesh.new()
		spine_mesh.size = Vector3(0.06, 0.06, 0.26)
		_add_mesh(eng, spine_mesh, _mat_dark_metal, Vector3(0, 0, 0.14))

		var jet_mesh := CylinderMesh.new()
		jet_mesh.top_radius = 0.02
		jet_mesh.bottom_radius = 0.11
		jet_mesh.height = 0.48
		jet_mesh.radial_segments = 8
		var jet := _add_mesh(eng, jet_mesh, _mat_plasma, Vector3(0, 0, 0.46))
		jet.rotation.x = PI * 0.5

		_props["stellar_engine"].append({
			"root": orbit_pivot,
			"eng": eng,
			"jet": jet,
			"radius": cfg["radius"],
			"phase": cfg["phase"],
		})


func _animate_stellar_engines() -> void:
	var base_t: float = _sim_times["stellar_engine"]
	var cycle: float = CYCLES["stellar_engine"]
	var list: Array = _props["stellar_engine"]
	for i in range(mini(_counts["stellar_engine"], list.size())):
		var inst: Dictionary = list[i]
		var t: float = base_t + float(inst["phase"]) * cycle
		var ang: float = TAU * (t / cycle)
		var r: float = float(inst["radius"])
		var eng: Node3D = inst["eng"]
		eng.position = Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		eng.look_at(global_position, Vector3.UP)
		var jet_pulse := 0.85 + 0.25 * sin(t * 1.4)
		(inst["jet"] as Node3D).scale = Vector3(1.0, jet_pulse, 1.0)


# --- 6. TIME MACHINE (Periodically flashes in near Sun, hovers, flashes out, repeats) ---
func _build_time_machines() -> void:
	_props["time_machine"].clear()
	var configs := [
		{"pos": Vector3(1.75, 0.92, 0.65), "scale": 1.00, "phase": 0.00},
		{"pos": Vector3(-1.82, -0.86, 0.72), "scale": 0.94, "phase": 0.27},
		{"pos": Vector3(-1.68, 1.02, -0.45), "scale": 0.90, "phase": 0.53},
		{"pos": Vector3(1.78, -0.94, -0.50), "scale": 0.86, "phase": 0.78},
	]
	for cfg in configs:
		var root := Node3D.new()
		root.position = cfg["pos"]
		add_child(root)

		var body := Node3D.new()
		root.add_child(body)

		var core_mesh := SphereMesh.new()
		core_mesh.radius = 0.085
		core_mesh.height = 0.17
		core_mesh.radial_segments = 10
		core_mesh.rings = 5
		var core := _add_mesh(body, core_mesh, _mat_temporal_cyan, Vector3.ZERO)

		var ring_outer_mesh := TorusMesh.new()
		ring_outer_mesh.inner_radius = 0.24
		ring_outer_mesh.outer_radius = 0.28
		ring_outer_mesh.rings = 16
		ring_outer_mesh.ring_segments = 6

		var ring_mid_mesh := TorusMesh.new()
		ring_mid_mesh.inner_radius = 0.185
		ring_mid_mesh.outer_radius = 0.22
		ring_mid_mesh.rings = 14
		ring_mid_mesh.ring_segments = 6

		var ring_inner_mesh := TorusMesh.new()
		ring_inner_mesh.inner_radius = 0.13
		ring_inner_mesh.outer_radius = 0.16
		ring_inner_mesh.rings = 12
		ring_inner_mesh.ring_segments = 6

		var ring_a := Node3D.new()
		body.add_child(ring_a)
		_add_mesh(ring_a, ring_outer_mesh, _mat_gold, Vector3.ZERO)

		var ring_b := Node3D.new()
		body.add_child(ring_b)
		_add_mesh(ring_b, ring_mid_mesh, _mat_dark_metal, Vector3.ZERO)

		var ring_c := Node3D.new()
		body.add_child(ring_c)
		_add_mesh(ring_c, ring_inner_mesh, _mat_gold, Vector3.ZERO)

		# Warp flash sphere for appear/disappear burst
		var flash_mesh := SphereMesh.new()
		flash_mesh.radius = 0.34
		flash_mesh.height = 0.68
		flash_mesh.radial_segments = 10
		flash_mesh.rings = 5
		var flash := _add_mesh(root, flash_mesh, _mat_warp_flash, Vector3.ZERO)
		flash.visible = false

		_props["time_machine"].append({
			"root": root,
			"body": body,
			"flash": flash,
			"base_pos": cfg["pos"],
			"base_scale": cfg["scale"],
			"core": core,
			"ring_a": ring_a,
			"ring_b": ring_b,
			"ring_c": ring_c,
			"phase": cfg["phase"],
		})


func _animate_time_machines() -> void:
	var base_t: float = _sim_times["time_machine"]
	var cycle: float = CYCLES["time_machine"]
	var list: Array = _props["time_machine"]
	for i in range(mini(_counts["time_machine"], list.size())):
		var inst: Dictionary = list[i]
		var t: float = base_t + float(inst["phase"]) * cycle
		var u := fposmod(t / cycle, 1.0)
		var root: Node3D = inst["root"]
		var body: Node3D = inst["body"]
		var flash: MeshInstance3D = inst["flash"]
		var bs: float = float(inst["base_scale"])

		# 0.00..0.08: flash in, 0.08..0.44: hover & spin, 0.44..0.52: flash out, 0.52..1.00: vanished
		var body_scale := 0.0
		var flash_scale := 0.0
		if u < 0.08:
			var k := u / 0.08
			body_scale = smoothstep(0.25, 1.0, k)
			flash_scale = sin(k * PI) * 1.45
		elif u < 0.44:
			body_scale = 1.0
		elif u < 0.52:
			var k := (u - 0.44) / 0.08
			body_scale = 1.0 - smoothstep(0.0, 0.75, k)
			flash_scale = sin(k * PI) * 1.45

		body.visible = body_scale > 0.01
		body.scale = Vector3.ONE * (bs * body_scale)
		flash.visible = flash_scale > 0.02
		flash.scale = Vector3.ONE * (bs * flash_scale)

		if body.visible:
			var ang: float = TAU * u * 2.0
			var base_p: Vector3 = inst["base_pos"]
			root.position = base_p + Vector3(0.0, sin(ang * 2.0) * 0.06, 0.0)
			(inst["ring_a"] as Node3D).rotation = Vector3(ang * 1.5, ang, 0.0)
			(inst["ring_b"] as Node3D).rotation = Vector3(0.0, -ang * 2.0, ang * 1.5)
			(inst["ring_c"] as Node3D).rotation = Vector3(-ang * 2.5, 0.0, ang * 2.0)
			var core_s := 0.92 + 0.16 * sin(t * 2.4)
			(inst["core"] as Node3D).scale = Vector3.ONE * core_s
