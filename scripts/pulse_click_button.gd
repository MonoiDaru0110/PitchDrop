extends Button
class_name PulseClickButton
## Left-aligned chronometer clicker with TP/click readout (top-right) and pulse graph (bottom-right).

const BOLD_DOT_FONT := preload("res://resources/bold_dot_font.tres")
const ACCENT_ORANGE := Color(1.0, 0.52, 0.14, 1.0)
const DIAL_SLATE := Color(0.28, 0.33, 0.40, 0.85)
const DIAL_MUTED := Color(0.545098, 0.580392, 0.619608, 1.0)
const DIAL_DARK := Color(0.065, 0.075, 0.095, 1.0)
const HAND_WHITE := Color(0.92, 0.94, 0.96, 1.0)
const COMBO_GREEN := Color(0.08, 0.90, 0.58, 1.0)

const WAVE_SAMPLES := 40

var click_amount: float = 1.0
var show_combo_mult: bool = false
var combo_multiplier: float = 1.0
var combo_max_multiplier: float = 2.0
var show_click_time: bool = false
var click_time_seconds: float = 0.0
var time_scale: float = 1.0
var reverse_on_click: bool = false
var tp_mult_prefix: String = "TP生産倍率 "

var _angle: float = -PI * 0.5
var _minute_angle: float = -PI * 0.5
var _press_bounce: float = 0.0
var _pulse: float = 0.0
var _hover_amount: float = 0.0
var _wave_history: PackedFloat32Array = PackedFloat32Array()
var _mult_history: PackedFloat32Array = PackedFloat32Array()
var _wave_timer: float = 0.0
var _pending_spike: float = 0.0
var _floating_texts: Array[Dictionary] = []
var _audio_player: AudioStreamPlayer
var _tick_stream: AudioStreamWAV


func _ready() -> void:
	text = ""
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_wave_history.resize(WAVE_SAMPLES)
	_wave_history.fill(0.0)
	_mult_history.resize(WAVE_SAMPLES)
	_mult_history.fill(0.0)
	_setup_tick_audio()
	pressed.connect(_on_pressed)


func _process(delta: float) -> void:
	var hand_step := delta * 0.55 * time_scale
	_angle += hand_step
	_minute_angle += hand_step / 12.0

	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 2.8)
	if _press_bounce > 0.0:
		_press_bounce = maxf(0.0, _press_bounce - delta * 6.5)

	var target_hover := 1.0 if is_hovered() else 0.0
	_hover_amount = lerpf(_hover_amount, target_hover, minf(1.0, delta * 12.0))

	_wave_timer += delta * time_scale
	if _wave_timer >= 0.033:
		_wave_timer -= 0.033
		for i in range(WAVE_SAMPLES - 1):
			_wave_history[i] = _wave_history[i + 1]
			_mult_history[i] = _mult_history[i + 1]
		_wave_history[WAVE_SAMPLES - 1] = _pending_spike
		var max_bonus := maxf(0.1, combo_max_multiplier - 1.0)
		_mult_history[WAVE_SAMPLES - 1] = clampf((combo_multiplier - 1.0) / max_bonus, 0.0, 1.0)
		_pending_spike *= 0.35

	for i in range(_floating_texts.size() - 1, -1, -1):
		var ft := _floating_texts[i]
		ft["life"] -= delta * 1.4
		ft["pos"].y -= delta * 52.0
		if ft["life"] <= 0.0:
			_floating_texts.remove_at(i)

	queue_redraw()


func get_click_global_rect() -> Rect2:
	var base_r := _get_base_r()
	var chron_center := _get_chron_center(base_r)
	var br := base_r * 1.15
	var local_rect := Rect2(chron_center - Vector2(br, br), Vector2(br * 2.0, br * 2.0))
	return Rect2(global_position + local_rect.position, local_rect.size)


func _has_point(point: Vector2) -> bool:
	var base_r := _get_base_r()
	var chron_center := _get_chron_center(base_r)
	var br := base_r * 1.15
	var hit_rect := Rect2(chron_center - Vector2(br, br), Vector2(br * 2.0, br * 2.0))
	return hit_rect.has_point(point)


func _get_base_r() -> float:
	return minf(size.x * 0.22, size.y * 0.40)


func _get_chron_center(base_r: float) -> Vector2:
	return Vector2(8.0 + base_r * 1.12, size.y * 0.5)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 40.0 or h <= 20.0:
		return

	var side_margin := 8.0
	var base_r := _get_base_r()
	var chron_center := _get_chron_center(base_r)
	var bounce_scale := 1.0 - sin(_press_bounce * PI) * 0.075
	var r := base_r * bounce_scale

	# --- RIGHT SIDE: Top half (TP/click) & Bottom half (Pulse Graph) ---
	var right_start := chron_center.x + base_r * 1.26
	var right_end := w - side_margin
	var right_w := right_end - right_start
	if right_w > 40.0:
		var split_y := h * 0.48
		# Thin horizontal axis from chronometer to right edge
		var rail_col := Color(DIAL_SLATE.r, DIAL_SLATE.g, DIAL_SLATE.b, 0.35)
		draw_line(Vector2(chron_center.x + base_r * 1.12, split_y), Vector2(right_end, split_y), rail_col, 1.0)

		# Upper half: TP/click -> optional time/click -> optional TP multiplier
		var line_count := 1 + int(show_click_time) + int(show_combo_mult)
		var base_y := split_y - (8.0 if line_count >= 3 else 10.0)
		var line_step := 20.0 if line_count >= 3 else 24.0
		var tp_click_y := base_y - float(line_count - 1) * line_step
		draw_string(
			BOLD_DOT_FONT,
			Vector2(right_start, tp_click_y),
			"%s TP/click" % _format_tp(click_amount),
			HORIZONTAL_ALIGNMENT_LEFT,
			right_w,
			20,
			ACCENT_ORANGE
		)
		var next_y := tp_click_y + line_step
		if show_click_time:
			draw_string(
				BOLD_DOT_FONT,
				Vector2(right_start, next_y),
				"%s/click" % _format_highest_time_unit(click_time_seconds),
				HORIZONTAL_ALIGNMENT_LEFT,
				right_w,
				15,
				HAND_WHITE
			)
			next_y += line_step
		if show_combo_mult:
			var prefix := tp_mult_prefix
			draw_string(
				BOLD_DOT_FONT,
				Vector2(right_start, next_y),
				prefix,
				HORIZONTAL_ALIGNMENT_LEFT,
				right_w,
				15,
				HAND_WHITE
			)
			var prefix_w := BOLD_DOT_FONT.get_string_size(prefix, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			draw_string(
				BOLD_DOT_FONT,
				Vector2(right_start + prefix_w, next_y),
				"x%.1f" % combo_multiplier,
				HORIZONTAL_ALIGNMENT_LEFT,
				maxf(10.0, right_w - prefix_w),
				16,
				COMBO_GREEN
			)

		# Lower half: Pulse graph
		var graph_top := split_y + 10.0
		var graph_h := (h - 10.0) - graph_top
		if graph_h > 20.0:
			_draw_pulse_meter(right_start, graph_top, right_w, graph_h)

	# --- LEFT: Octagonal Mechanical Chronometer ---
	var outer_pts := _make_polygon(chron_center, r * 1.06, 8, PI / 8.0)
	draw_colored_polygon(outer_pts, DIAL_DARK)
	var rim_color := DIAL_SLATE.lerp(ACCENT_ORANGE, _hover_amount * 0.45 + _pulse * 0.55)
	_draw_closed_polyline(outer_pts, rim_color, 1.5)

	var inner_pts := _make_polygon(chron_center, r * 0.84, 12, 0.0)
	_draw_closed_polyline(inner_pts, Color(DIAL_SLATE.r, DIAL_SLATE.g, DIAL_SLATE.b, 0.45), 1.0)

	for i in range(12):
		var a := (TAU * float(i) / 12.0) - PI * 0.5
		var dir := Vector2(cos(a), sin(a))
		var is_cardinal := (i % 3 == 0)
		var inner_len := r * (0.68 if is_cardinal else 0.75)
		var outer_len := r * 0.84
		var tick_col := HAND_WHITE if is_cardinal else DIAL_SLATE
		draw_line(chron_center + dir * inner_len, chron_center + dir * outer_len, tick_col, 2.0 if is_cardinal else 1.0)

	if _pulse > 0.01:
		var wave_t := 1.0 - _pulse
		var wave_r := base_r * lerpf(1.02, 1.28, wave_t)
		var wave_pts := _make_polygon(chron_center, wave_r, 8, PI / 8.0)
		var wave_col := Color(ACCENT_ORANGE.r, ACCENT_ORANGE.g, ACCENT_ORANGE.b, _pulse * 0.8)
		_draw_closed_polyline(wave_pts, wave_col, 2.0)

	if _hover_amount > 0.02:
		var br := base_r * 1.15
		var blen := 9.0
		var bcol := Color(ACCENT_ORANGE.r, ACCENT_ORANGE.g, ACCENT_ORANGE.b, _hover_amount * 0.7)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var corner := chron_center + Vector2(sx * br, sy * br)
				draw_line(corner, corner + Vector2(-sx * blen, 0.0), bcol, 1.5)
				draw_line(corner, corner + Vector2(0.0, -sy * blen), bcol, 1.5)

	var min_dir := Vector2(cos(_minute_angle), sin(_minute_angle))
	draw_line(chron_center - min_dir * (r * 0.12), chron_center + min_dir * (r * 0.50), HAND_WHITE, 2.5)

	var sec_dir := Vector2(cos(_angle), sin(_angle))
	draw_line(chron_center - sec_dir * (r * 0.18), chron_center + sec_dir * (r * 0.74), ACCENT_ORANGE, 2.0)

	var sq := lerpf(6.0, 9.0, _pulse)
	draw_rect(Rect2(chron_center - Vector2(sq * 0.5, sq * 0.5), Vector2(sq, sq)), ACCENT_ORANGE)

	# Floating click-time feedback (white text with dark outline/shadow)
	for ft in _floating_texts:
		var a := clampf(ft["life"], 0.0, 1.0)
		var shadow_col := Color(0.02, 0.025, 0.035, a * 0.95)
		var text_col := Color(HAND_WHITE.r, HAND_WHITE.g, HAND_WHITE.b, a)
		for off in [Vector2(-1.5, -1.5), Vector2(1.5, -1.5), Vector2(-1.5, 1.5), Vector2(2.0, 2.0)]:
			draw_string(BOLD_DOT_FONT, ft["pos"] + off, ft["text"], HORIZONTAL_ALIGNMENT_CENTER, -1, 24, shadow_col)
		draw_string(BOLD_DOT_FONT, ft["pos"], ft["text"], HORIZONTAL_ALIGNMENT_CENTER, -1, 24, text_col)


func _draw_pulse_meter(box_x: float, box_y: float, box_w: float, box_h: float) -> void:
	draw_rect(Rect2(Vector2(box_x, box_y), Vector2(box_w, box_h)), DIAL_DARK)
	draw_rect(Rect2(Vector2(box_x, box_y), Vector2(box_w, box_h)), Color(DIAL_SLATE.r, DIAL_SLATE.g, DIAL_SLATE.b, 0.45), false, 1.0)

	var wave_pts := PackedVector2Array()
	var mult_pts := PackedVector2Array()
	var orange_base_y := box_y + box_h * 0.86
	var green_base_y := box_y + box_h * 0.70
	for i in range(WAVE_SAMPLES):
		var t := float(i) / float(WAVE_SAMPLES - 1)
		var px := box_x + 4.0 + t * (box_w - 8.0)
		var py := orange_base_y - _wave_history[i] * (box_h * 0.66)
		wave_pts.append(Vector2(px, py))
		if show_combo_mult:
			var my := green_base_y - _mult_history[i] * (box_h * 0.54)
			mult_pts.append(Vector2(px, my))
	draw_polyline(wave_pts, ACCENT_ORANGE, 1.5)
	if show_combo_mult and mult_pts.size() >= 2:
		draw_polyline(mult_pts, COMBO_GREEN, 1.8)


func _make_polygon(center: Vector2, radius: float, sides: int, angle_offset: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(sides):
		var a := angle_offset + TAU * float(i) / float(sides)
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	return pts


func _draw_closed_polyline(pts: PackedVector2Array, color: Color, width: float) -> void:
	if pts.size() < 2:
		return
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	draw_polyline(closed, color, width)


func _on_pressed() -> void:
	_pulse = 1.0
	_press_bounce = 1.0
	_pending_spike = 1.0
	if reverse_on_click:
		var reverse_step := TAU / 24.0
		_angle -= reverse_step
		_minute_angle -= reverse_step / 12.0
	else:
		var press_step := (TAU / 24.0) * time_scale
		_angle += press_step
		_minute_angle += press_step / 12.0

	if _audio_player != null:
		_audio_player.play()
	if show_click_time and time_scale > 0.001:
		var spawn_pos := get_local_mouse_position() + Vector2(-28.0, -18.0)
		_floating_texts.append({
			"pos": spawn_pos,
			"text": _format_highest_time_unit(click_time_seconds),
			"life": 1.0,
		})
	queue_redraw()


func _format_highest_time_unit(sec: float) -> String:
	if sec >= 31536000.0:
		return "%s year" % _format_tp(sec / 31536000.0)
	if sec >= 86400.0:
		return "%d day" % int(floor(sec / 86400.0))
	if sec >= 3600.0:
		return "%d hour" % int(floor(sec / 3600.0))
	if sec >= 60.0:
		return "%d min" % int(floor(sec / 60.0))
	if sec >= 1.0:
		return "%d sec" % int(floor(sec))
	return "%.1f sec" % sec


func _setup_tick_audio() -> void:
	_audio_player = AudioStreamPlayer.new()
	_audio_player.bus = &"SFX"
	_audio_player.volume_db = -7.0
	_tick_stream = _generate_watch_tick(1350.0, 620.0, 240.0, 101)
	_audio_player.stream = _tick_stream
	add_child(_audio_player)


func _generate_watch_tick(f_hi: float, f_mid: float, f_body: float, seed_val: int) -> AudioStreamWAV:
	var sample_rate := 44100
	var duration := 0.022
	var sample_count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		var env_sharp := exp(-t * 300.0)
		var env_body := exp(-t * 200.0)
		var click_transient := rng.randf_range(-1.0, 1.0) * exp(-t * 620.0) * 0.18
		var tone_hi := sin(TAU * f_hi * t) * env_sharp * 0.25
		var tone_mid := sin(TAU * f_mid * t) * env_sharp * 0.35
		var tone_body := sin(TAU * f_body * t) * env_body * 0.30

		var sample := clampf(click_transient + tone_hi + tone_mid + tone_body, -1.0, 1.0)
		var s16 := int(round(sample * 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav


func _format_tp(value: float) -> String:
	var floored: float = floor(value)
	if absf(floored) <= 1.0e10:
		return _format_int(int(floored))
	var exponent := int(floor(log(absf(floored)) / log(10.0)))
	var mantissa := floored / pow(10.0, float(exponent))
	return "%.2fe%d" % [mantissa, exponent]


func _format_int(value: int) -> String:
	var sign_prefix := "-" if value < 0 else ""
	var s := str(absi(value))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return sign_prefix + out
