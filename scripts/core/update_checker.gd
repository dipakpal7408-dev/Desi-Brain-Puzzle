extends Node

const MANIFEST_URL := "https://raw.githubusercontent.com/dipakpal7408-dev/Desi-Brain-Puzzle/main/latest.json"
const CURRENT_VERSION := "1.0.0"

var http: HTTPRequest

func _ready() -> void:
	http = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(_on_manifest_received)

func check_for_updates() -> void:
	var error := http.request(MANIFEST_URL)
	if error != OK:
		push_warning("Could not start update check: %s" % error_string(error))

func _on_manifest_received(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var latest := str(parsed.get("version", CURRENT_VERSION))
	if not _is_newer_version(latest, CURRENT_VERSION):
		return
	var apk_url := str(parsed.get("apk_url", ""))
	if apk_url.is_empty():
		return
	_show_update_dialog(latest, str(parsed.get("notes", "Bug fixes and improvements.")), apk_url, bool(parsed.get("force_update", false)))

func _is_newer_version(latest: String, current: String) -> bool:
	var a := latest.split(".")
	var b := current.split(".")
	for i in range(maxi(a.size(), b.size())):
		var av := int(a[i]) if i < a.size() else 0
		var bv := int(b[i]) if i < b.size() else 0
		if av > bv:
			return true
		if av < bv:
			return false
	return false

func _show_update_dialog(version: String, notes: String, apk_url: String, force: bool) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Update available"
	dialog.dialog_text = "Desi Brain Puzzle %s is available.\n\nWhat's new:\n%s\n\nChoose Update Now to download and install the APK." % [version, notes]
	dialog.ok_button_text = "Update Now"
	dialog.confirmed.connect(func():
		OS.shell_open(apk_url)
	)
	if not force:
		dialog.add_cancel_button("Later")
		dialog.canceled.connect(func(): pass)
	add_child(dialog)
	dialog.popup_centered(Vector2i(560, 360))
