extends CanvasLayer

@export var player_path: NodePath = ^"../Player"
@export var menu_path: NodePath = ^"../Menu/Root"

@onready var _look_left: Button = $LookLeft
@onready var _look_right: Button = $LookRight
@onready var _flashlight: Button = $Flashlight
@onready var _pause: Button = $Pause

var _player: Node = null
var _menu: Node = null
var _active: bool = false


func _ready() -> void:
	_player = get_node_or_null(player_path)
	_menu = get_node_or_null(menu_path)
	_look_left.button_down.connect(_on_look_down.bind(1.0))
	_look_right.button_down.connect(_on_look_down.bind(-1.0))
	_look_left.button_up.connect(_on_look_up)
	_look_right.button_up.connect(_on_look_up)
	_flashlight.button_down.connect(_on_flashlight_down)
	_flashlight.button_up.connect(_on_flashlight_up)
	_pause.pressed.connect(_on_pause)
	_active = DisplayServer.is_touchscreen_available()
	visible = false
	set_process(_active)


func _process(_delta: float) -> void:
	if not _active:
		return
	var playing := _menu == null or bool(_menu.call("is_playing"))
	if visible == playing:
		return
	visible = playing
	if not playing:
		_clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear()


func _on_look_down(direction: float) -> void:
	if _player != null and _player.has_method("set_touch_turn"):
		_player.call("set_touch_turn", direction)


func _on_look_up() -> void:
	if _player != null and _player.has_method("set_touch_turn"):
		_player.call("set_touch_turn", 0.0)


func _on_flashlight_down() -> void:
	if _player != null and _player.has_method("set_flashlight_held"):
		_player.call("set_flashlight_held", true)


func _on_flashlight_up() -> void:
	if _player != null and _player.has_method("set_flashlight_held"):
		_player.call("set_flashlight_held", false)


func _on_pause() -> void:
	if _menu != null and _menu.has_method("request_pause"):
		_menu.call("request_pause")


func _clear() -> void:
	_on_look_up()
	_on_flashlight_up()
