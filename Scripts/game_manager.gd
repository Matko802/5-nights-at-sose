extends Node

signal won
signal lost(killer: String)
signal threat_started(location: String)

@export var clock_path: NodePath = ^"../NightClock"
@export var auto_threat_path: NodePath = ^"../Watok"
@export var self_managed_threat_paths: Array[NodePath] = [
	^"../Stefos",
	^"../HallFigure",
]
@export var scheduled_threat_paths: Array[NodePath] = []
@export_range(0.0, 6.0, 0.05) var first_hour: float = 2.15
@export_range(0.0, 6.0, 0.05) var last_hour: float = 4.95
@export_range(0.0, 6.0, 0.05) var night_end_hour: float = 6.0
@export_range(0.0, 2.0, 0.05) var end_margin_hours: float = 0.7
@export_range(0.0, 0.5, 0.01) var slot_jitter_hours: float = 0.16

var _clock: Node = null
var _threats: Array[Node] = []
var _pending: Array[Dictionary] = []
var _active: Node = null
var _running: bool = false
var _finished: bool = false
var _killer_name: String = ""


func _ready() -> void:
	set_process(false)
	_clock = get_node_or_null(clock_path)
	var auto_threat := get_node_or_null(auto_threat_path)
	if auto_threat != null:
		_connect_threat(auto_threat)
	for path in self_managed_threat_paths:
		var threat := get_node_or_null(path)
		if threat != null:
			_connect_self_managed(threat)
	for path in scheduled_threat_paths:
		var threat := get_node_or_null(path)
		if threat != null:
			_threats.append(threat)
			_connect_threat(threat)
	if _clock != null:
		if _clock.has_signal("night_started"):
			_clock.night_started.connect(_on_night_started)
		if _clock.has_signal("night_finished"):
			_clock.night_finished.connect(_on_night_finished)
	_on_night_started()


func _process(_delta: float) -> void:
	if not _running or _finished or _clock == null:
		return
	if _active != null and _active.has_method("is_active") and not _active.is_active():
		_active = null
	if _active != null:
		return
	var hours := float(_clock.get("time_hours"))
	for index in _pending.size():
		if hours < float(_pending[index]["hour"]):
			continue
		var threat: Node = _pending[index]["threat"]
		_pending.remove_at(index)
		_active = threat
		if threat.has_method("begin_encounter"):
			threat.begin_encounter()
		if _pending.is_empty():
			set_process(false)
		return


func _connect_threat(threat: Node) -> void:
	if threat.has_signal("started"):
		threat.started.connect(_on_threat_started.bind(threat))
	if threat.has_signal("defeated"):
		threat.defeated.connect(_on_threat_defeated.bind(threat))
	if threat.has_signal("escaped"):
		threat.escaped.connect(_on_threat_escaped.bind(threat))


func _connect_self_managed(threat: Node) -> void:
	if threat.has_signal("escaped"):
		threat.escaped.connect(_on_threat_escaped.bind(threat))


func _on_night_started() -> void:
	_running = true
	_finished = false
	_active = null
	_build_schedule()
	set_process(not _pending.is_empty())


func _build_schedule() -> void:
	_pending.clear()
	if _threats.is_empty() or _clock == null:
		return
	var order := _threats.duplicate()
	order.shuffle()
	var usable_end := minf(last_hour, night_end_hour - end_margin_hours)
	var span := maxf(usable_end - first_hour, 0.05)
	var slot := span / float(order.size())
	for index in order.size():
		var center := first_hour + slot * (float(index) + 0.5)
		var jitter := randf_range(-slot_jitter_hours, slot_jitter_hours)
		var hour := clampf(center + jitter, first_hour, usable_end)
		_pending.append({"threat": order[index], "hour": hour})


func _on_threat_started(threat: Node) -> void:
	if _finished:
		return
	_active = threat
	var label := ""
	if threat.get("location_label") != null:
		label = str(threat.get("location_label"))
	threat_started.emit(label)


func _on_threat_defeated(threat: Node) -> void:
	if _active == threat:
		_active = null


func _on_threat_escaped(threat: Node) -> void:
	if _finished:
		return
	_finished = true
	_running = false
	set_process(false)
	_killer_name = str(threat.get("display_name")) if threat.get("display_name") != null else str(threat.name)
	if _clock != null:
		_clock.set("running", false)
	lost.emit(_killer_name)


func _on_night_finished() -> void:
	if _finished:
		return
	_finished = true
	_running = false
	set_process(false)
	if _active != null and _active.has_method("cancel"):
		_active.cancel()
	_active = null
	won.emit()
