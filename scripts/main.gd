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
var update_checker: UpdateCheckerScript

var loading_layer: CanvasLayer
var loading_root: Control
var loading_progress: ProgressBar
var loading_status: Label
var _loading_held_for_privacy := false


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
	while _loading_held_for_privacy:
		await get_tree().process_frame
	await _close_loading_screen()

	# Check the hosted release manifest for a newer APK.
	update_checker = UpdateCheckerScript.new()
	update_checker.name = "UpdateChecker"
	add_child(update_checker)
	update_checker.update_available.connect(_on_update_available)
	update_checker.up_to_date.connect(_on_up_to_date)
	update_checker.check_failed.connect(_on_update_check_failed)
	update_checker.web_platform_notice.connect(_on_web_update_notice)
	update_checker.check_for_updates(false)


func _create_loading_screen() -> void:
	loading_layer = CanvasLayer.new()
	loading_layer.layer = 100
	add_child(loading_layer)

	loading_root = Control.new()
	loading_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_layer.add_child(loading_root)

	var background := ColorRect.new()
	background.color = Color("#060b1a")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_root.add_child(background)

	if ResourceLoader.exists("res://assets/ui/loading_showcase.png"):
		var bg_photo := TextureRect.new()
		bg_photo.texture = load("res://assets/ui/loading_showcase.png")
		bg_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_photo.modulate = Color(1, 1, 1, 0.22)
		bg_photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		loading_root.add_child(bg_photo)

	# Side Privacy Policy pill on loading page (top-right side)
	var side_priv_btn := Button.new()
	side_priv_btn.text = "🔒 Privacy Policy"
	side_priv_btn.anchor_left = 1.0
	side_priv_btn.anchor_right = 1.0
	side_priv_btn.anchor_top = 0.03
	side_priv_btn.anchor_bottom = 0.03
	side_priv_btn.offset_left = -215
	side_priv_btn.offset_right = -20
	side_priv_btn.offset_bottom = 44
	side_priv_btn.add_theme_font_size_override("font_size", 15)
	var sb_priv := StyleBoxFlat.new()
	sb_priv.bg_color = Color(0.08, 0.14, 0.28, 0.90)
	sb_priv.border_color = Color(0.26, 0.84, 1.0, 0.55)
	sb_priv.set_border_width_all(1)
	sb_priv.set_corner_radius_all(14)
	side_priv_btn.add_theme_stylebox_override("normal", sb_priv)
	side_priv_btn.add_theme_stylebox_override("hover", sb_priv)
	side_priv_btn.add_theme_color_override("font_color", Color("#9fe4ff"))
	side_priv_btn.pressed.connect(_open_loading_privacy_dialog)
	loading_root.add_child(side_priv_btn)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loading_root.add_child(center)

	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(580, 0)
	content.add_theme_constant_override("separation", 14)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(content)

	# Game Showcase Photo Card in center
	var photo_frame := PanelContainer.new()
	var pf_style := StyleBoxFlat.new()
	pf_style.bg_color = Color(0.07, 0.11, 0.23, 0.92)
	pf_style.border_color = Color(0.26, 0.84, 1.0, 0.55)
	pf_style.set_border_width_all(2)
	pf_style.set_corner_radius_all(24)
	pf_style.set_content_margin_all(10)
	pf_style.shadow_color = Color(0, 0, 0, 0.55)
	pf_style.shadow_size = 18
	photo_frame.add_theme_stylebox_override("panel", pf_style)
	content.add_child(photo_frame)

	var hero_tex := TextureRect.new()
	if ResourceLoader.exists("res://assets/ui/loading_showcase.png"):
		hero_tex.texture = load("res://assets/ui/loading_showcase.png")
	elif ResourceLoader.exists("res://assets/icons/app_icon_512.png"):
		hero_tex.texture = load("res://assets/icons/app_icon_512.png")
	hero_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hero_tex.custom_minimum_size = Vector2(540, 360)
	photo_frame.add_child(hero_tex)

	var title := Label.new()
	title.text = "DESI BRAIN PUZZLE 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.add_theme_color_override("font_shadow_color", Color("#2fd3ff"))
	title.add_theme_constant_override("shadow_offset_y", 2)
	content.add_child(title)

	var tagline := Label.new()
	tagline.text = "200 LEVELS  •  10 WORLDS  •  REALISTIC 3D LOGIC"
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 15)
	tagline.add_theme_color_override("font_color", Color("#ffd86b"))
	content.add_child(tagline)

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
	loading_progress.custom_minimum_size = Vector2(0, 24)
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.11, 0.16, 0.30, 0.9)
	pb_bg.set_corner_radius_all(10)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color("#2fd3ff")
	pb_fill.set_corner_radius_all(10)
	loading_progress.add_theme_stylebox_override("background", pb_bg)
	loading_progress.add_theme_stylebox_override("fill", pb_fill)
	content.add_child(loading_progress)

	var footer := Label.new()
	footer.text = "100% OFFLINE • NO ADS • ZERO DATA COLLECTION"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 13)
	footer.add_theme_color_override("font_color", Color("#c2d6f5"))
	content.add_child(footer)


func _open_loading_privacy_dialog() -> void:
	_loading_held_for_privacy = true
	var dlg := AcceptDialog.new()
	dlg.title = "Privacy Policy — Desi Brain Puzzle 3D"
	dlg.dialog_text = (
		"• 100% Offline & Ad-Free: Zero personal data, location, or device IDs are collected.\n"
		+ "• Local Progress Only: Levels, stars & audio settings stay on your device.\n"
		+ "• Reset anytime in Settings -> Reset Progress.\n\n"
		+ "Full Policy: https://dipakpal7408-dev.github.io/Desi-Brain-Puzzle/privacy-policy.html"
	)
	dlg.ok_button_text = "Close & Continue"
	dlg.add_button("Open Web Policy", false, "open_web")
	dlg.custom_action.connect(func(action_name: StringName):
		if action_name == &"open_web":
			OS.shell_open("https://dipakpal7408-dev.github.io/Desi-Brain-Puzzle/privacy-policy.html")
	)
	dlg.confirmed.connect(func():
		_loading_held_for_privacy = false
		dlg.queue_free()
	)
	dlg.canceled.connect(func():
		_loading_held_for_privacy = false
		dlg.queue_free()
	)
	loading_layer.add_child(dlg)
	dlg.popup_centered(Vector2i(580, 340))


func _set_loading(percent: float, message: String) -> void:
	if loading_progress != null:
		loading_progress.value = percent
	if loading_status != null:
		loading_status.text = message


func _close_loading_screen() -> void:
	if not is_instance_valid(loading_layer):
		return
	if is_instance_valid(loading_root):
		var fade := create_tween()
		fade.tween_property(loading_root, "modulate:a", 0.0, 0.30)
		await fade.finished
	if is_instance_valid(loading_layer):
		loading_layer.queue_free()
		loading_layer = null
		loading_root = null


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
	ui.update_download_requested.connect(_download_apk_update)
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
	if update_checker == null:
		return
	if not update_checker.latest_update_info.is_empty():
		ui.show_update_available_modal(update_checker.latest_update_info)
		return
	ui.show_toast("Checking for updates...", true)
	update_checker.check_for_updates(true)


func _download_apk_update(update_url: String) -> void:
	if update_checker != null:
		update_checker.open_update_link(update_url)
	if OS.has_feature("playstore"):
		ui.show_toast("Opening Google Play Store to update!", true)
	else:
		ui.show_toast("Opening APK download — tap Open when download finishes to update!", true)


func _on_update_available(info: Dictionary) -> void:
	if ui != null:
		ui.show_update_available_modal(info)


func _on_up_to_date(current_version: String, is_manual: bool) -> void:
	if is_manual and ui != null:
		ui.show_up_to_date_modal(current_version)


func _on_update_check_failed(reason: String, is_manual: bool) -> void:
	if is_manual and ui != null:
		ui.show_toast(reason, false)


func _on_web_update_notice(current_version: String, apk_url: String) -> void:
	if ui != null:
		ui.show_web_update_modal(current_version, apk_url)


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
