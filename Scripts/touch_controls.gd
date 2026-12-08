extends CanvasLayer

const ACTION_LEFT := &"left"
const ACTION_RIGHT := &"right"
const ACTION_FLASHLIGHT := &"flashlight"

@export var player_path: NodePath = ^"../Player"
@export var menu_path: NodePath = ^"../Menu/Root"
@export_range(0.0, 160.0, 1.0) var hit_margin: float = 64.0
@export_range(0.0, 80.0, 1.0) var safe_padding: float = 12.0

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
var _base_offsets: Dictionary = {}


func _ready() -> void:
	_player = get_node_or_null(player_path)
	_menu = get_node_or_null(menu_path)
	for button in [_turn_left, _turn_right, _flashlight_zone]:
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.toggle_mode = true
	for button in [_turn_left, _turn_right, _flashlight_zone, _pause]:
		_base_offsets[button] = Vector4(
			button.offset_left,
			button.offset_top,
			button.offset_right,
			button.offset_bottom
		)
	_pause.pressed.connect(_on_pause)
	_active = DisplayServer.is_touchscreen_available()
	_pause.visible = QualitySettings.is_mobile()
	visible = false
	get_viewport().size_changed.connect(_on_viewport_resized)
	_layout_buttons()
	_layout_buttons.call_deferred()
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


func _on_viewport_resized() -> void:
	_layout_buttons.call_deferred()


func _layout_buttons() -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	var viewport_size := viewport.get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var window_size := Vector2(DisplayServer.window_get_size())
	if window_size.x <= 0.0 or window_size.y <= 0.0:
		window_size = viewport_size
	var safe_area: Rect2i = DisplayServer.get_display_safe_area()
	var safe := Rect2(Vector2(safe_area.position), Vector2(safe_area.size))
	var cutouts: Array = DisplayServer.get_display_cutouts()
	_apply_safe_insets(_edge_insets(viewport_size, window_size, safe, cutouts))


func _edge_insets(viewport_size: Vector2, window_size: Vector2, safe: Rect2, cutouts: Array) -> Vector4:
	var viewport_scale := viewport_size / window_size
	var left := 0.0
	var top := 0.0
	var right := 0.0
	var bottom := 0.0
	if safe.size.x > 0.0 and safe.size.y > 0.0:
		var scaled_safe := Rect2(safe.position * viewport_scale, safe.size * viewport_scale)
		left = clampf(scaled_safe.position.x, 0.0, viewport_size.x)
		top = clampf(scaled_safe.position.y, 0.0, viewport_size.y)
		right = clampf(viewport_size.x - scaled_safe.end.x, 0.0, viewport_size.x)
		bottom = clampf(viewport_size.y - scaled_safe.end.y, 0.0, viewport_size.y)
	for cutout in cutouts:
		var rect: Rect2 = cutout
		var scaled := Rect2(rect.position * viewport_scale, rect.size * viewport_scale)
		if scaled.position.x <= 1.0:
			left = maxf(left, scaled.end.x)
		elif scaled.end.x >= viewport_size.x - 1.0:
			right = maxf(right, viewport_size.x - scaled.position.x)
		if scaled.position.y <= 1.0:
			top = maxf(top, scaled.end.y)
		elif scaled.end.y >= viewport_size.y - 1.0:
			bottom = maxf(bottom, viewport_size.y - scaled.position.y)
	return Vector4(left, top, right, bottom)


func _apply_safe_insets(insets: Vector4) -> void:
	if _base_offsets.is_empty():
		return
	var base_left: Vector4 = _base_offsets[_turn_left]
	var base_flash: Vector4 = _base_offsets[_flashlight_zone]
	var base_pause: Vector4 = _base_offsets[_pause]
	var left_inset := maxf(0.0, insets.x)
	var top_inset := maxf(0.0, insets.y)
	var right_inset := maxf(0.0, insets.z)
	var bottom_inset := maxf(0.0, insets.w)
	var turn_shift := maxf(0.0, left_inset + safe_padding - base_left.x)
	var flash_shift := maxf(0.0, right_inset + safe_padding + base_flash.z)
	var pause_shift := maxf(0.0, right_inset + safe_padding + base_pause.z)
	var pause_down := maxf(0.0, top_inset + safe_padding - base_pause.y)
	var bottom_shift := maxf(0.0, bottom_inset + safe_padding + base_left.w)
	_set_offsets(_turn_left, turn_shift, -bottom_shift, turn_shift, -bottom_shift)
	_set_offsets(_turn_right, turn_shift, -bottom_shift, turn_shift, -bottom_shift)
	_set_offsets(_flashlight_zone, -flash_shift, -bottom_shift, -flash_shift, -bottom_shift)
	_set_offsets(_pause, -pause_shift, pause_down, -pause_shift, pause_down)


func _set_offsets(button: Button, left: float, top: float, right: float, bottom: float) -> void:
	var base: Vector4 = _base_offsets[button]
	button.offset_left = base.x + left
	button.offset_top = base.y + top
	button.offset_right = base.z + right
	button.offset_bottom = base.w + bottom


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
