extends CanvasLayer

@export var player_path: NodePath = ^"../Player"
@export var clock_path: NodePath = ^"../NightClock"
@export var manager_path: NodePath = ^"../GameManager"
@export var menu_path: NodePath = ^"../Menu/Root"
@export_range(1.0, 30.0, 0.5) var hint_seconds: float = 7.0

var _player: Node = null
var _clock: Node = null
var _manager: Node = null
var _menu: Node = null
var _hint_left: float = 0.0
var _mobile_controls: Control = null

@onready var _hint: Label = $Hint
@onready var _ending: Control = $Ending
@onready var _ending_title: Label = $Ending/Center/Title
@onready var _ending_note: Label = $Ending/Center/Note
@onready var _ending_button: Button = $Ending/Center/Return


func _ready() -> void:
	_player = get_node_or_null(player_path)
	_clock = get_node_or_null(clock_path)
	_manager = get_node_or_null(manager_path)
	_menu = get_node_or_null(menu_path)
	if _clock != null and _clock.has_signal("night_started"):
		_clock.night_started.connect(_on_night_started)
	if _manager != null:
		if _manager.has_signal("won"):
			_manager.won.connect(_on_won)
		if _manager.has_signal("lost"):
			_manager.lost.connect(_on_lost)
	if not _ending_button.pressed.is_connected(_on_return_pressed):
		_ending_button.pressed.connect(_on_return_pressed)
	_ending.visible = false
	_hint.visible = false
	if DisplayServer.is_touchscreen_available():
		_build_mobile_controls()
	_on_night_started()


func _process(delta: float) -> void:
	if _mobile_controls != null:
		_mobile_controls.visible = _menu == null or _menu.is_playing()
	if _hint_left <= 0.0:
		return
	_hint_left = maxf(0.0, _hint_left - delta)
	_hint.modulate.a = minf(1.0, _hint_left / 1.5)
	if _hint_left <= 0.0:
		_hint.visible = false


func _build_mobile_controls() -> void:
	_mobile_controls = Control.new()
	_mobile_controls.name = "MobileControls"
	_mobile_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mobile_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mobile_controls)

	var pause := _make_touch_button("Pause")
	pause.anchor_left = 1.0
	pause.anchor_right = 1.0
	pause.offset_left = -92.0
	pause.offset_right = -24.0
	pause.offset_top = 24.0
	pause.offset_bottom = 92.0
	pause.pressed.connect(_on_touch_pause)

	var light := _make_touch_button("Flashlight")
	light.anchor_top = 1.0
	light.anchor_bottom = 1.0
	light.anchor_left = 1.0
	light.anchor_right = 1.0
	light.offset_left = -156.0
	light.offset_right = -24.0
	light.offset_top = -156.0
	light.offset_bottom = -32.0
	light.button_down.connect(_on_touch_flashlight_down)
	light.button_up.connect(_on_touch_flashlight_up)


func _make_touch_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color(0.82, 0.85, 0.9, 1))
	button.add_theme_color_override("font_pressed_color", Color(0.55, 0.57, 0.6, 1))
	_mobile_controls.add_child(button)
	return button


func _on_touch_pause() -> void:
	if _menu != null and _menu.has_method("request_pause"):
		_menu.request_pause()


func _on_touch_flashlight_down() -> void:
	if _player != null and _player.has_method("set_flashlight_held"):
		_player.set_flashlight_held(true)


func _on_touch_flashlight_up() -> void:
	if _player != null and _player.has_method("set_flashlight_held"):
		_player.set_flashlight_held(false)


func _on_night_started() -> void:
	_ending.visible = false
	if DisplayServer.is_touchscreen_available():
		_hint.text = "Drag to look  •  Hold Flashlight  •  Flash any intruder"
	else:
		_hint.text = "Aim with the mouse  •  Hold F for the flashlight  •  Flash any intruder"
	_hint.visible = true
	_hint.modulate.a = 1.0
	_hint_left = hint_seconds


func _on_won() -> void:
	if _menu != null and _menu.has_method("show_ending"):
		_menu.show_ending()
	_show_ending(true)


func _on_lost() -> void:
	if _menu != null and _menu.has_method("show_ending"):
		_menu.show_ending()
	_show_ending(false)


func _show_ending(survived: bool) -> void:
	get_tree().paused = true
	_hint.visible = false
	_ending.visible = true
	if survived:
		_ending_title.text = "6:00 AM"
		_ending_note.text = "You survived the night"
		_ending_title.add_theme_color_override("font_color", Color(0.86, 0.88, 0.8, 1.0))
	else:
		_ending_title.text = "Game Over"
		_ending_note.text = "Something got you"
		_ending_title.add_theme_color_override("font_color", Color(0.72, 0.16, 0.14, 1.0))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ending_button.grab_focus()


func _on_return_pressed() -> void:
	if _menu != null and _menu.has_method("return_to_main_menu"):
		_menu.return_to_main_menu()
