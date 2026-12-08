extends CanvasLayer

@export var player_path: NodePath = ^"../Player"
@export var menu_path: NodePath = ^"../Menu/Root"

@onready var _turn_left: Button = $TurnLeft
@onready var _turn_right: Button = $TurnRight
@onready var _flashlight_zone: Button = $FlashlightZone
@onready var _pause: Button = $Pause

var _player: Node = null
var _menu: Node = null
var _active: bool = false
var _left_held: bool = false
var _right_held: bool = false


func _ready() -> void:
	_player = get_node_or_null(player_path)
	_menu = get_node_or_null(menu_path)
	for button in [_turn_left, _turn_right, _flashlight_zone]:
		button.mouse_filter = Control.MOUSE_FILTER_STOP
	_turn_left.button_down.connect(_on_left_down)
	_turn_left.button_up.connect(_on_left_up)
	_turn_right.button_down.connect(_on_right_down)
	_turn_right.button_up.connect(_on_right_up)
	_flashlight_zone.button_down.connect(_on_flashlight_down)
	_flashlight_zone.button_up.connect(_on_flashlight_up)
	_pause.pressed.connect(_on_pause)
	_active = DisplayServer.is_touchscreen_available()
	_pause.visible = QualitySettings.is_mobile()
	visible = false
	if _menu != null and _menu.has_signal("state_changed"):
		_menu.connect("state_changed", _on_menu_state_changed)
	_refresh_state()
	_clear()


func _on_menu_state_changed(_state: int) -> void:
	_refresh_state()


func _refresh_state() -> void:
	var playing := true
	if _menu != null and _menu.has_method("is_playing"):
		playing = bool(_menu.call("is_playing"))
	var shown := playing and _active
	if visible != shown:
		visible = shown
		if not shown:
			_clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear()


func _on_left_down() -> void:
	_left_held = true
	_apply_turn()


func _on_left_up() -> void:
	_left_held = false
	_apply_turn()


func _on_right_down() -> void:
	_right_held = true
	_apply_turn()


func _on_right_up() -> void:
	_right_held = false
	_apply_turn()


func _on_flashlight_down() -> void:
	_set_flashlight(true)


func _on_flashlight_up() -> void:
	_set_flashlight(false)


func _apply_turn() -> void:
	var turn := 0.0
	if _left_held:
		turn += 1.0
	if _right_held:
		turn -= 1.0
	if _player != null and _player.has_method("set_touch_turn"):
		_player.call("set_touch_turn", turn)


func _set_flashlight(value: bool) -> void:
	if _player != null and _player.has_method("set_flashlight_held"):
		_player.call("set_flashlight_held", value)


func _on_pause() -> void:
	if _menu != null and _menu.has_method("request_pause"):
		_menu.call("request_pause")


func _clear() -> void:
	_left_held = false
	_right_held = false
	_apply_turn()
	_set_flashlight(false)
	_turn_left.set_pressed_no_signal(false)
	_turn_right.set_pressed_no_signal(false)
	_flashlight_zone.set_pressed_no_signal(false)
