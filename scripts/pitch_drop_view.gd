extends Control
class_name PitchDropView
## Minimal procedural graphic representing the pitch drop experiment.

@export_range(0.0, 1.0) var drop_progress: float = 0.25:
	set(value):
		drop_progress = clampf(value, 0.0, 1.0)
		queue_redraw()

var _pulse_time: float = 0.0


func _process(delta: float) -> void:
	_pulse_time += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 10.0 or h <= 10.0:
		return

	var cx := w * 0.5
	var scale_unit := minf(w, h) * 0.004

	var glass_color := Color(0.55, 0.60, 0.68, 0.85)
	var stand_color := Color(0.28, 0.32, 0.38, 0.9)
	var pitch_color := Color(0.03, 0.035, 0.045, 1.0)
	var pitch_rim := Color(0.55, 0.43, 0.24, 0.55)
	var accent_color := Color(0.878, 0.624, 0.243, 0.85)
	var accent_highlight := Color(0.878, 0.624, 0.243, 0.45)

	# Lab stand base & rod
	var base_y := h * 0.86
	var base_half_w := 68.0 * scale_unit
	draw_line(
		Vector2(cx - base_half_w, base_y),
		Vector2(cx + base_half_w, base_y),
		stand_color,
		2.0
	)
	var rod_x := cx - 56.0 * scale_unit
	var rod_top_y := h * 0.14
	draw_line(Vector2(rod_x, base_y), Vector2(rod_x, rod_top_y), stand_color, 2.0)

	# Clamp arm holding the funnel
	var clamp_y := h * 0.28
	draw_line(Vector2(rod_x, clamp_y), Vector2(cx - 24.0 * scale_unit, clamp_y), stand_color, 1.5)

	# Funnel geometry
	var funnel_top_y := h * 0.18
	var funnel_cone_bottom_y := h * 0.42
	var funnel_stem_bottom_y := h * 0.50
	var funnel_top_half_w := 44.0 * scale_unit
	var stem_half_w := 7.0 * scale_unit

	# Pitch reservoir inside the funnel
	var pitch_fill_top_y := lerpf(funnel_top_y + 10.0 * scale_unit, funnel_cone_bottom_y - 6.0 * scale_unit, drop_progress * 0.15)
	var pitch_top_half_w := lerpf(funnel_top_half_w - 4.0 * scale_unit, stem_half_w, (pitch_fill_top_y - funnel_top_y) / (funnel_cone_bottom_y - funnel_top_y))

	var reservoir_pts := PackedVector2Array([
		Vector2(cx - pitch_top_half_w, pitch_fill_top_y),
		Vector2(cx + pitch_top_half_w, pitch_fill_top_y),
		Vector2(cx + stem_half_w, funnel_cone_bottom_y),
		Vector2(cx + stem_half_w, funnel_stem_bottom_y),
		Vector2(cx - stem_half_w, funnel_stem_bottom_y),
		Vector2(cx - stem_half_w, funnel_cone_bottom_y),
	])
	draw_colored_polygon(reservoir_pts, pitch_color)

	# Stretching pitch drop below the funnel stem
	var stretch_len := lerpf(10.0, 68.0, drop_progress) * scale_unit
	var drop_tip_y := funnel_stem_bottom_y + stretch_len
	var bulb_radius := lerpf(4.5, 11.5, drop_progress) * scale_unit
	var neck_half_w := lerpf(stem_half_w * 0.75, 2.2 * scale_unit, drop_progress)

	# Neck polygon connecting stem to bulb
	var neck_pts := PackedVector2Array([
		Vector2(cx - stem_half_w * 0.8, funnel_stem_bottom_y - 1.0),
		Vector2(cx + stem_half_w * 0.8, funnel_stem_bottom_y - 1.0),
		Vector2(cx + neck_half_w, drop_tip_y - bulb_radius * 0.6),
		Vector2(cx - neck_half_w, drop_tip_y - bulb_radius * 0.6),
	])
	draw_colored_polygon(neck_pts, pitch_color)
	draw_circle(Vector2(cx, drop_tip_y - bulb_radius * 0.2), bulb_radius, pitch_color)

	# Subtle specular highlight on the pitch bulb
	var pulse := 0.35 + 0.15 * sin(_pulse_time * 1.6)
	draw_arc(
		Vector2(cx, drop_tip_y - bulb_radius * 0.2),
		bulb_radius * 0.65,
		PI * 1.1,
		PI * 1.55,
		12,
		Color(0.878, 0.624, 0.243, pulse),
		1.4
	)
	draw_polyline(reservoir_pts, pitch_rim, 1.0)

	# Small amber status mark on the clamp arm
	draw_rect(
		Rect2(Vector2(rod_x - 3.0, clamp_y - 3.0), Vector2(6.0, 6.0)),
		accent_color
	)

	# Glass funnel outline
	var funnel_left := PackedVector2Array([
		Vector2(cx - funnel_top_half_w, funnel_top_y),
		Vector2(cx - stem_half_w, funnel_cone_bottom_y),
		Vector2(cx - stem_half_w, funnel_stem_bottom_y),
	])
	var funnel_right := PackedVector2Array([
		Vector2(cx + funnel_top_half_w, funnel_top_y),
		Vector2(cx + stem_half_w, funnel_cone_bottom_y),
		Vector2(cx + stem_half_w, funnel_stem_bottom_y),
	])
	draw_polyline(funnel_left, glass_color, 1.5)
	draw_polyline(funnel_right, glass_color, 1.5)
	draw_line(
		Vector2(cx - funnel_top_half_w, funnel_top_y),
		Vector2(cx + funnel_top_half_w, funnel_top_y),
		glass_color,
		1.5
	)

	# Collection beaker at the bottom
	var beaker_top_y := h * 0.70
	var beaker_bottom_y := base_y - 2.0
	var beaker_half_w := 30.0 * scale_unit
	var beaker_pts := PackedVector2Array([
		Vector2(cx - beaker_half_w, beaker_top_y),
		Vector2(cx - beaker_half_w, beaker_bottom_y),
		Vector2(cx + beaker_half_w, beaker_bottom_y),
		Vector2(cx + beaker_half_w, beaker_top_y),
	])
	draw_polyline(beaker_pts, glass_color, 1.5)

	# Subtle settled pitch pool at bottom of beaker
	var pool_top_y := beaker_bottom_y - 6.0 * scale_unit
	draw_rect(
		Rect2(
			Vector2(cx - beaker_half_w + 2.0, pool_top_y),
			Vector2((beaker_half_w - 2.0) * 2.0, 5.0 * scale_unit)
		),
		pitch_color
	)
	draw_line(
		Vector2(cx - beaker_half_w + 3.0, pool_top_y),
		Vector2(cx + beaker_half_w - 3.0, pool_top_y),
		accent_highlight,
		1.0
	)
