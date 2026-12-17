extends Node3D

const SaveManagerScript = preload("res://scripts/core/save_manager.gd")
const AudioManagerScript = preload("res://scripts/core/audio_manager.gd")
const BoardSceneScript = preload("res://scripts/game/board_scene_3d.gd")
const MainUIScript = preload("res://scripts/ui/main_ui.gd")

var save_mgr: SaveManagerScript
var audio_mgr: AudioManagerScript
var board_3d: BoardSceneScript
var ui: MainUIScript


func _ready() -> void:
	save_mgr = SaveManagerScript.new()
	add_child(save_mgr)

	audio_mgr = AudioManagerScript.new()
	add_child(audio_mgr)
	_apply_audio_settings()

	board_3d = BoardSceneScript.new()
	board_3d.bind_managers(save_mgr, audio_mgr)
	add_child(board_3d)

	ui = MainUIScript.new()
	add_child(ui)
	ui.bind_managers(save_mgr, audio_mgr)

	_connect_signals()
	board_3d.load_showcase()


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
