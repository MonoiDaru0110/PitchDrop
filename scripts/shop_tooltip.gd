extends PanelContainer
class_name ShopTooltip
## Floating tooltip panel for facility ShopItems.

const COLOR_AFFORDABLE := Color(0.08, 0.90, 0.58, 1.0)
const COLOR_UNAVAILABLE := Color(0.75, 0.22, 0.22, 1.0)
const COLOR_PURCHASED := Color(0.58, 0.62, 0.68, 1.0)

@onready var _icon_frame: Control = %IconFrame
@onready var _icon_texture: TextureRect = %TooltipIcon
@onready var _name_label: Label = %TooltipName
@onready var _count_label: Label = %TooltipCount
@onready var _price_label: Label = %TooltipPrice
@onready var _stats_col: VBoxContainer = %StatsCol
@onready var _unit_value_label: Label = %TooltipUnitValue
@onready var _unit_speed_row: HBoxContainer = %UnitSpeedRow
@onready var _unit_speed_value_label: Label = %TooltipUnitSpeedValue
@onready var _total_value_label: Label = %TooltipTotalValue
@onready var _total_speed_row: HBoxContainer = %TotalSpeedRow
@onready var _total_speed_value_label: Label = %TooltipTotalSpeedValue
@onready var _desc_label: Label = %TooltipDesc


func set_stat_captions(unit_tps_cap: String, unit_speed_cap: String, total_tps_cap: String, total_speed_cap: String) -> void:
	if _unit_value_label != null and _unit_value_label.get_parent() != null:
		var lbl := _unit_value_label.get_parent().get_child(0) as Label
		if lbl != null:
			lbl.text = unit_tps_cap
	if _unit_speed_row != null and _unit_speed_row.get_child_count() > 0:
		var lbl := _unit_speed_row.get_child(0) as Label
		if lbl != null:
			lbl.text = unit_speed_cap
	if _total_value_label != null and _total_value_label.get_parent() != null:
		var lbl := _total_value_label.get_parent().get_child(0) as Label
		if lbl != null:
			lbl.text = total_tps_cap
	if _total_speed_row != null and _total_speed_row.get_child_count() > 0:
		var lbl := _total_speed_row.get_child(0) as Label
		if lbl != null:
			lbl.text = total_speed_cap


func set_data(
	p_icon: Texture2D,
	p_name: String,
	p_count_text: String,
	p_price_text: String,
	p_affordable: bool,
	p_unit_text: String,
	p_total_text: String,
	p_unit_speed_text: String = "",
	p_total_speed_text: String = ""
) -> void:
	_set_header(p_icon, p_name, p_count_text, p_price_text, COLOR_AFFORDABLE if p_affordable else COLOR_UNAVAILABLE)
	_stats_col.visible = true
	_desc_label.visible = false
	_unit_value_label.text = p_unit_text
	_total_value_label.text = p_total_text
	var show_speed := not p_unit_speed_text.is_empty()
	_unit_speed_row.visible = show_speed
	_total_speed_row.visible = show_speed
	if show_speed:
		_unit_speed_value_label.text = p_unit_speed_text
		_total_speed_value_label.text = p_total_speed_text
	reset_size()


func set_research_data(
	p_icon: Texture2D,
	p_name: String,
	p_price_text: String,
	p_purchased: bool,
	p_affordable: bool,
	p_desc_text: String
) -> void:
	var price_col := COLOR_PURCHASED if p_purchased else (COLOR_AFFORDABLE if p_affordable else COLOR_UNAVAILABLE)
	_set_header(p_icon, p_name, "", p_price_text, price_col)
	_stats_col.visible = false
	_desc_label.visible = true
	_desc_label.text = p_desc_text
	reset_size()


func _set_header(
	p_icon: Texture2D,
	p_name: String,
	p_count_text: String,
	p_price_text: String,
	p_price_color: Color
) -> void:
	_icon_texture.texture = p_icon
	_icon_texture.visible = p_icon != null
	_icon_frame.visible = p_icon != null
	_name_label.text = p_name
	_count_label.text = p_count_text
	_count_label.visible = not p_count_text.is_empty()
	_price_label.text = p_price_text
	_price_label.add_theme_color_override("font_color", p_price_color)
