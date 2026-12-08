extends CanvasLayer

@export var player_path: NodePath = ^"../Player"
@export var clock_path: NodePath = ^"../NightClock"
@export var manager_path: NodePath = ^"../GameManager"
@export var menu_path: NodePath = ^"../Menu/Root"
@export_range(1.0, 30.0, 0.5) var hint_seconds: float = 7.0

var _player: Node = null
var _flashlight: Node = null
var _clock: Node = null
var _manager: Node = null
var _menu: Node = null
var _hint_tween: Tween = null

@onready var _hint: Label = $Hint
@onready var _ending: Control = $Ending
@onready var _ending_title: Label = $Ending/Frame/Center/Title
@onready var _ending_note: Label = $Ending/Frame/Center/Note
@onready var _ending_button: Button = $Ending/Frame/Center/Return


func _ready() -> void:
	_player = get_node_or_null(player_path)
	_flashlight = get_tree().get_first_node_in_group("flashlight")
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
	_on_night_started()


func _on_night_started() -> void:
	_ending.visible = false
	if _player != null and _player.has_method("set_flashlight_held"):
		_player.call("set_flashlight_held", false)
	if _flashlight != null and _flashlight.has_method("refill_battery"):
		_flashlight.call("refill_battery")
	if DisplayServer.is_touchscreen_available():
		_hint.text = "Hold the left or right edge to turn  •  Tap the middle for the flashlight"
	else:
		_hint.text = "Screen edge or A/D to look  •  W enter  •  S back  •  F or right-click for the flashlight"
	_show_hint()


func _show_hint() -> void:
	if _hint_tween != null:
		_hint_tween.kill()
	_hint.visible = true
	_hint.modulate.a = 1.0
	var fade := minf(hint_seconds, 1.5)
	_hint_tween = create_tween()
	_hint_tween.tween_interval(maxf(hint_seconds - fade, 0.0))
	_hint_tween.tween_property(_hint, "modulate:a", 0.0, fade)
	_hint_tween.tween_callback(_hint.hide)


func _on_won() -> void:
	if _menu != null and _menu.has_method("show_ending"):
		_menu.show_ending()
	_show_ending(true)


func _on_lost() -> void:
	if _menu != null and _menu.has_method("show_ending"):
		_menu.show_ending()
	_show_ending(false)


func _show_ending(survived: bool) -> void:
	if _hint_tween != null:
		_hint_tween.kill()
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
