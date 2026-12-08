extends Control

signal state_changed(state: int)

enum State { MAIN, PLAYING, PAUSED, SETTINGS, CONFIRM, ENDING }

const SETTINGS_PATH := "user://settings.cfg"
const GAME_BUS := "Game"
const MUSIC_BUS := "Music"
const SPECTRAL_RANGES := [
	Vector2(30.0, 120.0),
	Vector2(120.0, 500.0),
	Vector2(500.0, 2000.0),
	Vector2(2000.0, 9000.0),
]
const ANALYSIS_INTERVAL := 1.0 / 30.0

@export var player_path: NodePath = ^"../../Player"
@export var menu_camera_path: NodePath = ^"../../MenuCamera"
@export var night_clock_path: NodePath = ^"../../NightClock"
@export var debug_menu_path: NodePath = ^"../../DebugMenu"
@export_range(0.0, 12.0, 0.1) var music_fov_zoom: float = 6.0
@export_range(0.0, 0.2, 0.001) var music_ui_zoom: float = 0.07

var state: State = State.MAIN

var _player: Node = null
var _player_camera: Camera3D = null
var _menu_camera: Camera3D = null
var _night_clock: Node = null
var _debug_menu: Node = null

var _return_state: State = State.MAIN
var _fullscreen: bool = false
var _game_bus_index: int = -1
var _music_bus_index: int = -1
var _base_fov: float = 40.0
var _music_level: float = 0.0
var _music_floor: float = 0.0
var _spectrum: AudioEffectSpectrumAnalyzerInstance = null
var _band_prev := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _rise_peak := PackedFloat32Array([0.0001, 0.0001, 0.0001, 0.0001])
var _onset: float = 0.0
var _analysis_accum: float = 0.0
var _last_back_ms: int = -1000
var _custom_option_buttons: Dictionary = {}
var _update_url: String = ""

@onready var _title_a: Label = $Panel/Stack/TitleA
@onready var _title_b: Label = $Panel/Stack/TitleB
@onready var _main_buttons: VBoxContainer = $Panel/Stack/MainButtons
@onready var _pause_buttons: VBoxContainer = $Panel/Stack/PauseButtons
@onready var _settings: ScrollContainer = $Panel/Stack/Settings
@onready var _custom_rows: VBoxContainer = $Panel/Stack/Settings/List/Custom
@onready var _confirm: VBoxContainer = $Panel/Stack/Confirm
@onready var _quality_value: OptionButton = $Panel/Stack/Settings/List/Quality/Value
@onready var _display_value: OptionButton = $Panel/Stack/Settings/List/Display/Value
@onready var _aa_value: OptionButton = $Panel/Stack/Settings/List/Aa/Value
@onready var _aa_options: MarginContainer = $Panel/Stack/Settings/List/AaOptions
@onready var _samples_value: OptionButton = $Panel/Stack/Settings/List/AaOptions/Samples/Value
@onready var _debug_toggle: CheckButton = $Panel/Stack/Settings/List/Debug/Value
@onready var _panel: Panel = $Panel
@onready var _version: Label = $Panel/Version
@onready var _update_button: Button = $Panel/Stack/MainButtons/Update
@onready var _music: AudioStreamPlayer = $MenuMusic


func _ready() -> void:
	_player = get_node_or_null(player_path)
	_menu_camera = get_node_or_null(menu_camera_path) as Camera3D
	_night_clock = get_node_or_null(night_clock_path)
	_debug_menu = get_node_or_null(debug_menu_path)
	if _player != null:
		_player_camera = _player.get_node_or_null("Head/Camera3D") as Camera3D
	_build_custom_rows()
	_configure_platform()
	_debug_toggle.toggled.connect(_on_debug_toggled)
	_ensure_buses()
	_route_audio(get_tree().root)
	_keep_audio_playing(get_tree().root)
	if _menu_camera != null:
		_base_fov = _menu_camera.fov
	_load_settings()
	_apply_window_mode()
	_sync_settings()
	QualitySettings.call_deferred("apply")
	_version.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", ""))
	UpdateChecker.update_available.connect(_on_update_available)
	if UpdateChecker.has_update():
		_on_update_available(UpdateChecker.latest_version, UpdateChecker.latest_url)
	_show_main()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen") and not QualitySettings.is_mobile():
		_set_fullscreen(not _fullscreen)
		get_viewport().set_input_as_handled()
		return

	if not event.is_action_pressed("ui_cancel"):
		return

	_handle_back()
	get_viewport().set_input_as_handled()


func _handle_back() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_back_ms < 400:
		return
	_last_back_ms = now
	match state:
		State.PLAYING:
			_pause()
		State.PAUSED:
			_resume()
		State.SETTINGS:
			_close_settings()
		State.CONFIRM:
			_close_confirm()
		State.ENDING:
			pass


func request_pause() -> void:
	if state == State.PLAYING:
		_pause()


func is_playing() -> bool:
	return state == State.PLAYING


func _set_state(value: State) -> void:
	state = value
	_version.visible = value == State.MAIN
	_update_button.visible = value == State.MAIN and not _update_url.is_empty()
	state_changed.emit(int(value))


func _build_custom_rows() -> void:
	for key in QualitySettings.CUSTOM_KEYS:
		var option: Dictionary = QualitySettings.OPTIONS[key]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_color_override("font_color", Color(0.42, 0.43, 0.45, 1))
		label.add_theme_font_size_override("font_size", 14)
		label.text = option["label"]
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var value := OptionButton.new()
		value.custom_minimum_size = Vector2(150, 46)
		value.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var names: Array = option["names"]
		for index in names.size():
			value.add_item(names[index], index)
		value.item_selected.connect(_on_custom_selected.bind(key))
		row.add_child(label)
		row.add_child(value)
		_custom_rows.add_child(row)
		_custom_option_buttons[key] = value


func _configure_platform() -> void:
	var mobile := QualitySettings.is_mobile()
	_display_value.get_parent().visible = not mobile
	if not mobile:
		return
	_aa_value.set_item_disabled(QualitySettings.AA_OFF, true)
	_aa_value.set_item_disabled(QualitySettings.AA_TAA, true)
	_samples_value.set_item_disabled(2, true)
	var render_scale := _custom_option_buttons.get("render_scale") as OptionButton
	if render_scale != null:
		var full_index: int = (QualitySettings.OPTIONS["render_scale"]["values"] as Array).find(1.0)
		for index in render_scale.item_count:
			render_scale.set_item_disabled(index, index != full_index)


func _keep_audio_playing(node: Node) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
		node.process_mode = Node.PROCESS_MODE_ALWAYS
	for child in node.get_children():
		_keep_audio_playing(child)


func _ensure_buses() -> void:
	for bus_name in [GAME_BUS, MUSIC_BUS]:
		var index := AudioServer.get_bus_index(bus_name)
		if index == -1:
			AudioServer.add_bus()
			index = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")
		if bus_name == GAME_BUS:
			_game_bus_index = index
		else:
			_music_bus_index = index
	_music.bus = MUSIC_BUS
	if _spectrum == null:
		var spectrum := AudioEffectSpectrumAnalyzer.new()
		spectrum.buffer_length = 0.1
		spectrum.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_1024
		AudioServer.add_bus_effect(_music_bus_index, spectrum)
		_spectrum = AudioServer.get_bus_effect_instance(
			_music_bus_index, AudioServer.get_bus_effect_count(_music_bus_index) - 1
		) as AudioEffectSpectrumAnalyzerInstance


func _route_audio(node: Node) -> void:
	if node is AudioStreamPlayer and node != _music:
		(node as AudioStreamPlayer).bus = GAME_BUS
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).bus = GAME_BUS
	for child in node.get_children():
		_route_audio(child)


func _set_game_audio_muted(muted: bool) -> void:
	if _game_bus_index >= 0:
		AudioServer.set_bus_mute(_game_bus_index, muted)


func _set_game_audio_paused(paused: bool) -> void:
	_set_game_audio_muted(paused)
	_apply_audio_pause(get_tree().root, paused)


func _apply_audio_pause(node: Node, paused: bool) -> void:
	if node is AudioStreamPlayer:
		var player := node as AudioStreamPlayer
		if player.bus == GAME_BUS:
			player.stream_paused = paused
	elif node is AudioStreamPlayer3D:
		var player := node as AudioStreamPlayer3D
		if player.bus == GAME_BUS:
			player.stream_paused = paused
	for child in node.get_children():
		_apply_audio_pause(child, paused)


func _set_menu_music(enabled: bool) -> void:
	if _music == null:
		return
	if enabled:
		if not _music.playing:
			_music.play()
	elif _music.playing:
		_music.stop()


func _process(delta: float) -> void:
	if _menu_camera == null or _panel == null:
		return
	if _music == null or not _music.playing:
		_analysis_accum = 0.0
		_music_level = move_toward(_music_level, 0.0, delta * 6.0)
		_music_floor = move_toward(_music_floor, 0.0, delta * 6.0)
		_onset = move_toward(_onset, 0.0, delta * 6.0)
		_menu_camera.fov = lerpf(_menu_camera.fov, _base_fov, clampf(delta * 8.0, 0.0, 1.0))
		_panel.scale = _panel.scale.lerp(Vector2.ONE, clampf(delta * 8.0, 0.0, 1.0))
		return
	_analysis_accum += delta
	if _analysis_accum >= ANALYSIS_INTERVAL:
		var step := _analysis_accum
		_analysis_accum = 0.0
		var peak := maxf(
			AudioServer.get_bus_peak_volume_left_db(_music_bus_index, 0),
			AudioServer.get_bus_peak_volume_right_db(_music_bus_index, 0)
		)
		var target := 0.0
		if peak > -60.0:
			target = clampf((peak + 40.0) / 32.0, 0.0, 1.0)
		var speed := 20.0 if target > _music_level else 7.0
		_music_level = lerpf(_music_level, target, clampf(step * speed, 0.0, 1.0))
		_music_floor = lerpf(_music_floor, _music_level, clampf(step * 0.9, 0.0, 1.0))
		var flux := _spectral_flux(step)
		var target_onset := pow(flux, 0.6)
		_onset = lerpf(
			_onset, target_onset,
			clampf(step * (24.0 if target_onset > _onset else 8.0), 0.0, 1.0)
		)
	var transient := clampf((_music_level - _music_floor) * 4.0, 0.0, 1.0)
	var pulse := clampf(_music_level * 0.4 + transient * 0.25 + _onset * 1.25, 0.0, 1.0)
	_menu_camera.fov = _base_fov - music_fov_zoom * pulse
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2.ONE * (1.0 + music_ui_zoom * pulse)


func _spectral_flux(delta: float) -> float:
	if _spectrum == null:
		return 0.0
	var flux := 0.0
	var best := 0.0
	for i in SPECTRAL_RANGES.size():
		var value := _spectrum.get_magnitude_for_frequency_range(
			SPECTRAL_RANGES[i].x,
			SPECTRAL_RANGES[i].y,
			AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_AVERAGE
		).length()
		var rise := maxf(value - _band_prev[i], 0.0)
		_rise_peak[i] = maxf(rise, _rise_peak[i] * exp(-delta * 0.7))
		var normalized := clampf(rise / maxf(_rise_peak[i], 0.00001), 0.0, 1.0)
		flux += normalized
		best = maxf(best, normalized)
		_band_prev[i] = value
	flux /= float(SPECTRAL_RANGES.size())
	return minf(best * 0.7 + flux * 0.6, 1.0)


func _reset_menu_view() -> void:
	_music_level = 0.0
	_music_floor = 0.0
	_onset = 0.0
	_analysis_accum = 0.0
	if _menu_camera != null:
		_menu_camera.fov = _base_fov
	if _panel != null:
		_panel.scale = Vector2.ONE


func _load_player(loaded: bool) -> void:
	if _player != null:
		_player.process_mode = Node.PROCESS_MODE_INHERIT if loaded else Node.PROCESS_MODE_DISABLED
		_player.visible = loaded
		if _player.has_method("set_look_enabled"):
			_player.set_look_enabled(loaded)
	if _player_camera != null:
		_player_camera.current = loaded
	if _menu_camera != null:
		_menu_camera.current = not loaded


func _set_header(title: String, title_b_visible: bool) -> void:
	_title_a.text = title
	_title_b.visible = title_b_visible


func _focus(button: Node) -> void:
	if button is Control:
		(button as Control).grab_focus()


func _show_main() -> void:
	_set_state(State.MAIN)
	visible = true
	set_process(true)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_set_header("5 Nights", true)
	_main_buttons.visible = true
	_pause_buttons.visible = false
	_settings.visible = false
	_confirm.visible = false
	_load_player(false)
	if _player != null and _player.has_method("reset_view"):
		_player.reset_view()
	_reset_night()
	_reset_menu_view()
	_set_game_audio_paused(true)
	_set_menu_music(true)
	_focus(_main_buttons.get_child(0))


func _show_pause() -> void:
	_set_state(State.PAUSED)
	visible = true
	set_process(true)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_set_game_audio_paused(true)
	_set_header("Paused", false)
	_main_buttons.visible = false
	_pause_buttons.visible = true
	_settings.visible = false
	_confirm.visible = false
	_set_menu_music(false)
	_reset_menu_view()
	_focus(_pause_buttons.get_child(0))


func _show_settings() -> void:
	_return_state = state
	_set_state(State.SETTINGS)
	visible = true
	set_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_set_game_audio_paused(true)
	_set_header("Settings", false)
	_main_buttons.visible = false
	_pause_buttons.visible = false
	_settings.visible = true
	_confirm.visible = false
	_sync_settings()
	_focus(_quality_value)


func _show_confirm() -> void:
	_set_state(State.CONFIRM)
	visible = true
	set_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_set_game_audio_paused(true)
	_set_header("Main Menu", false)
	_main_buttons.visible = false
	_pause_buttons.visible = false
	_settings.visible = false
	_confirm.visible = true
	_focus(_confirm.get_node("Cancel"))


func _close_settings() -> void:
	if _return_state == State.PAUSED:
		_show_pause()
	else:
		_show_main()


func _close_confirm() -> void:
	_show_pause()


func _sync_settings() -> void:
	_quality_value.select(QualitySettings.preset)
	_display_value.select(1 if _fullscreen else 0)
	var aa_mode := int(QualitySettings.values["aa_mode"])
	var samples := int(QualitySettings.values["msaa"])
	_aa_value.select(aa_mode)
	_samples_value.select(samples)
	_aa_options.visible = aa_mode == QualitySettings.AA_MSAA
	_custom_rows.visible = true
	if _debug_menu != null and _debug_menu.has_method("is_active"):
		_debug_toggle.set_pressed_no_signal(bool(_debug_menu.call("is_active")))
	for key in _custom_option_buttons.keys():
		var value: OptionButton = _custom_option_buttons[key]
		value.select(QualitySettings.option_index(key))


func _on_debug_toggled(pressed: bool) -> void:
	if _debug_menu != null and _debug_menu.has_method("set_active"):
		_debug_menu.call("set_active", pressed)


func _apply_window_mode() -> void:
	if DisplayServer.get_name() == "headless" or QualitySettings.is_mobile():
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if _fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)


func _set_fullscreen(enabled: bool) -> void:
	_fullscreen = enabled
	_apply_window_mode()
	_display_value.select(1 if enabled else 0)
	_save_settings()


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		QualitySettings.reset_to_default()
		QualitySettings.apply()
		return
	_fullscreen = bool(config.get_value("display", "fullscreen", _fullscreen))
	QualitySettings.load_from_config(config)


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("display", "fullscreen", _fullscreen)
	QualitySettings.save_to_config(config)
	config.save(SETTINGS_PATH)


func _play() -> void:
	_enter_game(true)


func _enter_game(start_new_night: bool) -> void:
	_set_state(State.PLAYING)
	visible = false
	set_process(false)
	get_tree().paused = false
	_set_game_audio_paused(false)
	_set_menu_music(false)
	_reset_menu_view()
	_load_player(true)
	if start_new_night:
		_start_night()


func show_ending() -> void:
	_set_state(State.ENDING)
	visible = false
	set_process(false)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func return_to_main_menu() -> void:
	_show_main()


func _start_night() -> void:
	if _night_clock != null and _night_clock.has_method("start_night"):
		_night_clock.start_night()


func _reset_night() -> void:
	if _night_clock != null and _night_clock.has_method("reset_night"):
		_night_clock.reset_night()


func _pause() -> void:
	_show_pause()


func _resume() -> void:
	_enter_game(false)


func _on_play_pressed() -> void:
	_play()


func _on_settings_pressed() -> void:
	_show_settings()


func _on_update_pressed() -> void:
	if not _update_url.is_empty():
		OS.shell_open(_update_url)


func _on_update_available(version: String, url: String) -> void:
	_update_url = url
	_update_button.text = "Update available: v%s" % version
	_update_button.visible = state == State.MAIN


func _on_back_pressed() -> void:
	_close_settings()


func _on_quality_selected(index: int) -> void:
	QualitySettings.select_preset(index)
	_sync_settings()
	_save_settings()


func _on_custom_selected(index: int, key: String) -> void:
	QualitySettings.set_option_index(key, index)
	_sync_settings()
	_save_settings()


func _on_display_selected(index: int) -> void:
	_set_fullscreen(index == 1)


func _on_aa_selected(index: int) -> void:
	QualitySettings.set_value("aa_mode", index)
	QualitySettings.set_value("msaa", int(QualitySettings.values["msaa"]))
	_sync_settings()
	_save_settings()


func _on_samples_selected(index: int) -> void:
	QualitySettings.set_value("msaa", index)
	_sync_settings()
	_save_settings()


func _on_resume_pressed() -> void:
	_resume()


func _on_main_menu_pressed() -> void:
	_show_confirm()


func _on_cancel_pressed() -> void:
	_close_confirm()


func _on_confirm_pressed() -> void:
	_show_main()
