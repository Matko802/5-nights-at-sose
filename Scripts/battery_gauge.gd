extends Control

@export_range(2, 12, 1) var segment_count: int = 6
@export var case_color := Color(0.91, 0.93, 0.95, 1.0)
@export var empty_color := Color(0.16, 0.2, 0.18, 0.7)
@export var full_color := Color(0.55, 0.9, 0.45, 1.0)
@export var mid_color := Color(0.95, 0.75, 0.3, 1.0)
@export var low_color := Color(0.95, 0.3, 0.25, 1.0)

const BORDER := 2.0
const NUB_WIDTH := 6.0
const NUB_GAP := 2.0
const PADDING := 4.0
const SEGMENT_GAP := 2.0

var _percent := 100.0


func set_percent(value: float) -> void:
	var next := clampf(value, 0.0, 100.0)
	if is_equal_approx(_percent, next):
		return
	_percent = next
	queue_redraw()


func _draw() -> void:
	var case_width := size.x - NUB_WIDTH - NUB_GAP
	var case_height := size.y
	if case_width <= BORDER * 2.0 + PADDING * 2.0 or case_height <= BORDER * 2.0 + PADDING * 2.0:
		return
	draw_rect(
		Rect2(BORDER * 0.5, BORDER * 0.5, case_width - BORDER, case_height - BORDER),
		case_color,
		false,
		BORDER
	)
	draw_rect(
		Rect2(case_width + NUB_GAP, case_height * 0.3, NUB_WIDTH, case_height * 0.4),
		case_color
	)
	var inner := Rect2(
		BORDER + PADDING,
		BORDER + PADDING,
		case_width - (BORDER + PADDING) * 2.0,
		case_height - (BORDER + PADDING) * 2.0
	)
	var segment_width := (inner.size.x - SEGMENT_GAP * (segment_count - 1)) / segment_count
	if segment_width <= 0.0:
		return
	var filled := roundi(_percent * segment_count / 100.0)
	var color := full_color
	if _percent <= 20.0:
		color = low_color
	elif _percent <= 50.0:
		color = mid_color
	for index in segment_count:
		var rect := Rect2(
			inner.position.x + index * (segment_width + SEGMENT_GAP),
			inner.position.y,
			segment_width,
			inner.size.y
		)
		draw_rect(rect, color if index < filled else empty_color)
