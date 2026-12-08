extends Node

signal update_available(version: String, url: String)

const REPO := "Matko802/5-nights-at-sose"
const API_URL := "https://api.github.com/repos/%s/releases/latest" % REPO
const REQUEST_TIMEOUT := 12.0

var latest_version: String = ""
var latest_url: String = ""


func _ready() -> void:
	call_deferred("_check")


func has_update() -> bool:
	return not latest_version.is_empty() and not latest_url.is_empty()


func current_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


func _check() -> void:
	var http := HTTPRequest.new()
	http.timeout = REQUEST_TIMEOUT
	http.request_completed.connect(_on_request_completed.bind(http))
	add_child(http)
	var headers := PackedStringArray([
		"Accept: application/vnd.github+json",
		"User-Agent: 5-nights-at-sose",
	])
	var error := http.request(API_URL, headers, HTTPClient.METHOD_GET)
	if error != OK:
		http.queue_free()


func _on_request_completed(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
	body: PackedByteArray,
	http: HTTPRequest,
) -> void:
	http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return
	var data: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY:
		return
	var release: Dictionary = data
	var tag := str(release.get("tag_name", ""))
	if tag.is_empty():
		return
	var url := str(release.get("html_url", ""))
	if url.is_empty():
		url = "https://github.com/%s/releases/tag/%s" % [REPO, tag]
	if not _is_newer(tag, current_version()):
		return
	latest_version = tag.trim_prefix("v").trim_prefix("V")
	latest_url = url
	update_available.emit(latest_version, latest_url)


func _is_newer(candidate: String, current: String) -> bool:
	var candidate_parts := _version_parts(candidate)
	var current_parts := _version_parts(current)
	var count := maxi(candidate_parts.size(), current_parts.size())
	for index in count:
		var candidate_part: int = candidate_parts[index] if index < candidate_parts.size() else 0
		var current_part: int = current_parts[index] if index < current_parts.size() else 0
		if candidate_part > current_part:
			return true
		if candidate_part < current_part:
			return false
	return false


func _version_parts(version: String) -> Array[int]:
	var cleaned := version.strip_edges().trim_prefix("v").trim_prefix("V")
	var parts: Array[int] = []
	for chunk in cleaned.split(".", false):
		var digits := ""
		for index in chunk.length():
			var code := chunk.unicode_at(index)
			if code < 48 or code > 57:
				break
			digits += chunk[index]
		parts.append(int(digits) if not digits.is_empty() else 0)
	return parts
