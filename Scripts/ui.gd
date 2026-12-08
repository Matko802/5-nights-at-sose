extends CanvasLayer

@export var player_path: NodePath = ^"../Player"
@export var clock_path: NodePath = ^"../NightClock"
@export var manager_path: NodePath = ^"../GameManager"
@export var menu_path: NodePath = ^"../Menu/Root"

var _player: Node = null
var _flashlight: Node = null
var _clock: Node = null
var _manager: Node = null
var _menu: Node = null

@onready var _ending: Control = $Ending
@onready var _ending_backdrop: ColorRect = $Ending/Backdrop
@onready var _ending_frame: PanelContainer = $Ending/Frame
@onready var _ending_title: Label = $Ending/Frame/Center/Title
@onready var _ending_note: Label = $Ending/Frame/Center/Note
@onready var _ending_button: Button = $Ending/Frame/Center/Return

var _ending_panel_style: StyleBox = null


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
	_ending_panel_style = _ending_frame.get_theme_stylebox("panel")
	_ending.visible = false
	_on_night_started()


func _on_night_started() -> void:
	_ending.visible = false
	if _player != null and _player.has_method("set_flashlight_held"):
		_player.call("set_flashlight_held", false)
	if _flashlight != null and _flashlight.has_method("refill_battery"):
		_flashlight.call("refill_battery")


func _on_won() -> void:
	if _menu != null and _menu.has_method("show_ending"):
		_menu.show_ending()
	_show_ending(true, "")


func _on_lost(killer: String) -> void:
	if _menu != null and _menu.has_method("show_ending"):
		_menu.show_ending()
	_show_ending(false, killer)


func _show_ending(survived: bool, killer: String) -> void:
	get_tree().paused = true
	_ending.visible = true
	_ending_backdrop.visible = survived
	_ending_frame.add_theme_stylebox_override(
		"panel",
		_ending_panel_style if survived else StyleBoxEmpty.new()
	)
	if survived:
		_ending_title.text = "6:00 AM"
		_ending_note.text = "You survived the night"
		_ending_title.add_theme_color_override("font_color", Color(0.86, 0.88, 0.8, 1.0))
		_ending_note.add_theme_color_override("font_color", Color(0.55, 0.57, 0.6, 1.0))
		_set_ending_outline(0)
	else:
		_ending_title.text = "You Lost"
		_ending_note.text = "%s got you" % killer
		_ending_title.add_theme_color_override("font_color", Color(0.96, 0.22, 0.18, 1.0))
		_ending_note.add_theme_color_override("font_color", Color(0.92, 0.92, 0.92, 1.0))
		_set_ending_outline(14)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ending_button.grab_focus()


func _set_ending_outline(size: int) -> void:
	for label in [_ending_title, _ending_note]:
		label.add_theme_constant_override("outline_size", size)
		label.add_theme_color_override("outline_color", Color(0, 0, 0, 0.9))


func _on_return_pressed() -> void:
	if _menu != null and _menu.has_method("return_to_main_menu"):
		_menu.return_to_main_menu()
