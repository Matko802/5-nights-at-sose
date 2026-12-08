extends Control

const MAIN_SCENE := "res://Scenes/main.tscn"
const SETTINGS_PATH := "user://settings.cfg"

@onready var logo: TextureRect = $Center/Box/Logo
@onready var loading_label: Label = $Center/Box/LoadingLabel
@onready var loading_bar: ProgressBar = $Center/Box/LoadingBar
@onready var audio_player: AudioStreamPlayer = $AudioStreamPlayer

var _loaded_scene: PackedScene = null
var _fullscreen := false
var _intro_finished := false
var _leaving := false
var _load_failed := false


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_fullscreen = _read_fullscreen()
	_apply_window_mode()
	audio_player.play()
	_start_loading()
	_play_intro()


func _unhandled_input(event: InputEvent) -> void:
	if QualitySettings.is_mobile():
		return
	if event.is_action_pressed("toggle_fullscreen"):
		_set_fullscreen(not _fullscreen)


func _process(_delta: float) -> void:
	if _loaded_scene != null or _load_failed:
		return
	var progress: Array = []
	match ResourceLoader.load_threaded_get_status(MAIN_SCENE, progress):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if not progress.is_empty():
				_set_loading(clampf(float(progress[0]) * 100.0, 0.0, 100.0))
		ResourceLoader.THREAD_LOAD_LOADED:
			_loaded_scene = ResourceLoader.load_threaded_get(MAIN_SCENE) as PackedScene
			if _loaded_scene == null:
				_fail_loading()
				return
			_set_loading(100.0)
			loading_label.text = "Ready"
			_try_transition()
		_:
			_fail_loading()


func _play_intro() -> void:
	logo.modulate.a = 0.0
	logo.scale = Vector2(0.85, 0.85)
	await get_tree().process_frame
	logo.pivot_offset = logo.size * 0.5
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(logo, "modulate:a", 1.0, 0.8).set_ease(Tween.EASE_OUT)
	tween.tween_property(logo, "scale", Vector2.ONE, 0.8).set_ease(Tween.EASE_OUT)
	tween.finished.connect(_on_intro_finished)


func _start_loading() -> void:
	var error := ResourceLoader.load_threaded_request(MAIN_SCENE)
	if error != OK:
		_fail_loading()


func _set_loading(percent: float) -> void:
	loading_bar.value = percent
	if percent < 100.0:
		loading_label.text = "Loading %d%%" % roundi(percent)


func _fail_loading() -> void:
	_load_failed = true
	loading_bar.value = 0.0
	loading_label.text = "Failed to load the school"


func _on_intro_finished() -> void:
	_intro_finished = true
	_try_transition()


func _try_transition() -> void:
	if _leaving or not _intro_finished or _loaded_scene == null:
		return
	_leaving = true
	set_process(false)
	get_tree().change_scene_to_packed(_loaded_scene)


func _read_fullscreen() -> bool:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return false
	return bool(config.get_value("display", "fullscreen", false))


func _set_fullscreen(enabled: bool) -> void:
	_fullscreen = enabled
	_apply_window_mode()
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("display", "fullscreen", enabled)
	config.save(SETTINGS_PATH)


func _apply_window_mode() -> void:
	if DisplayServer.get_name() == "headless" or QualitySettings.is_mobile():
		return
	var mode := (
		DisplayServer.WINDOW_MODE_FULLSCREEN
		if _fullscreen
		else DisplayServer.WINDOW_MODE_WINDOWED
	)
	DisplayServer.window_set_mode(mode)
