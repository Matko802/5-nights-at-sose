extends CanvasLayer

@export var player_path: NodePath = ^"../Player"
@export var menu_path: NodePath = ^"../Menu/Root"
@export_range(0.2, 10.0, 0.1) var label_seconds: float = 1.0
@export_range(0.05, 2.0, 0.05) var fade_seconds: float = 0.3

@onready var _turn_left: Button = $TurnLeft
@onready var _turn_right: Button = $TurnRight
@onready var _flashlight_zone: Button = $FlashlightZone
@onready var _pause: Button = $Pause
@onready var _left_hint: Control = $LeftHint
@onready var _right_hint: Control = $RightHint
@onready var _center_hint: Control = $CenterHint

var _player: Node = null
var _menu: Node = null
var _active: bool = false
var _left_held: bool = false
var _right_held: bool = false
var _left_linger: float = 0.0
var _right_linger: float = 0.0
var _center_linger: float = 0.0


func _ready() -> void:
	_player = get_node_or_null(player_path)
	_menu = get_node_or_null(menu_path)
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
	set_process(_active and playing)


func _process(delta: float) -> void:
	_left_linger = _tick_hint(_left_hint, _left_held, _left_linger, delta)
	_right_linger = _tick_hint(_right_hint, _right_held, _right_linger, delta)
	_center_linger = _tick_hint(_center_hint, false, _center_linger, delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear()


func _tick_hint(hint: Control, active: bool, linger: float, delta: float) -> float:
	if active:
		linger = label_seconds
	else:
		linger = maxf(0.0, linger - delta)
	var alpha := 1.0 if active else clampf(linger / maxf(fade_seconds, 0.01), 0.0, 1.0)
	hint.modulate.a = alpha
	hint.visible = alpha > 0.001
	return linger


func _on_left_down() -> void:
	_left_held = true
	_apply_turn()


func _on_left_up() -> void:
	_left_held = false
	_left_linger = label_seconds
	_apply_turn()


func _on_right_down() -> void:
	_right_held = true
	_apply_turn()


func _on_right_up() -> void:
	_right_held = false
	_right_linger = label_seconds
	_apply_turn()


func _apply_turn() -> void:
	var turn := 0.0
	if _left_held:
		turn += 1.0
	if _right_held:
		turn -= 1.0
	if _player != null and _player.has_method("set_touch_turn"):
		_player.call("set_touch_turn", turn)


func _on_flashlight_down() -> void:
	_center_linger = label_seconds
	if _player != null and _player.has_method("set_flashlight_held"):
		_player.call("set_flashlight_held", true)


func _on_flashlight_up() -> void:
	_center_linger = label_seconds
	if _player != null and _player.has_method("set_flashlight_held"):
		_player.call("set_flashlight_held", false)


func _on_pause() -> void:
	if _menu != null and _menu.has_method("request_pause"):
		_menu.call("request_pause")


func _clear() -> void:
	_left_held = false
	_right_held = false
	_left_linger = 0.0
	_right_linger = 0.0
	_center_linger = 0.0
	_apply_turn()
	if _player != null and _player.has_method("set_flashlight_held"):
		_player.call("set_flashlight_held", false)
	_clear_hints()


func _clear_hints() -> void:
	for hint in [_left_hint, _right_hint, _center_hint]:
		hint.modulate.a = 0.0
		hint.visible = false
