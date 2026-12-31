extends Node
class_name UpdateChecker

# Checks public release manifests without touching user://save_data.json.
const PRIMARY_MANIFEST_URL := "https://dipakpal7408-dev.github.io/Desi-Brain-Puzzle/latest.json"
const FALLBACK_MANIFEST_URL := "https://raw.githubusercontent.com/dipakpal7408-dev/Desi-Brain-Puzzle/main/latest.json"
const DEFAULT_PLAY_STORE_URL := "https://play.google.com/store/apps/details?id=com.desibrainpuzzle.game"
const DEFAULT_APK_URL := "https://github.com/dipakpal7408-dev/Desi-Brain-Puzzle/releases/latest/download/DesiBrainPuzzle.apk"

signal update_available(info: Dictionary)
signal up_to_date(current_version: String, is_manual: bool)
signal check_failed(reason: String, is_manual: bool)
signal web_platform_notice(current_version: String, store_url: String)

var http: HTTPRequest
var is_checking := false
var show_manual_result := false
var _using_fallback := false
var latest_update_info: Dictionary = {}


func _ready() -> void:
	http = HTTPRequest.new()
	http.timeout = 12.0
	add_child(http)
	http.request_completed.connect(_on_manifest_received)


static func is_playstore_build() -> bool:
	return OS.has_feature("playstore")


static func get_current_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "1.0.0"))


static func compare_versions(latest: String, current: String) -> int:
	var a := latest.strip_edges().lstrip("vV").split(".")
	var b := current.strip_edges().lstrip("vV").split(".")
	var n := maxi(a.size(), b.size())
	for i in range(n):
		var av := int(a[i]) if i < a.size() else 0
		var bv := int(b[i]) if i < b.size() else 0
		if av > bv:
			return 1
		if av < bv:
			return -1
	return 0


func check_for_updates(manual: bool = false) -> void:
	var cur := get_current_version()
	if OS.has_feature("web"):
		if manual:
			web_platform_notice.emit(cur, DEFAULT_PLAY_STORE_URL if is_playstore_build() else DEFAULT_APK_URL)
		return

	if OS.has_feature("editor"):
		if manual:
			up_to_date.emit(cur, true)
		return

	if is_checking:
		return

	show_manual_result = manual
	_using_fallback = false
	_start_request(PRIMARY_MANIFEST_URL)


func _start_request(base_url: String) -> void:
	is_checking = true
	var sep := "&" if "?" in base_url else "?"
	var url := "%s%st=%d" % [base_url, sep, int(Time.get_unix_time_from_system())]
	var err := http.request(url)
	if err != OK:
		is_checking = false
		if not _using_fallback:
			_using_fallback = true
			_start_request(FALLBACK_MANIFEST_URL)
		else:
			var was_manual := show_manual_result
			show_manual_result = false
			check_failed.emit("Could not start update check (%s)." % error_string(err), was_manual)


func _on_manifest_received(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	is_checking = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		if not _using_fallback:
			_using_fallback = true
			_start_request(FALLBACK_MANIFEST_URL)
			return
		var was_manual := show_manual_result
		show_manual_result = false
		check_failed.emit("Offline or update server unreachable (HTTP %d)." % response_code, was_manual)
		return

	var info := process_manifest_bytes(body)
	if info.is_empty():
		var was_manual := show_manual_result
		show_manual_result = false
		check_failed.emit("Invalid update manifest received.", was_manual)
		return

	var was_manual := show_manual_result
	show_manual_result = false

	if bool(info.get("has_update", false)):
		latest_update_info = info
		update_available.emit(info)
	else:
		latest_update_info = {}
		up_to_date.emit(str(info.get("current_version", get_current_version())), was_manual)


func process_manifest_bytes(body: PackedByteArray, force_playstore: bool = false) -> Dictionary:
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}

	var current_version := get_current_version()
	var latest_version := str(parsed.get("version", current_version)).strip_edges()
	var use_play := force_playstore or is_playstore_build()

	var play_url := str(parsed.get("play_store_url", DEFAULT_PLAY_STORE_URL)).strip_edges()
	if play_url.is_empty() or not play_url.begins_with("https://play.google.com/"):
		play_url = DEFAULT_PLAY_STORE_URL

	var apk_url := str(parsed.get("apk_url", DEFAULT_APK_URL)).strip_edges()
	if apk_url.is_empty() or not (apk_url.begins_with("https://") or apk_url.begins_with("http://")):
		apk_url = DEFAULT_APK_URL

	# Play Store builds NEVER link to external APK files (strict Google Play policy compliance).
	var target_url := play_url if use_play else apk_url
	var fallback_url := "" if use_play else str(parsed.get("fallback_apk_url", "")).strip_edges()
	var has_update := compare_versions(latest_version, current_version) > 0

	return {
		"has_update": has_update,
		"is_playstore": use_play,
		"current_version": current_version,
		"version": latest_version,
		"notes": str(parsed.get("notes", "Bug fixes, new levels, and improvements.")),
		"update_url": target_url,
		"apk_url": target_url,
		"play_store_url": play_url,
		"fallback_apk_url": fallback_url,
		"force_update": bool(parsed.get("force_update", false)),
	}


func open_update_link(url: String = "") -> void:
	var target := url.strip_edges()
	if target.is_empty():
		var default_url := DEFAULT_PLAY_STORE_URL if is_playstore_build() else DEFAULT_APK_URL
		target = str(latest_update_info.get("update_url", default_url))
	OS.shell_open(target)
