extends CanvasLayer

const VIBRATION_MS := 700
const VIBRATION_AMPLITUDE := 1.0

var _flashing: bool = false

@onready var _flash: ColorRect = $Flash
@onready var _scream: AudioStreamPlayer = $Scream


func _ready() -> void:
	visible = false
	_flash.color = Color(1, 1, 1, 0)


func flash() -> void:
	if _flashing:
		return
	_flashing = true
	visible = true
	_flash.color = Color(1, 1, 1, 0.65)
	_scream.stop()
	_scream.play()
	_vibrate()
	var tween := create_tween()
	tween.tween_property(_flash, "color:a", 0.0, 0.34)
	tween.tween_callback(_finish)


func _vibrate() -> void:
	if DisplayServer.is_touchscreen_available():
		Input.vibrate_handheld(VIBRATION_MS, VIBRATION_AMPLITUDE)


func _finish() -> void:
	visible = false
	_flashing = false
