extends Button
class_name ShopItem
## Minimal flat precision-key button with 4-corner hover brackets.

signal item_requested(item_id: String)
signal hover_changed(item_id: String, hovered: bool)

const COLOR_AFFORDABLE := Color(0.08, 0.90, 0.58, 1.0)
const COLOR_UNAVAILABLE := Color(0.75, 0.22, 0.22, 1.0)
const ACCENT_ORANGE := Color(1.0, 0.52, 0.14, 1.0)
const BAR_DISABLED := Color(0.20, 0.24, 0.30, 1.0)

var item_id: String = ""
var _is_affordable: bool = false
var _hover_amount: float = 0.0
var _bg_alpha: float = 1.0
var _purchase_flash: float = 0.0
var _purchase_accent: Color = Color(0.18, 0.96, 0.64, 1.0)
var _hiding_after_purchase: bool = false
var _hide_tween: Tween

@onready var _name_label: Label = %NameLabel
@onready var _meta_label: Label = %MetaLabel
@onready var _cost_label: Label = %CostLabel
@onready var _icon_texture: TextureRect = %IconTexture


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	var empty_sb := StyleBoxEmpty.new()
	var orig_sb := get_theme_stylebox("normal")
	if orig_sb != null:
		empty_sb.content_margin_left = orig_sb.content_margin_left
		empty_sb.content_margin_top = orig_sb.content_margin_top
		empty_sb.content_margin_right = orig_sb.content_margin_right
		empty_sb.content_margin_bottom = orig_sb.content_margin_bottom
	for sb_name in ["normal", "hover", "disabled", "pressed"]:
		add_theme_stylebox_override(sb_name, empty_sb)
	pressed.connect(_on_pressed)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func set_bg_alpha(a: float) -> void:
	var clamped := clampf(a, 0.0, 1.0)
	if absf(clamped - _bg_alpha) > 0.002:
		_bg_alpha = clamped
		queue_redraw()


func play_purchase_feedback(p_accent: Color = Color(0.18, 0.96, 0.64, 1.0), p_hide_after: bool = false) -> void:
	_purchase_accent = p_accent
	_purchase_flash = 1.0
	if p_hide_after:
		_hiding_after_purchase = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		disabled = true
		if _hide_tween != null and _hide_tween.is_running():
			_hide_tween.kill()
		modulate.a = 1.0
		_hide_tween = create_tween()
		_hide_tween.tween_interval(0.10)
		_hide_tween.tween_property(self, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_hide_tween.tween_callback(func() -> void:
			_hiding_after_purchase = false
			visible = false
			modulate.a = 1.0
			mouse_filter = Control.MOUSE_FILTER_STOP
		)
	queue_redraw()


func is_hiding_after_purchase() -> bool:
	return _hiding_after_purchase


func cancel_purchase_hide() -> void:
	if _hide_tween != null and _hide_tween.is_running():
		_hide_tween.kill()
	_hiding_after_purchase = false
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	var needs_redraw := false
	var target := 1.0 if is_hovered() else 0.0
	if absf(_hover_amount - target) > 0.005:
		_hover_amount = lerpf(_hover_amount, target, minf(1.0, delta * 14.0))
		needs_redraw = true
	elif _hover_amount != target:
		_hover_amount = target
		needs_redraw = true
	if _purchase_flash > 0.0:
		_purchase_flash = maxf(0.0, _purchase_flash - delta * 3.2)
		needs_redraw = true
	if needs_redraw:
		queue_redraw()


func setup(
	p_id: String,
	p_name: String,
	p_cost_text: String,
	p_meta_text: String = "",
	p_icon: Texture2D = null
) -> void:
	item_id = p_id
	_name_label.text = p_name
	_cost_label.text = p_cost_text
	_meta_label.text = p_meta_text
	_meta_label.visible = not p_meta_text.is_empty()
	set_icon_texture(p_icon)


func set_title_text(p_name: String) -> void:
	_name_label.text = p_name


func set_icon_texture(p_icon: Texture2D) -> void:
	_icon_texture.texture = p_icon
	_icon_texture.visible = p_icon != null


func get_icon_texture() -> Texture2D:
	return _icon_texture.texture


func update_state(p_cost_text: String, p_meta_text: String, p_affordable: bool) -> void:
	_is_affordable = p_affordable
	_cost_label.text = p_cost_text
	_cost_label.add_theme_color_override("font_color", COLOR_AFFORDABLE if p_affordable else COLOR_UNAVAILABLE)
	_meta_label.text = p_meta_text
	_meta_label.visible = not p_meta_text.is_empty()
	_meta_label.add_theme_font_size_override("font_size", 56 if p_meta_text.replace(",", "").is_valid_int() else 20)
	disabled = not p_affordable
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 8.0 or h <= 8.0:
		return

	if _bg_alpha > 0.005:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.088, 0.100, 0.124, _bg_alpha))

	if _purchase_flash > 0.005:
		var flash_ease := _purchase_flash * _purchase_flash
		draw_rect(Rect2(Vector2.ZERO, size), Color(_purchase_accent.r, _purchase_accent.g, _purchase_accent.b, flash_ease * 0.24))
		draw_rect(Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)), Color(_purchase_accent.r, _purchase_accent.g, _purchase_accent.b, flash_ease * 0.90), false, 2.0)
		var bar_w := w * (1.0 - _purchase_flash)
		draw_rect(Rect2(Vector2(0.0, h - 2.0), Vector2(w - bar_w, 2.0)), Color(minf(1.0, _purchase_accent.r + 0.25), minf(1.0, _purchase_accent.g + 0.25), minf(1.0, _purchase_accent.b + 0.25), _purchase_flash * 0.95))

	# 4-corner reticle brackets appearing on mouseover (matching PulseClickButton)
	if _hover_amount > 0.02:
		var pad := 4.0
		var blen := 10.0
		var base_col := ACCENT_ORANGE if _is_affordable else Color(0.55, 0.60, 0.68, 1.0)
		var bcol := Color(base_col.r, base_col.g, base_col.b, _hover_amount * (0.9 if _is_affordable else 0.65))
		# Top-left
		draw_line(Vector2(pad, pad), Vector2(pad + blen, pad), bcol, 1.5)
		draw_line(Vector2(pad, pad), Vector2(pad, pad + blen), bcol, 1.5)
		# Top-right
		draw_line(Vector2(w - pad, pad), Vector2(w - pad - blen, pad), bcol, 1.5)
		draw_line(Vector2(w - pad, pad), Vector2(w - pad, pad + blen), bcol, 1.5)
		# Bottom-left
		draw_line(Vector2(pad, h - pad), Vector2(pad + blen, h - pad), bcol, 1.5)
		draw_line(Vector2(pad, h - pad), Vector2(pad, h - pad - blen), bcol, 1.5)
		# Bottom-right
		draw_line(Vector2(w - pad, h - pad), Vector2(w - pad - blen, h - pad), bcol, 1.5)
		draw_line(Vector2(w - pad, h - pad), Vector2(w - pad, h - pad - blen), bcol, 1.5)


func _on_pressed() -> void:
	if not item_id.is_empty():
		item_requested.emit(item_id)


func _on_mouse_entered() -> void:
	if not item_id.is_empty():
		hover_changed.emit(item_id, true)


func _on_mouse_exited() -> void:
	if not item_id.is_empty():
		hover_changed.emit(item_id, false)
