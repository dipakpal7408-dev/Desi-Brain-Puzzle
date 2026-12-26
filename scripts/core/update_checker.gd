extends Node

# This checker only reads a public JSON manifest. It never reads, writes, or
# migrates user://save_data.json, so existing level progress remains untouched.
const MANIFEST_URL := "https://raw.githubusercontent.com/dipakpal7408-dev/Desi-Brain-Puzzle/main/latest.json"

var http: HTTPRequest
var show_manual_result := false

func _ready() -> void:
	http = HTTPRequest.new()
	http.timeout = 12.0
	add_child(http)
	http.request_completed.connect(_on_manifest_received)

func check_for_updates(manual: bool = false) -> void:
	show_manual_result = manual
	if OS.has_feature("editor"):
		return
	var error := http.request(MANIFEST_URL)
	if error != OK:
		push_warning("Update check could not start: %s" % error_string(error))

func _on_manifest_received(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Update manifest is not valid JSON.")
		return

	var current_version := str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var latest_version := str(parsed.get("version", current_version))
	if not _is_newer_version(latest_version, current_version):
		if show_manual_result:
			_show_info_dialog("You're up to date", "Desi Brain Puzzle 3D v%s is the latest available version." % current_version)
		show_manual_result = false
		return

	var apk_url := str(parsed.get("apk_url", "")).strip_edges()
	if apk_url.is_empty() or not (apk_url.begins_with("https://") or apk_url.begins_with("http://")):
		push_warning("Update manifest has no valid APK URL.")
		return

	show_manual_result = false
	_show_update_dialog(
		latest_version,
		str(parsed.get("notes", "Bug fixes and improvements.")),
		apk_url,
		bool(parsed.get("force_update", false))
	)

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
	var dialog := ConfirmationDialog.new()
	dialog.title = "Update available"
	dialog.dialog_text = "Desi Brain Puzzle %s is available.\n\nWhat's new:\n%s\n\nPress Update Now to open the official APK download. After it downloads, tap the APK in your Downloads and approve Android's Install screen. Your existing game progress is kept by installing over the same app." % [version, notes]
	dialog.ok_button_text = "Update Now"
	if not force:
		dialog.add_cancel_button("Later")
	dialog.confirmed.connect(func():
		# Android opens the download page/browser. Android's package installer
		# must be confirmed by the user; apps cannot silently self-install APKs.
		OS.shell_open(apk_url)
	)
	add_child(dialog)
	dialog.popup_centered(Vector2i(580, 420))


func _show_info_dialog(title_text: String, message: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = title_text
	dialog.dialog_text = message
	add_child(dialog)
	dialog.popup_centered(Vector2i(520, 220))
