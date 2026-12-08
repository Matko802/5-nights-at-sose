extends HBoxContainer

@export var flashlight_group: StringName = &"flashlight"
@export var menu_path: NodePath = ^"../../Menu/Root"

@onready var _gauge: Control = $BatteryGauge
@onready var _label: Label = $BatteryLabel

var _flashlight: Node = null
var _menu: Node = null


func _ready() -> void:
	_flashlight = get_tree().get_first_node_in_group(flashlight_group)
	_menu = get_node_or_null(menu_path)
	if _flashlight == null:
		visible = false
		return
	if _flashlight.has_signal("battery_changed"):
		_flashlight.battery_changed.connect(_on_battery_changed)
	_apply(int(_flashlight.call("battery_percent")))
	if _menu != null and _menu.has_signal("state_changed"):
		_menu.connect("state_changed", _on_menu_state_changed)
	_update_visibility()


func _on_menu_state_changed(_state: int) -> void:
	_update_visibility()


func _update_visibility() -> void:
	if _menu != null and _menu.has_method("is_playing"):
		visible = bool(_menu.call("is_playing"))
	else:
		visible = true


func _on_battery_changed(percent: int) -> void:
	_apply(percent)


func _apply(percent: int) -> void:
	_gauge.call("set_percent", float(percent))
	_label.text = "0% DEAD" if percent <= 0 else "%d%%" % percent
	var color := Color(0.55, 0.9, 0.45, 1.0)
	if percent <= 0:
		color = Color(0.55, 0.12, 0.1, 1.0)
	elif percent <= 20:
		color = Color(0.95, 0.3, 0.25, 1.0)
	elif percent <= 50:
		color = Color(0.95, 0.75, 0.3, 1.0)
	_label.add_theme_color_override("font_color", color)
