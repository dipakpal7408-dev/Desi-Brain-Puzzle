extends CanvasLayer
class_name MainUI

const UIStylesScript = preload("res://scripts/ui/ui_styles.gd")
const LevelDbScript = preload("res://scripts/levels/level_data.gd")
const ThemePaletteScript = preload("res://scripts/game/theme_palette.gd")
const SaveManagerScript = preload("res://scripts/core/save_manager.gd")
const AudioManagerScript = preload("res://scripts/core/audio_manager.gd")

signal play_level_requested(level_num: int)
signal home_requested()
signal restart_requested()
signal undo_requested()
signal hint_requested()
signal camera_reset_requested()
signal settings_changed()
signal update_check_requested()
signal update_download_requested(apk_url: String)
signal notification_permission_requested()

var save_mgr: SaveManagerScript
var audio_mgr: AudioManagerScript

var root: Control

# Panels / Screens
var home_panel: Control
var levels_panel: Control
var hud_panel: Control

# Home references
var home_stars_lbl: Label
var home_trophies_lbl: Label
var home_hints_lbl: Label
var home_play_btn: Button
var home_world_sub: Label
var home_update_btn: Button

# Levels references
var selected_world_tab := 1
var world_tab_buttons: Array[Button] = []
var levels_grid: GridContainer
var levels_total_stars_lbl: Label
var world_banner_lbl: Label

# HUD references
var hud_world_lbl: Label
var hud_level_lbl: Label
var hud_boss_badge: Label
var hud_moves_lbl: Label
var hud_left_lbl: Label
var hud_stars_lbl: Label
var hud_hearts_lbl: Label
var hud_sound_btn: Button
var hud_undo_btn: Button
var hud_hint_btn: Button
var hud_toast_panel: PanelContainer
var hud_toast_lbl: Label
var hud_hint_bar_lbl: Label
var _toast_tween: Tween

# Modals
var modal_backdrop: ColorRect
var win_modal: PanelContainer
var win_rank_lbl: Label
var win_sub_lbl: Label
var win_star_labels: Array[Label] = []
var win_stats_lbl: Label
var win_ach_lbl: Label
var win_next_btn: Button

var fail_modal: PanelContainer
var fail_reason_lbl: Label
var fail_retry_btn: Button

var settings_modal: PanelContainer
var set_music_chk: CheckButton
var set_sfx_chk: CheckButton
var set_haptic_chk: CheckButton
var set_music_slider: HSlider
var set_sfx_slider: HSlider
var set_reset_btn: Button
var _reset_confirm_armed := false

var guide_modal: PanelContainer
var achievements_modal: PanelContainer
var ach_list_vbox: VBoxContainer
var ach_stats_lbl: Label

var privacy_modal: PanelContainer
var exit_modal: PanelContainer
var update_modal: PanelContainer
var update_title_lbl: Label
var update_version_lbl: Label
var update_notes_lbl: Label
var update_now_btn: Button
var update_later_btn: Button
var _pending_update_url := ""
var _pending_update_force := false

var current_hud_level := 1


func _ready() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_home_screen()
	_build_levels_screen()
	_build_hud_screen()
	_build_modals()

	show_home()


func bind_managers(p_save: SaveManagerScript, p_audio: AudioManagerScript) -> void:
	save_mgr = p_save
	audio_mgr = p_audio
	_refresh_home()
	_sync_settings_ui()


func _tap_sfx() -> void:
	if audio_mgr != null:
		audio_mgr.play_sfx("ui")


# ==============================================================================
# 1. HOME SCREEN
# ==============================================================================
func _build_home_screen() -> void:
	home_panel = Control.new()
	home_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(home_panel)

	# Top floating stat bar
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.05
	top_bar.anchor_right = 0.95
	top_bar.anchor_top = 0.026
	top_bar.anchor_bottom = 0.026
	top_bar.offset_bottom = 60
	top_bar.add_theme_stylebox_override("panel", UIStylesScript.card_glass(Color(0.06, 0.09, 0.20, 0.80), Color(0.45, 0.72, 1.0, 0.25), 22, 10))
	home_panel.add_child(top_bar)

	var top_hb := HBoxContainer.new()
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_theme_constant_override("separation", 20)
	top_bar.add_child(top_hb)

	home_stars_lbl = _make_label("★ 0 / 600", 20, Color("#ffd25a"), true)
	home_trophies_lbl = _make_label("🏆 0 / 13", 20, Color("#a5f2d6"), true)
	home_hints_lbl = _make_label("💡 5 Hints", 20, Color("#73e4ff"), true)
	top_hb.add_child(home_stars_lbl)
	top_hb.add_child(home_trophies_lbl)
	top_hb.add_child(home_hints_lbl)

	# Direct Update pill on left side (symmetrical to Privacy Policy on right)
	home_update_btn = Button.new()
	var ver_str := str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	home_update_btn.text = "↻ Update (v%s)" % ver_str
	home_update_btn.anchor_left = 0.0
	home_update_btn.anchor_right = 0.0
	home_update_btn.anchor_top = 0.088
	home_update_btn.anchor_bottom = 0.088
	home_update_btn.offset_left = 18
	home_update_btn.offset_right = 205
	home_update_btn.offset_bottom = 36
	home_update_btn.add_theme_font_size_override("font_size", 14)
	UIStylesScript.apply_secondary_button(home_update_btn, Color(0.30, 0.78, 1.0, 0.42))
	home_update_btn.pressed.connect(func():
		_tap_sfx()
		update_check_requested.emit()
	)
	home_panel.add_child(home_update_btn)

	# Side Privacy Policy pill on right edge (always easily reachable!)
	var home_priv_btn := Button.new()
	home_priv_btn.text = "🔒 Privacy Policy"
	home_priv_btn.anchor_left = 1.0
	home_priv_btn.anchor_right = 1.0
	home_priv_btn.anchor_top = 0.088
	home_priv_btn.anchor_bottom = 0.088
	home_priv_btn.offset_left = -182
	home_priv_btn.offset_right = -18
	home_priv_btn.offset_bottom = 36
	home_priv_btn.add_theme_font_size_override("font_size", 14)
	UIStylesScript.apply_secondary_button(home_priv_btn, Color(0.30, 0.78, 1.0, 0.42))
	home_priv_btn.pressed.connect(func():
		_tap_sfx()
		open_privacy_dialog()
	)
	home_panel.add_child(home_priv_btn)

	# Hero Title Header
	var hero := VBoxContainer.new()
	hero.anchor_left = 0.06
	hero.anchor_right = 0.94
	hero.anchor_top = 0.13
	hero.anchor_bottom = 0.30
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_theme_constant_override("separation", 6)
	home_panel.add_child(hero)

	var tag_wrap := CenterContainer.new()
	tag_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(tag_wrap)

	var tag_panel := PanelContainer.new()
	tag_panel.add_theme_stylebox_override("panel", UIStylesScript.card_glass(Color(1.0, 0.74, 0.24, 0.18), Color(1.0, 0.78, 0.30, 0.65), 14, 0))
	tag_wrap.add_child(tag_panel)
	var tag_lbl := _make_label("10 WORLDS  •  200 3D LEVELS", 15, Color("#ffd86b"), true)
	tag_panel.add_child(tag_lbl)

	var title_main := _make_label("DESI BRAIN", 46, Color.WHITE, true)
	title_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_main.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	title_main.add_theme_constant_override("shadow_offset_y", 4)
	hero.add_child(title_main)

	var title_sub := _make_label("PUZZLE 3D", 40, Color("#42d6ff"), true)
	title_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	title_sub.add_theme_constant_override("shadow_offset_y", 4)
	hero.add_child(title_sub)

	home_world_sub = _make_label("World 1: Jaipur Courtyard", 19, Color("#cfe0ff"), false)
	home_world_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero.add_child(home_world_sub)

	# Bottom Glass Control Dock (leaves middle 3D showcase clear!)
	var dock := PanelContainer.new()
	dock.anchor_left = 0.06
	dock.anchor_right = 0.94
	dock.anchor_top = 0.68
	dock.anchor_bottom = 0.955
	dock.add_theme_stylebox_override("panel", UIStylesScript.card_glass(Color(0.055, 0.085, 0.18, 0.88), Color(0.42, 0.84, 1.0, 0.30), 28, 20))
	home_panel.add_child(dock)

	var dock_vb := VBoxContainer.new()
	dock_vb.add_theme_constant_override("separation", 14)
	dock.add_child(dock_vb)

	home_play_btn = Button.new()
	home_play_btn.text = "▶  PLAY LEVEL 1"
	home_play_btn.custom_minimum_size = Vector2(0, 74)
	home_play_btn.add_theme_font_size_override("font_size", 26)
	UIStylesScript.apply_primary_button(home_play_btn, Color("#35d6ff"))
	home_play_btn.pressed.connect(func():
		_tap_sfx()
		var lvl := save_mgr.get_current_level() if save_mgr != null else 1
		play_level_requested.emit(lvl)
	)
	dock_vb.add_child(home_play_btn)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	dock_vb.add_child(grid)

	var btn_levels := _make_menu_btn("⊞  200 LEVELS")
	btn_levels.pressed.connect(func():
		_tap_sfx()
		show_levels()
	)
	grid.add_child(btn_levels)

	var btn_guide := _make_menu_btn("?  HOW TO PLAY")
	btn_guide.pressed.connect(func():
		_tap_sfx()
		_open_modal(guide_modal)
	)
	grid.add_child(btn_guide)

	var btn_ach := _make_menu_btn("🏆  TROPHIES")
	btn_ach.pressed.connect(func():
		_tap_sfx()
		_refresh_achievements_modal()
		_open_modal(achievements_modal)
	)
	grid.add_child(btn_ach)

	var btn_set := _make_menu_btn("⚙  SETTINGS")
	btn_set.pressed.connect(func():
		_tap_sfx()
		_sync_settings_ui()
		_open_modal(settings_modal)
	)
	grid.add_child(btn_set)


func _make_menu_btn(label_txt: String) -> Button:
	var b := Button.new()
	b.text = label_txt
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 56)
	b.add_theme_font_size_override("font_size", 19)
	UIStylesScript.apply_secondary_button(b)
	return b


# ==============================================================================
# 2. 100-LEVEL WORLD SELECT SCREEN
# ==============================================================================
func _build_levels_screen() -> void:
	levels_panel = PanelContainer.new()
	levels_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	levels_panel.add_theme_stylebox_override("panel", UIStylesScript.card_glass(Color(0.04, 0.065, 0.14, 0.99), Color(0, 0, 0, 0), 0, 0))
	levels_panel.visible = false
	root.add_child(levels_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	levels_panel.add_child(vb)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vb.add_child(hdr)

	var back_btn := Button.new()
	back_btn.text = "← BACK"
	back_btn.custom_minimum_size = Vector2(115, 50)
	back_btn.add_theme_font_size_override("font_size", 18)
	UIStylesScript.apply_secondary_button(back_btn)
	back_btn.pressed.connect(func():
		_tap_sfx()
		show_home()
		home_requested.emit()
	)
	hdr.add_child(back_btn)

	var ttl := _make_label("SELECT ARENA (1–200)", 23, Color.WHITE, true)
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_child(ttl)

	levels_total_stars_lbl = _make_label("★ 0/600", 20, Color("#ffd25a"), true)
	hdr.add_child(levels_total_stars_lbl)

	# 10 World Tabs arranged cleanly in 2 rows of 5
	var tabs_grid := GridContainer.new()
	tabs_grid.columns = 5
	tabs_grid.add_theme_constant_override("h_separation", 8)
	tabs_grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(tabs_grid)

	var short_names := [
		"W1\nJaipur", "W2\nVaranasi", "W3\nKerala", "W4\nHimalaya", "W5\nCyber",
		"W6\nKonark", "W7\nAjanta", "W8\nThar", "W9\nKailash", "W10\nBrahma"
	]
	for w_idx in range(1, 11):
		var tb := Button.new()
		tb.text = short_names[w_idx - 1]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 56)
		tb.add_theme_font_size_override("font_size", 14)
		var captured_w := w_idx
		tb.pressed.connect(func():
			_tap_sfx()
			selected_world_tab = captured_w
			_refresh_levels_grid()
		)
		tabs_grid.add_child(tb)
		world_tab_buttons.append(tb)

	world_banner_lbl = _make_label("World 1: Jaipur Courtyard • 0/60 ★", 19, Color("#9fd8ff"), true)
	world_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(world_banner_lbl)

	# Scrollable 4-column grid for 20 levels of selected world
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var center_wrap := CenterContainer.new()
	center_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center_wrap)

	levels_grid = GridContainer.new()
	levels_grid.columns = 4
	levels_grid.add_theme_constant_override("h_separation", 14)
	levels_grid.add_theme_constant_override("v_separation", 14)
	center_wrap.add_child(levels_grid)


func _refresh_levels_grid() -> void:
	if save_mgr == null:
		return
	var unlocked := save_mgr.get_unlocked_level()
	levels_total_stars_lbl.text = "★ %d/600" % save_mgr.get_total_stars()

	var world_info := LevelDbScript.get_world(selected_world_tab)
	var theme := ThemePaletteScript.get_world_theme(selected_world_tab)
	var w_stars := save_mgr.get_world_stars(selected_world_tab)
	var w_cleared := save_mgr.get_world_completed_count(selected_world_tab)
	world_banner_lbl.text = "World %d: %s  •  %d/20 Cleared  •  %d/60 ★" % [
		selected_world_tab, world_info["name"], w_cleared, w_stars
	]

	for i in range(world_tab_buttons.size()):
		var btn := world_tab_buttons[i]
		if (i + 1) == selected_world_tab:
			UIStylesScript.apply_primary_button(btn, theme["accent"])
		else:
			UIStylesScript.apply_secondary_button(btn)

	for child in levels_grid.get_children():
		child.queue_free()

	var start_l := (selected_world_tab - 1) * 20 + 1
	for lvl in range(start_l, start_l + 20):
		var is_unlocked := lvl <= unlocked
		var stars := save_mgr.get_level_stars(lvl)
		var is_boss := (lvl % 10 == 0)

		var tile_btn := Button.new()
		tile_btn.custom_minimum_size = Vector2(142, 118)
		tile_btn.disabled = not is_unlocked

		var star_str := ""
		if is_unlocked:
			for s in range(3):
				star_str += "★" if s < stars else "☆"
		else:
			star_str = "🔒"

		var prefix := "👑 " if is_boss else ""
		tile_btn.text = "%s%d\n%s" % [prefix, lvl, star_str]
		tile_btn.add_theme_font_size_override("font_size", 22)

		if not is_unlocked:
			UIStylesScript.apply_secondary_button(tile_btn, Color(0.28, 0.34, 0.48, 0.30))
		elif lvl == unlocked:
			UIStylesScript.apply_gold_button(tile_btn)
		else:
			UIStylesScript.apply_secondary_button(tile_btn, theme["accent"])

		var captured_lvl := lvl
		tile_btn.pressed.connect(func():
			_tap_sfx()
			play_level_requested.emit(captured_lvl)
		)
		levels_grid.add_child(tile_btn)


# ==============================================================================
# 3. IN-GAME HUD
# ==============================================================================
func _build_hud_screen() -> void:
	hud_panel = Control.new()
	hud_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_panel.visible = false
	root.add_child(hud_panel)

	# Top glass HUD card
	var top_card := PanelContainer.new()
	top_card.anchor_left = 0.04
	top_card.anchor_right = 0.96
	top_card.anchor_top = 0.025
	top_card.anchor_bottom = 0.025
	top_card.offset_bottom = 122
	top_card.add_theme_stylebox_override("panel", UIStylesScript.card_glass(Color(0.06, 0.09, 0.20, 0.86), Color(0.45, 0.78, 1.0, 0.28), 22, 14))
	hud_panel.add_child(top_card)

	var top_vb := VBoxContainer.new()
	top_vb.add_theme_constant_override("separation", 6)
	top_card.add_child(top_vb)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	top_vb.add_child(row1)

	var menu_btn := Button.new()
	menu_btn.text = "☰"
	menu_btn.custom_minimum_size = Vector2(52, 48)
	menu_btn.add_theme_font_size_override("font_size", 22)
	UIStylesScript.apply_secondary_button(menu_btn)
	menu_btn.pressed.connect(func():
		_tap_sfx()
		show_home()
		home_requested.emit()
	)
	row1.add_child(menu_btn)

	var lvls_btn := Button.new()
	lvls_btn.text = "⊞"
	lvls_btn.custom_minimum_size = Vector2(52, 48)
	lvls_btn.add_theme_font_size_override("font_size", 22)
	UIStylesScript.apply_secondary_button(lvls_btn)
	lvls_btn.pressed.connect(func():
		_tap_sfx()
		show_levels()
	)
	row1.add_child(lvls_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 0)
	row1.add_child(title_box)

	hud_world_lbl = _make_label("WORLD 1 • JAIPUR COURTYARD", 13, Color("#88c8ff"), true)
	hud_world_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(hud_world_lbl)

	var lvl_row := HBoxContainer.new()
	lvl_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lvl_row.add_theme_constant_override("separation", 8)
	title_box.add_child(lvl_row)

	hud_level_lbl = _make_label("LEVEL 1", 23, Color.WHITE, true)
	lvl_row.add_child(hud_level_lbl)

	hud_boss_badge = _make_label("👑 BOSS", 15, Color("#ffd452"), true)
	hud_boss_badge.visible = false
	lvl_row.add_child(hud_boss_badge)

	hud_sound_btn = Button.new()
	hud_sound_btn.text = "🔊"
	hud_sound_btn.custom_minimum_size = Vector2(52, 48)
	hud_sound_btn.add_theme_font_size_override("font_size", 20)
	UIStylesScript.apply_secondary_button(hud_sound_btn)
	hud_sound_btn.pressed.connect(_toggle_quick_sound)
	row1.add_child(hud_sound_btn)

	var set_btn := Button.new()
	set_btn.text = "⚙"
	set_btn.custom_minimum_size = Vector2(52, 48)
	set_btn.add_theme_font_size_override("font_size", 22)
	UIStylesScript.apply_secondary_button(set_btn)
	set_btn.pressed.connect(func():
		_tap_sfx()
		_sync_settings_ui()
		_open_modal(settings_modal)
	)
	row1.add_child(set_btn)

	# Row 2: Live Moves, Left, Star Projection, Boss Hearts
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 20)
	top_vb.add_child(row2)

	hud_moves_lbl = _make_label("Moves: 0", 17, Color("#c7dbff"), false)
	hud_left_lbl = _make_label("Arrows: 5", 17, Color("#6be87a"), true)
	hud_stars_lbl = _make_label("★★★", 19, Color("#ffd25a"), true)
	hud_hearts_lbl = _make_label("♥♥♥♥♥", 18, Color("#ff5c8a"), true)
	hud_hearts_lbl.visible = false
	row2.add_child(hud_moves_lbl)
	row2.add_child(hud_left_lbl)
	row2.add_child(hud_stars_lbl)
	row2.add_child(hud_hearts_lbl)

	# Floating Toast Notification
	hud_toast_panel = PanelContainer.new()
	hud_toast_panel.anchor_left = 0.12
	hud_toast_panel.anchor_right = 0.88
	hud_toast_panel.anchor_top = 0.145
	hud_toast_panel.anchor_bottom = 0.145
	hud_toast_panel.offset_bottom = 44
	hud_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_toast_panel.modulate.a = 0.0
	hud_toast_panel.add_theme_stylebox_override("panel", UIStylesScript.card_glass(Color(0.08, 0.13, 0.28, 0.90), Color("#42d6ff"), 18, 8))
	hud_panel.add_child(hud_toast_panel)

	hud_toast_lbl = _make_label("Clean escape!", 17, Color.WHITE, true)
	hud_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_toast_panel.add_child(hud_toast_lbl)

	# Subtle bottom helper hint
	hud_hint_bar_lbl = _make_label("Drag space to orbit 3D  •  Tap clear arrows", 15, Color(0.75, 0.86, 1.0, 0.80), false)
	hud_hint_bar_lbl.anchor_left = 0.05
	hud_hint_bar_lbl.anchor_right = 0.95
	hud_hint_bar_lbl.anchor_top = 0.83
	hud_hint_bar_lbl.anchor_bottom = 0.86
	hud_hint_bar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_hint_bar_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_panel.add_child(hud_hint_bar_lbl)

	# Bottom Glass Action Dock
	var bot_dock := PanelContainer.new()
	bot_dock.anchor_left = 0.04
	bot_dock.anchor_right = 0.96
	bot_dock.anchor_top = 0.875
	bot_dock.anchor_bottom = 0.965
	bot_dock.add_theme_stylebox_override("panel", UIStylesScript.card_glass(Color(0.06, 0.09, 0.20, 0.88), Color(0.45, 0.78, 1.0, 0.28), 24, 16))
	hud_panel.add_child(bot_dock)

	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override("separation", 10)
	bot_dock.add_child(bot_hb)

	hud_undo_btn = Button.new()
	hud_undo_btn.text = "↩ UNDO"
	hud_undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_undo_btn.add_theme_font_size_override("font_size", 17)
	hud_undo_btn.disabled = true
	UIStylesScript.apply_secondary_button(hud_undo_btn)
	hud_undo_btn.pressed.connect(func():
		undo_requested.emit()
	)
	bot_hb.add_child(hud_undo_btn)

	hud_hint_btn = Button.new()
	hud_hint_btn.text = "💡 HINT (5)"
	hud_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_hint_btn.add_theme_font_size_override("font_size", 17)
	UIStylesScript.apply_gold_button(hud_hint_btn)
	hud_hint_btn.pressed.connect(func():
		hint_requested.emit()
	)
	bot_hb.add_child(hud_hint_btn)

	var restart_btn := Button.new()
	restart_btn.text = "↻ RESET"
	restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restart_btn.add_theme_font_size_override("font_size", 17)
	UIStylesScript.apply_secondary_button(restart_btn)
	restart_btn.pressed.connect(func():
		_tap_sfx()
		restart_requested.emit()
	)
	bot_hb.add_child(restart_btn)

	var cam_btn := Button.new()
	cam_btn.text = "⌖ VIEW"
	cam_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cam_btn.add_theme_font_size_override("font_size", 17)
	UIStylesScript.apply_secondary_button(cam_btn)
	cam_btn.pressed.connect(func():
		_tap_sfx()
		camera_reset_requested.emit()
	)
	bot_hb.add_child(cam_btn)


# ==============================================================================
# 4. MODALS (WIN, FAIL, SETTINGS, GUIDE, ACHIEVEMENTS, PRIVACY, EXIT)
# ==============================================================================
func _build_modals() -> void:
	modal_backdrop = ColorRect.new()
	modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.color = Color(0.02, 0.03, 0.08, 0.72)
	modal_backdrop.visible = false
	root.add_child(modal_backdrop)

	_build_win_modal()
	_build_fail_modal()
	_build_settings_modal()
	_build_guide_modal()
	_build_achievements_modal()
	_build_privacy_modal()
	_build_exit_modal()
	_build_update_modal()


func _make_modal_shell(height_top: float = 0.22, height_bot: float = 0.78) -> PanelContainer:
	var p := PanelContainer.new()
	p.anchor_left = 0.07
	p.anchor_right = 0.93
	p.anchor_top = height_top
	p.anchor_bottom = height_bot
	p.add_theme_stylebox_override("panel", UIStylesScript.card_glass(Color(0.07, 0.11, 0.24, 0.97), Color(0.45, 0.84, 1.0, 0.42), 28, 24))
	p.visible = false
	modal_backdrop.add_child(p)
	return p


func _build_win_modal() -> void:
	win_modal = _make_modal_shell(0.20, 0.80)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	win_modal.add_child(vb)

	win_rank_lbl = _make_label("CHANAKYA MIND!", 32, Color("#ffd452"), true)
	win_rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(win_rank_lbl)

	win_sub_lbl = _make_label("Level 1 Cleared", 20, Color("#cfe2ff"), false)
	win_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(win_sub_lbl)

	var stars_hb := HBoxContainer.new()
	stars_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_hb.add_theme_constant_override("separation", 18)
	vb.add_child(stars_hb)
	for i in range(3):
		var s := _make_label("★", 58, Color("#ffd25a"), true)
		stars_hb.add_child(s)
		win_star_labels.append(s)

	win_stats_lbl = _make_label("Moves: 5   •   Mistakes: 0   •   Best Combo: 5x", 18, Color("#b9d4ff"), false)
	win_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(win_stats_lbl)

	win_ach_lbl = _make_label("", 17, Color("#7bf28a"), true)
	win_ach_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_ach_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	win_ach_lbl.visible = false
	vb.add_child(win_ach_lbl)

	win_next_btn = Button.new()
	win_next_btn.text = "NEXT LEVEL  →"
	win_next_btn.custom_minimum_size = Vector2(0, 68)
	win_next_btn.add_theme_font_size_override("font_size", 24)
	UIStylesScript.apply_primary_button(win_next_btn, Color("#3ce68a"))
	win_next_btn.pressed.connect(func():
		_tap_sfx()
		_close_modals()
		if current_hud_level < 200:
			play_level_requested.emit(current_hud_level + 1)
		else:
			show_levels()
	)
	vb.add_child(win_next_btn)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	var replay_btn := _make_menu_btn("↻ REPLAY")
	replay_btn.pressed.connect(func():
		_tap_sfx()
		_close_modals()
		restart_requested.emit()
	)
	row.add_child(replay_btn)

	var lvls_btn := _make_menu_btn("⊞ LEVELS")
	lvls_btn.pressed.connect(func():
		_tap_sfx()
		_close_modals()
		show_levels()
	)
	row.add_child(lvls_btn)


func _build_fail_modal() -> void:
	fail_modal = _make_modal_shell(0.33, 0.67)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	fail_modal.add_child(vb)

	var ttl := _make_label("OUT OF HEARTS!", 30, Color("#ff6b8b"), true)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ttl)

	fail_reason_lbl = _make_label("All hearts lost! Tap Retry to play this level again.", 19, Color("#dbe8ff"), false)
	fail_reason_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fail_reason_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(fail_reason_lbl)

	fail_retry_btn = Button.new()
	fail_retry_btn.text = "↻  RETRY LEVEL"
	fail_retry_btn.custom_minimum_size = Vector2(0, 68)
	fail_retry_btn.add_theme_font_size_override("font_size", 22)
	UIStylesScript.apply_gold_button(fail_retry_btn)
	fail_retry_btn.pressed.connect(func():
		_tap_sfx()
		_close_modals()
		restart_requested.emit()
	)
	vb.add_child(fail_retry_btn)

	var lvls_btn := _make_menu_btn("⊞  LEVEL SELECT")
	lvls_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lvls_btn.custom_minimum_size = Vector2(0, 56)
	lvls_btn.pressed.connect(func():
		_tap_sfx()
		_close_modals()
		show_levels()
	)
	vb.add_child(lvls_btn)


func _build_settings_modal() -> void:
	settings_modal = _make_modal_shell(0.11, 0.89)
	var outer_vb := VBoxContainer.new()
	outer_vb.add_theme_constant_override("separation", 10)
	settings_modal.add_child(outer_vb)

	var ttl := _make_label("SETTINGS & AUDIO", 26, Color.WHITE, true)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer_vb.add_child(ttl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer_vb.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)

	set_music_chk = CheckButton.new()
	set_music_chk.text = "Desi Background Music"
	set_music_chk.add_theme_font_size_override("font_size", 19)
	set_music_chk.toggled.connect(func(v: bool):
		if save_mgr != null:
			save_mgr.set_setting("music_enabled", v)
			settings_changed.emit()
	)
	vb.add_child(set_music_chk)

	set_music_slider = HSlider.new()
	set_music_slider.min_value = 0.0
	set_music_slider.max_value = 1.0
	set_music_slider.step = 0.05
	set_music_slider.value_changed.connect(func(v: float):
		if save_mgr != null:
			save_mgr.set_setting("music_volume", v)
			settings_changed.emit()
	)
	vb.add_child(set_music_slider)

	set_sfx_chk = CheckButton.new()
	set_sfx_chk.text = "Sound Effects (SFX)"
	set_sfx_chk.add_theme_font_size_override("font_size", 19)
	set_sfx_chk.toggled.connect(func(v: bool):
		if save_mgr != null:
			save_mgr.set_setting("sfx_enabled", v)
			settings_changed.emit()
	)
	vb.add_child(set_sfx_chk)

	set_sfx_slider = HSlider.new()
	set_sfx_slider.min_value = 0.0
	set_sfx_slider.max_value = 1.0
	set_sfx_slider.step = 0.05
	set_sfx_slider.value_changed.connect(func(v: float):
		if save_mgr != null:
			save_mgr.set_setting("sfx_volume", v)
			settings_changed.emit()
	)
	vb.add_child(set_sfx_slider)

	set_haptic_chk = CheckButton.new()
	set_haptic_chk.text = "Haptic Vibration"
	set_haptic_chk.add_theme_font_size_override("font_size", 19)
	set_haptic_chk.toggled.connect(func(v: bool):
		if save_mgr != null:
			save_mgr.set_setting("haptics_enabled", v)
	)
	vb.add_child(set_haptic_chk)

	var ver_lbl := _make_label("Version: v%s  •  com.desibrainpuzzle.game" % str(ProjectSettings.get_setting("application/config/version", "1.0.0")), 13, Color("#8aa4d0"), false)
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ver_lbl)

	var update_btn := _make_menu_btn("⬇  CHECK FOR UPDATES")
	update_btn.pressed.connect(func():
		_tap_sfx()
		update_check_requested.emit()
	)
	vb.add_child(update_btn)

	var notify_btn := _make_menu_btn("🔔  ENABLE NOTIFICATIONS")
	notify_btn.pressed.connect(func():
		_tap_sfx()
		notification_permission_requested.emit()
	)
	vb.add_child(notify_btn)

	var priv_btn := _make_menu_btn("📜  PRIVACY POLICY & ABOUT")
	priv_btn.pressed.connect(func():
		_tap_sfx()
		_open_modal(privacy_modal)
	)
	vb.add_child(priv_btn)

	set_reset_btn = _make_menu_btn("🗑  RESET PROGRESS")
	set_reset_btn.pressed.connect(func():
		_tap_sfx()
		if not _reset_confirm_armed:
			_reset_confirm_armed = true
			set_reset_btn.text = "TAP AGAIN TO CONFIRM RESET"
		else:
			_reset_confirm_armed = false
			set_reset_btn.text = "🗑  RESET PROGRESS"
			if save_mgr != null:
				save_mgr.reset_progress()
				_refresh_home()
				_refresh_levels_grid()
			_close_modals()
			show_home()
			home_requested.emit()
	)
	vb.add_child(set_reset_btn)

	var close_btn := Button.new()
	close_btn.text = "DONE"
	close_btn.custom_minimum_size = Vector2(0, 56)
	close_btn.add_theme_font_size_override("font_size", 20)
	UIStylesScript.apply_primary_button(close_btn)
	close_btn.pressed.connect(func():
		_tap_sfx()
		_reset_confirm_armed = false
		set_reset_btn.text = "🗑  RESET PROGRESS"
		_close_modals()
	)
	outer_vb.add_child(close_btn)


func _build_guide_modal() -> void:
	guide_modal = _make_modal_shell(0.14, 0.86)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	guide_modal.add_child(vb)

	var ttl := _make_label("HOW TO PLAY", 26, Color("#42d6ff"), true)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ttl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	var items_vb := VBoxContainer.new()
	items_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items_vb.add_theme_constant_override("separation", 12)
	scroll.add_child(items_vb)

	var cards := [
		["1. Tap Clear Arrows", "Tap any 3D arrow whose path to the edge of the board is completely open. Drag the background to orbit the 3D arena!"],
		["2. Stone Pillars (Level 8+)", "Carved pillars permanently block arrows aimed through them. Route around pillars carefully."],
		["3. Golden Keys & Seals (World 2+)", "Purple LOCK arrows cannot escape until you clear the gleaming Golden Key arrow(s) on the board."],
		["4. Frost Arrows (World 3+)", "Ice-encased arrows show ICE xN. Escape other arrows to crack the frost layer by layer."],
		["5. Hearts, Retry & 3 Stars", "Every level gives you Hearts (3 standard, 4 Master, 5 Boss). If you lose all hearts from wrong taps, you must Retry the same level! Zero mistakes earns 3 Stars + bonus Hints."],
	]
	for c in cards:
		var cp := PanelContainer.new()
		cp.add_theme_stylebox_override("panel", UIStylesScript.card_glass(Color(0.10, 0.15, 0.30, 0.85), Color(0.42, 0.72, 1.0, 0.25), 14, 0))
		items_vb.add_child(cp)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		cp.add_child(cv)
		cv.add_child(_make_label(c[0], 19, Color("#ffd25a"), true))
		var desc := _make_label(c[1], 16, Color("#d4e4ff"), false)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(desc)

	var close_btn := Button.new()
	close_btn.text = "GOT IT!"
	close_btn.custom_minimum_size = Vector2(0, 58)
	close_btn.add_theme_font_size_override("font_size", 21)
	UIStylesScript.apply_primary_button(close_btn)
	close_btn.pressed.connect(func():
		_tap_sfx()
		_close_modals()
	)
	vb.add_child(close_btn)


func _build_achievements_modal() -> void:
	achievements_modal = _make_modal_shell(0.12, 0.88)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	achievements_modal.add_child(vb)

	var ttl := _make_label("TROPHIES & STATS", 26, Color("#ffd25a"), true)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ttl)

	ach_stats_lbl = _make_label("", 16, Color("#a9c8ff"), false)
	ach_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ach_stats_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	ach_list_vbox = VBoxContainer.new()
	ach_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_list_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(ach_list_vbox)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(0, 56)
	close_btn.add_theme_font_size_override("font_size", 20)
	UIStylesScript.apply_primary_button(close_btn)
	close_btn.pressed.connect(func():
		_tap_sfx()
		_close_modals()
	)
	vb.add_child(close_btn)


func _refresh_achievements_modal() -> void:
	if save_mgr == null:
		return
	for child in ach_list_vbox.get_children():
		child.queue_free()

	var stats: Dictionary = save_mgr.data.get("stats", {})
	ach_stats_lbl.text = "Arrows Escaped: %d  •  Best Combo: %dx  •  3★ Levels: %d" % [
		int(stats.get("total_arrows_escaped", 0)),
		int(stats.get("best_combo", 0)),
		int(stats.get("perfect_levels", 0)),
	]

	for def in SaveManagerScript.ACHIEVEMENTS_DEF:
		var unlocked := save_mgr.is_achievement_unlocked(def["id"])
		var card := PanelContainer.new()
		var border := Color("#ffd25a") if unlocked else Color(0.35, 0.42, 0.60, 0.25)
		var bg := Color(0.11, 0.16, 0.34, 0.92) if unlocked else Color(0.07, 0.10, 0.20, 0.60)
		card.add_theme_stylebox_override("panel", UIStylesScript.card_glass(bg, border, 14, 0))
		ach_list_vbox.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)

		var icon := _make_label(def["icon"] if unlocked else "🔒", 28, Color("#ffd25a") if unlocked else Color("#627090"), true)
		hb.add_child(icon)

		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(tv)
		tv.add_child(_make_label(def["title"], 18, Color.WHITE if unlocked else Color("#8a98b8"), true))
		var d := _make_label(def["desc"], 15, Color("#b9d4ff") if unlocked else Color("#687799"), false)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tv.add_child(d)


func _build_privacy_modal() -> void:
	privacy_modal = _make_modal_shell(0.18, 0.82)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	privacy_modal.add_child(vb)

	var ttl := _make_label("PRIVACY & ABOUT", 25, Color.WHITE, true)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ttl)

	var body := _make_label(
		"Desi Brain Puzzle 3D (v%s)\n\n" % str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
		+ "• 100% Offline Gameplay: All 200 levels across 10 worlds, music, and SFX run locally on your device.\n"
		+ "• Zero Personal Data Collection: We do not collect, sell, or share your personal information, location, or device IDs.\n"
		+ "• Local Saves Only: Your unlocked levels, stars, and audio settings are stored locally in app storage and can be cleared anytime via Reset Progress.\n"
		+ "• No Ads / No Account Required.\n\n"
		+ "Full Privacy Policy: dipakpal7408-dev.github.io/Desi-Brain-Puzzle/privacy-policy.html",
		16, Color("#d4e4ff"), false
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(body)

	var close_btn := Button.new()
	close_btn.text = "BACK TO SETTINGS"
	close_btn.custom_minimum_size = Vector2(0, 56)
	close_btn.add_theme_font_size_override("font_size", 19)
	UIStylesScript.apply_primary_button(close_btn)
	close_btn.pressed.connect(func():
		_tap_sfx()
		_open_modal(settings_modal)
	)
	vb.add_child(close_btn)


func open_privacy_dialog() -> void:
	_open_modal(privacy_modal)


func _build_update_modal() -> void:
	update_modal = _make_modal_shell(0.29, 0.71)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	update_modal.add_child(vb)

	update_title_lbl = _make_label("NEW UPDATE AVAILABLE!", 25, Color("#3ce68a"), true)
	update_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(update_title_lbl)

	update_version_lbl = _make_label("v1.0.0  →  v1.1.0", 20, Color("#ffd452"), true)
	update_version_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(update_version_lbl)

	var notes_panel := PanelContainer.new()
	notes_panel.custom_minimum_size = Vector2(0, 118)
	notes_panel.add_theme_stylebox_override("panel", UIStylesScript.card_glass(Color(0.10, 0.15, 0.30, 0.85), Color(0.42, 0.84, 1.0, 0.25), 14, 0))
	vb.add_child(notes_panel)

	update_notes_lbl = _make_label("What's new...", 16, Color("#dbe8ff"), false)
	update_notes_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	update_notes_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	notes_panel.add_child(update_notes_lbl)

	var safe_lbl := _make_label("Installs over your existing app — your levels, stars & trophies stay safe!", 14, Color("#9fe4ff"), false)
	safe_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	safe_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(safe_lbl)

	update_now_btn = Button.new()
	update_now_btn.text = "⬇  DOWNLOAD & UPDATE NOW"
	update_now_btn.custom_minimum_size = Vector2(0, 62)
	update_now_btn.add_theme_font_size_override("font_size", 20)
	UIStylesScript.apply_primary_button(update_now_btn, Color("#3ce68a"))
	update_now_btn.pressed.connect(func():
		_tap_sfx()
		update_download_requested.emit(_pending_update_url)
		if not _pending_update_force:
			_close_modals()
	)
	vb.add_child(update_now_btn)

	update_later_btn = _make_menu_btn("LATER")
	update_later_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	update_later_btn.custom_minimum_size = Vector2(0, 50)
	update_later_btn.pressed.connect(func():
		_tap_sfx()
		_close_modals()
	)
	vb.add_child(update_later_btn)


func show_update_available_modal(info: Dictionary) -> void:
	var new_ver := str(info.get("version", ""))
	var cur_ver := str(info.get("current_version", ""))
	var notes := str(info.get("notes", "Bug fixes and new content."))
	var is_play := bool(info.get("is_playstore", OS.has_feature("playstore")))
	_pending_update_url = str(info.get("update_url", info.get("apk_url", "")))
	_pending_update_force = bool(info.get("force_update", false))

	if home_update_btn != null:
		home_update_btn.text = "⬇ UPDATE v%s!" % new_ver
		UIStylesScript.apply_primary_button(home_update_btn, Color("#3ce68a"))

	update_title_lbl.text = "NEW UPDATE AVAILABLE!"
	update_version_lbl.text = "v%s  →  v%s" % [cur_ver, new_ver]
	update_notes_lbl.text = "What's New:\n" + notes
	update_now_btn.text = ("▶  UPDATE ON GOOGLE PLAY (v%s)" % new_ver) if is_play else ("⬇  DOWNLOAD & UPDATE v%s" % new_ver)
	update_later_btn.visible = not _pending_update_force
	update_later_btn.text = "LATER"
	_open_modal(update_modal)


func show_up_to_date_modal(current_version: String) -> void:
	var is_play := OS.has_feature("playstore")
	_pending_update_url = "https://play.google.com/store/apps/details?id=com.desibrainpuzzle.game" if is_play else "https://github.com/dipakpal7408-dev/Desi-Brain-Puzzle/releases/latest/download/DesiBrainPuzzle.apk"
	_pending_update_force = false
	update_title_lbl.text = "YOU'RE UP TO DATE!"
	update_version_lbl.text = "Installed: v%s" % current_version
	update_notes_lbl.text = "You already have the latest version of Desi Brain Puzzle 3D with all 200 levels, realistic 3D shadows, and Desi-fusion music."
	update_now_btn.text = "★  VIEW ON GOOGLE PLAY" if is_play else "⬇  RE-DOWNLOAD APK"
	update_later_btn.visible = true
	update_later_btn.text = "OK, CLOSE"
	_open_modal(update_modal)


func show_web_update_modal(current_version: String, store_url: String) -> void:
	var is_play := OS.has_feature("playstore")
	_pending_update_url = store_url
	_pending_update_force = false
	update_title_lbl.text = "LIVE WEB VERSION"
	update_version_lbl.text = "Active Build: v%s" % current_version
	update_notes_lbl.text = "The browser version automatically loads the latest update every time you open the link."
	update_now_btn.text = "▶  OPEN GOOGLE PLAY" if is_play else "⬇  DOWNLOAD ANDROID APK"
	update_later_btn.visible = true
	update_later_btn.text = "CLOSE"
	_open_modal(update_modal)


func _build_exit_modal() -> void:
	exit_modal = _make_modal_shell(0.34, 0.66)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	exit_modal.add_child(vb)

	var ttl := _make_label("EXIT GAME?", 26, Color.WHITE, true)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ttl)

	var sub := _make_label("Your progress and stars are saved automatically.", 18, Color("#c7dbff"), false)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	var stay_btn := _make_menu_btn("STAY")
	UIStylesScript.apply_primary_button(stay_btn)
	stay_btn.pressed.connect(func():
		_tap_sfx()
		_close_modals()
	)
	row.add_child(stay_btn)

	var quit_btn := _make_menu_btn("EXIT")
	quit_btn.pressed.connect(func():
		get_tree().quit()
	)
	row.add_child(quit_btn)


# ==============================================================================
# STATE SWITCHING & LIVE UPDATES
# ==============================================================================
func show_home() -> void:
	_close_modals()
	home_panel.visible = true
	levels_panel.visible = false
	hud_panel.visible = false
	_refresh_home()


func show_levels() -> void:
	_close_modals()
	if save_mgr != null:
		selected_world_tab = ((save_mgr.get_current_level() - 1) / 20) + 1
	home_panel.visible = false
	levels_panel.visible = true
	hud_panel.visible = false
	_refresh_levels_grid()


func show_hud() -> void:
	_close_modals()
	if _toast_tween != null and _toast_tween.is_running():
		_toast_tween.kill()
	hud_toast_panel.modulate.a = 0.0
	home_panel.visible = false
	levels_panel.visible = false
	hud_panel.visible = true
	_sync_sound_button()


func _refresh_home() -> void:
	if save_mgr == null:
		return
	var cur := save_mgr.get_current_level()
	var w_id := ((cur - 1) / 20) + 1
	var w_info := LevelDbScript.get_world(w_id)
	var unlocked_achs := 0
	for def in SaveManagerScript.ACHIEVEMENTS_DEF:
		if save_mgr.is_achievement_unlocked(def["id"]):
			unlocked_achs += 1

	home_stars_lbl.text = "★ %d / 600" % save_mgr.get_total_stars()
	home_trophies_lbl.text = "🏆 %d / %d" % [unlocked_achs, SaveManagerScript.ACHIEVEMENTS_DEF.size()]
	home_hints_lbl.text = "💡 %d Hints" % save_mgr.get_hints_left()
	home_play_btn.text = "▶  PLAY LEVEL %d" % cur
	home_world_sub.text = "World %d: %s (%s)" % [w_id, w_info["name"], w_info["subtitle"]]


func _sync_settings_ui() -> void:
	if save_mgr == null:
		return
	set_music_chk.set_pressed_no_signal(bool(save_mgr.get_setting("music_enabled", true)))
	set_sfx_chk.set_pressed_no_signal(bool(save_mgr.get_setting("sfx_enabled", true)))
	set_haptic_chk.set_pressed_no_signal(bool(save_mgr.get_setting("haptics_enabled", true)))
	set_music_slider.set_value_no_signal(float(save_mgr.get_setting("music_volume", 0.70)))
	set_sfx_slider.set_value_no_signal(float(save_mgr.get_setting("sfx_volume", 0.85)))
	_sync_sound_button()


func _sync_sound_button() -> void:
	if save_mgr == null:
		return
	var m_on := bool(save_mgr.get_setting("music_enabled", true))
	var s_on := bool(save_mgr.get_setting("sfx_enabled", true))
	hud_sound_btn.text = "🔊" if (m_on or s_on) else "🔇"


func _toggle_quick_sound() -> void:
	if save_mgr == null:
		return
	var currently_on := bool(save_mgr.get_setting("music_enabled", true)) or bool(save_mgr.get_setting("sfx_enabled", true))
	var next := not currently_on
	save_mgr.set_setting("music_enabled", next)
	save_mgr.set_setting("sfx_enabled", next)
	_sync_sound_button()
	settings_changed.emit()


func update_hud_state(info: Dictionary) -> void:
	current_hud_level = int(info.get("level", 1))
	var world_id := int(info.get("world", 1))
	var world_name := String(info.get("world_name", ""))
	var is_boss := bool(info.get("is_boss", false))
	var lvl_title := String(info.get("title", ""))

	hud_world_lbl.text = "WORLD %d • %s • %s" % [world_id, world_name.to_upper(), lvl_title.to_upper()]
	hud_level_lbl.text = "LEVEL %d" % current_hud_level
	hud_boss_badge.visible = is_boss

	hud_moves_lbl.text = "Moves: %d" % int(info.get("moves", 0))
	hud_left_lbl.text = "Arrows: %d/%d" % [int(info.get("arrows_left", 0)), int(info.get("total_arrows", 0))]

	var proj := int(info.get("stars_proj", 3))
	var s_txt := ""
	for i in range(3):
		s_txt += "★" if i < proj else "☆"
	hud_stars_lbl.text = s_txt

	hud_hearts_lbl.visible = true
	var hl := int(info.get("hearts_left", 3))
	var mh := int(info.get("max_hearts", 3))
	var ht := ""
	for i in range(mh):
		ht += "♥" if i < hl else "♡"
	hud_hearts_lbl.text = ht
	hud_hearts_lbl.add_theme_color_override("font_color", Color("#ff2e4c") if hl <= 1 else Color("#ff5c8a"))

	hud_undo_btn.disabled = not bool(info.get("can_undo", false))
	if save_mgr != null:
		hud_hint_btn.text = "💡 HINT (%d)" % save_mgr.get_hints_left()


func show_toast(msg: String, is_positive: bool = true) -> void:
	if msg == "":
		return
	hud_toast_lbl.text = msg
	var border := Color("#42d6ff") if is_positive else Color("#ff5c7c")
	hud_toast_panel.add_theme_stylebox_override("panel", UIStylesScript.card_glass(Color(0.07, 0.11, 0.24, 0.94), border, 18, 10))
	if _toast_tween != null and _toast_tween.is_running():
		_toast_tween.kill()
	hud_toast_panel.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(hud_toast_panel, "modulate:a", 0.0, 0.35)


func show_win_modal(result: Dictionary) -> void:
	var lvl := int(result.get("level", 1))
	var stars := int(result.get("stars", 3))
	var moves := int(result.get("moves", 0))
	var mistakes := int(result.get("mistakes", 0))
	var combo := int(result.get("max_combo", 0))
	var achs: Array = result.get("achievements", [])

	if lvl == 200:
		win_rank_lbl.text = "🔱 200/200 SINGULARITY! 🔱"
		win_next_btn.text = "ALL 200 LEVELS MASTERED!"
	elif lvl == 100:
		win_rank_lbl.text = "🏆 100/100 LEGEND! MASTER MODE UNLOCKED!"
		win_next_btn.text = "ENTER MASTER MODE (101)  →"
	else:
		if stars == 3:
			win_rank_lbl.text = "CHANAKYA MIND!"
		elif stars == 2:
			win_rank_lbl.text = "SHARP SOLVER!"
		else:
			win_rank_lbl.text = "LEVEL CLEARED!"
		win_next_btn.text = "NEXT LEVEL (%d)  →" % (lvl + 1)

	win_sub_lbl.text = "Level %d Complete" % lvl
	win_stats_lbl.text = "Moves: %d   •   Mistakes: %d   •   Best Combo: %dx" % [moves, mistakes, combo]

	if not achs.is_empty():
		var names: Array[String] = []
		for aid in achs:
			for def in SaveManagerScript.ACHIEVEMENTS_DEF:
				if def["id"] == aid:
					names.append(def["title"])
		win_ach_lbl.text = "🏆 Trophy Unlocked: " + ", ".join(names)
		win_ach_lbl.visible = true
	else:
		win_ach_lbl.visible = false

	for s in win_star_labels:
		s.modulate.a = 0.20
		s.text = "☆"

	_open_modal(win_modal)

	# Sequential star pop animation
	for i in range(stars):
		var star_lbl := win_star_labels[i]
		get_tree().create_timer(0.22 + i * 0.24).timeout.connect(func():
			if is_instance_valid(star_lbl) and win_modal.visible:
				star_lbl.text = "★"
				star_lbl.modulate.a = 1.0
				star_lbl.pivot_offset = star_lbl.size * 0.5
				star_lbl.scale = Vector2(1.6, 1.6)
				var tw := star_lbl.create_tween()
				tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(star_lbl, "scale", Vector2.ONE, 0.25)
				if audio_mgr != null:
					audio_mgr.play_sfx("star", 1.0 + i * 0.14)
		)


func show_fail_modal(reason: String) -> void:
	fail_reason_lbl.text = reason
	if fail_retry_btn != null:
		fail_retry_btn.text = "↻  RETRY LEVEL %d" % current_hud_level
	_open_modal(fail_modal)


func _open_modal(target: PanelContainer) -> void:
	modal_backdrop.visible = true
	for child in modal_backdrop.get_children():
		if child is Control:
			child.visible = (child == target)
	UIStylesScript.pop_in(target)


func _close_modals() -> void:
	modal_backdrop.visible = false
	for child in modal_backdrop.get_children():
		if child is Control:
			child.visible = false


func handle_back_button() -> void:
	if modal_backdrop.visible:
		if privacy_modal.visible:
			_open_modal(settings_modal)
		elif exit_modal.visible:
			_close_modals()
		elif update_modal.visible:
			if not _pending_update_force:
				_close_modals()
		elif not win_modal.visible and not fail_modal.visible:
			_close_modals()
		return

	if hud_panel.visible:
		show_home()
		home_requested.emit()
		return

	if levels_panel.visible:
		show_home()
		home_requested.emit()
		return

	if home_panel.visible:
		_open_modal(exit_modal)


func _make_label(txt: String, sz: int, col: Color, bold: bool) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	if bold:
		l.add_theme_constant_override("outline_size", 1)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.25))
	return l
