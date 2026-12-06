extends Control

@onready var logo: TextureRect = $Center/Box/Logo
@onready var audio_player: AudioStreamPlayer = $AudioStreamPlayer

var _leaving := false


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	audio_player.play()
	logo.modulate.a = 0.0
	logo.scale = Vector2(0.85, 0.85)
	await get_tree().process_frame
	logo.pivot_offset = logo.size * 0.5
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(logo, "modulate:a", 1.0, 0.8).set_ease(Tween.EASE_OUT)
	tween.tween_property(logo, "scale", Vector2.ONE, 0.8).set_ease(Tween.EASE_OUT)


func _input(event: InputEvent) -> void:
	if event.is_pressed():
		_transition_to_game()


func _transition_to_game() -> void:
	if _leaving:
		return
	_leaving = true
	get_tree().change_scene_to_file("res://Scenes/main.tscn")
