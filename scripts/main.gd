extends Node3D

const SaveManagerScript = preload("res://scripts/core/save_manager.gd")
const AudioManagerScript = preload("res://scripts/core/audio_manager.gd")
const BoardSceneScript = preload("res://scripts/game/board_scene_3d.gd")
const MainUIScript = preload("res://scripts/ui/main_ui.gd")
const UpdateCheckerScript = preload("res://scripts/core/update_checker.gd")

var save_mgr: SaveManagerScript
var audio_mgr: AudioManagerScript
var board_3d: BoardSceneScript
var ui: MainUIScript

var loading_layer: CanvasLayer
var loading_progress: ProgressBar
var loading_status: Label


func _ready() -> void:
	# Show the opening screen before initializing the game systems.
	_create_loading_screen()
	await get_tree().process_frame
	_set_loading(8, "Preparing your puzzle world...")

	# Load the player's real saved progress.
	save_mgr = SaveManagerScript.new()
	add_child(save_mgr)
	_set_loading(25, "Loading saved progress...")
	await get_tree().process_frame

	# Initialize audio and apply the player's saved audio settings.
	audio_mgr = AudioManagerScript.new()
	add_child(audio_mgr)
	_apply_audio_settings()
	_set_loading(42, "Initializing music and sound...")
	await get_tree().process_frame

	# Build the actual 3D world and its showcase board.
	board_3d = BoardSceneScript.new()
	board_3d.bind_managers(save_mgr, audio_mgr)
	add_child(board_3d)
	_set_loading(76, "Building the 3D puzzle arena...")
	await get_tree().process_frame

	# Create the playable menus, level selector, HUD and dialogs.
	ui = MainUIScript.new()
	add_child(ui)
	ui.bind_managers(save_mgr, audio_mgr)
	_connect_signals()
	_set_loading(94, "Preparing menus and game controls...")
	await get_tree().process_frame

	# The game is ready. Reveal the home screen.
	_set_loading(100, "Ready! Have fun.")
	await get_tree().create_timer(0.18).timeout
	await _close_loading_screen()

	# Check the hosted release manifest for a newer APK.
	var update_checker = UpdateCheckerScript.new()
	update_checker.name = "UpdateChecker"
	add_child(update_checker)
	update_checker.check_for_updates()


func _create_loading_screen() -> void:
	loading_layer = CanvasLayer.new()
	loading_layer.layer = 100
	add_child(loading_layer)

	var background := ColorRect.new()
	background.color = Color("#080f22")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_layer.add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.add_child(center)

	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(570, 0)
	content.add_theme_constant_override("separation", 18)
	center.add_child(content)

	var emblem := Label.new()
	emblem.text = "✦"
	emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emblem.add_theme_font_size_override("font_size", 76)
	emblem.add_theme_color_override("font_color", Color("#ffd36b"))
	content.add_child(emblem)

	var title := Label.new()
	title.text = "DESI BRAIN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 43)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.add_theme_color_override("font_shadow_color", Color("#42d6ff"))
	title.add_theme_constant_override("shadow_offset_y", 2)
	content.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "PUZZLE 3D"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 28)
	subtitle.add_theme_color_override("font_color", Color("#42d6ff"))
	content.add_child(subtitle)

	var tagline := Label.new()
	tagline.text = "100 LEVELS  •  5 WORLDS  •  ONE SHARP MIND"
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 14)
	tagline.add_theme_color_override("font_color", Color("#b8c9e8"))
	content.add_child(tagline)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 34
	content.add_child(spacer)

	loading_status = Label.new()
	loading_status.text = "Starting game..."
	loading_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_status.add_theme_font_size_override("font_size", 17)
	loading_status.add_theme_color_override("font_color", Color("#e7efff"))
	content.add_child(loading_status)

	loading_progress = ProgressBar.new()
	loading_progress.min_value = 0
	loading_progress.max_value = 100
	loading_progress.value = 0
	loading_progress.show_percentage = true
	loading_progress.custom_minimum_size = Vector2(0, 22)
	content.add_child(loading_progress)

	var footer := Label.new()
	footer.text = "MADE FOR PUZZLE LOVERS"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color("#7185aa"))
	content.add_child(footer)


func _set_loading(percent: float, message: String) -> void:
	if loading_progress != null:
		loading_progress.value = percent
	if loading_status != null:
		loading_status.text = message


func _close_loading_screen() -> void:
	if not is_instance_valid(loading_layer):
		return
	var fade := create_tween()
	fade.tween_property(loading_layer, "modulate:a", 0.0, 0.35)
	await fade.finished
	loading_layer.queue_free()


func _connect_signals() -> void:
	ui.play_level_requested.connect(func(lvl: int):
		ui.show_hud()
		board_3d.start_level(lvl)
	)
	ui.home_requested.connect(func():
		board_3d.load_showcase()
	)
	ui.restart_requested.connect(func():
		board_3d.restart_level()
	)
	ui.undo_requested.connect(func():
		board_3d.undo_last_move()
	)
	ui.hint_requested.connect(func():
		if save_mgr.get_hints_left() <= 0:
			ui.show_toast("No hints left! Earn 3★ on a new level for +1 Hint.", false)
			return
		if board_3d.show_hint():
			save_mgr.consume_hint()
			board_3d._emit_state("Hint activated!")
	)
	ui.camera_reset_requested.connect(func():
		board_3d.reset_camera()
	)
	ui.settings_changed.connect(_apply_audio_settings)
	ui.update_check_requested.connect(_check_for_updates_manually)
	ui.notification_permission_requested.connect(_request_notification_permission)

	board_3d.state_changed.connect(ui.update_hud_state)
	board_3d.arrow_feedback.connect(ui.show_toast)
	board_3d.level_won.connect(ui.show_win_modal)
	board_3d.level_failed.connect(ui.show_fail_modal)
	board_3d.achievement_unlocked.connect(func(ach_id: String):
		for def in SaveManagerScript.ACHIEVEMENTS_DEF:
			if def["id"] == ach_id:
				ui.show_toast("🏆 Trophy Unlocked: %s!" % def["title"], true)
				break
	)


func _check_for_updates_manually() -> void:
	var checker := get_node_or_null("UpdateChecker")
	if checker != null:
		checker.check_for_updates(true)


func _request_notification_permission() -> void:
	if not OS.has_feature("android"):
		ui.show_toast("Notification permission is available in the Android APK.", false)
		return
	var granted := OS.request_permissions()
	if granted:
		ui.show_toast("Android permissions request completed. Check app notification settings if alerts remain blocked.", true)
	else:
		var dialog := AcceptDialog.new()
		dialog.title = "Enable notifications"
		dialog.dialog_text = "If Android has blocked notifications, open Settings > Apps > Desi Brain Puzzle 3D > Notifications and allow them."
		add_child(dialog)
		dialog.popup_centered(Vector2i(560, 260))


func _apply_audio_settings() -> void:
	if save_mgr == null or audio_mgr == null:
		return
	audio_mgr.apply_settings(
		bool(save_mgr.get_setting("music_enabled", true)),
		bool(save_mgr.get_setting("sfx_enabled", true)),
		float(save_mgr.get_setting("music_volume", 0.70)),
		float(save_mgr.get_setting("sfx_volume", 0.85))
	)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if ui != null:
			ui.handle_back_button()
