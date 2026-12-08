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


func _process(delta: float) -> void:
	var target := 1.0 if is_hovered() else 0.0
	if absf(_hover_amount - target) > 0.005:
		_hover_amount = lerpf(_hover_amount, target, minf(1.0, delta * 14.0))
		queue_redraw()
	elif _hover_amount != target:
		_hover_amount = target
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
