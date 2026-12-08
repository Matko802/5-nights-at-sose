extends CanvasLayer

const ACTION_LEFT := &"left"
const ACTION_RIGHT := &"right"
const ACTION_FLASHLIGHT := &"flashlight"

@export var player_path: NodePath = ^"../Player"
@export var menu_path: NodePath = ^"../Menu/Root"
@export_range(0.0, 160.0, 1.0) var hit_margin: float = 64.0

@onready var _turn_left: Button = $TurnLeft
@onready var _turn_right: Button = $TurnRight
@onready var _flashlight_zone: Button = $FlashlightZone
@onready var _pause: Button = $Pause

var _player: Node = null
var _menu: Node = null
var _active: bool = false
var _left_held: bool = false
var _right_held: bool = false
var _touch_actions: Dictionary = {}


func _ready() -> void:
	_player = get_node_or_null(player_path)
	_menu = get_node_or_null(menu_path)
	for button in [_turn_left, _turn_right, _flashlight_zone]:
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.toggle_mode = true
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


func _input(event: InputEvent) -> void:
	if not _active or not visible:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			var action := _action_at(touch.position)
			if action == &"":
				return
			_touch_actions[touch.index] = action
			_refresh_inputs()
			get_viewport().set_input_as_handled()
		elif _touch_actions.has(touch.index):
			_touch_actions.erase(touch.index)
			_refresh_inputs()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if not _touch_actions.has(drag.index):
			return
		var current: StringName = _touch_actions[drag.index]
		if current == ACTION_FLASHLIGHT:
			get_viewport().set_input_as_handled()
			return
		var action := _turn_action_at(drag.position)
		if action == &"" or action == current:
			get_viewport().set_input_as_handled()
			return
		_touch_actions[drag.index] = action
		_refresh_inputs()
		get_viewport().set_input_as_handled()


func _action_at(point: Vector2) -> StringName:
	var flashlight_rect := _flashlight_zone.get_global_rect().grow(hit_margin)
	if flashlight_rect.has_point(point):
		return ACTION_FLASHLIGHT
	return _turn_action_at(point)


func _turn_action_at(point: Vector2) -> StringName:
	var left_rect := _turn_left.get_global_rect().grow(hit_margin)
	var right_rect := _turn_right.get_global_rect().grow(hit_margin)
	if not left_rect.merge(right_rect).has_point(point):
		return &""
	var left_distance := left_rect.get_center().distance_squared_to(point)
	var right_distance := right_rect.get_center().distance_squared_to(point)
	if left_distance <= right_distance:
		return ACTION_LEFT
	return ACTION_RIGHT


func _refresh_inputs() -> void:
	var left := false
	var right := false
	var flashlight := false
	for action in _touch_actions.values():
		if action == ACTION_LEFT:
			left = true
		elif action == ACTION_RIGHT:
			right = true
		elif action == ACTION_FLASHLIGHT:
			flashlight = true
	_left_held = left
	_right_held = right
	_apply_turn()
	_set_held(_turn_left, left)
	_set_held(_turn_right, right)
	_set_held(_flashlight_zone, flashlight)
	_set_flashlight(flashlight)


func _set_held(button: Button, held: bool) -> void:
	button.set_pressed_no_signal(held)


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
	_touch_actions.clear()
	_left_held = false
	_right_held = false
	_apply_turn()
	_set_flashlight(false)
	_set_held(_turn_left, false)
	_set_held(_turn_right, false)
	_set_held(_flashlight_zone, false)
