extends SceneTree

const SaveManagerScript = preload("res://scripts/core/save_manager.gd")
const AudioManagerScript = preload("res://scripts/core/audio_manager.gd")
const BoardSceneScript = preload("res://scripts/game/board_scene_3d.gd")
const LevelDbScript = preload("res://scripts/levels/level_data.gd")
const MainScene = preload("res://scenes/main.tscn")

var failures := 0
var _failed_signal_count := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("[FAIL] ", msg)


func _on_board_failed(_reason: String) -> void:
	_failed_signal_count += 1


func _initialize() -> void:
	print("=== Desi Brain Puzzle 3D Automated Test Suite (200 Levels + Hearts Retry) ===")

	# 1. Verify Main Scene boots cleanly and completes loading screen without errors
	var main_node = MainScene.instantiate()
	root.add_child(main_node)
	for i in range(90):
		await process_frame
		if main_node.ui != null and main_node.loading_layer == null:
			break
	_assert(main_node != null, "Main scene failed to instantiate")
	_assert(main_node.loading_layer == null, "Loading screen did not close cleanly")
	_assert(ResourceLoader.exists("res://assets/ui/loading_showcase.png"), "Loading showcase image missing")
	_assert(ResourceLoader.exists("res://assets/ui/boot_splash.png"), "Boot splash image missing")
	_assert(main_node.save_mgr != null, "SaveManager not initialized")
	_assert(main_node.audio_mgr != null, "AudioManager not initialized")
	_assert(main_node.board_3d != null, "BoardScene3D not initialized")
	_assert(main_node.ui != null, "MainUI not initialized")
	if main_node.board_3d == null or main_node.audio_mgr == null:
		printerr("=== FATAL: Core nodes missing, aborting test run ===")
		quit(1)
		return

	# 2. Verify AudioManager loaded all 4 music loops and 10 SFX
	var am: AudioManagerScript = main_node.audio_mgr
	_assert(am.music_streams.size() == 4, "Expected 4 music tracks, got %d" % am.music_streams.size())
	_assert(am.sfx_streams.size() == 10, "Expected 10 SFX streams, got %d" % am.sfx_streams.size())
	for k in am.music_streams.keys():
		var st = am.music_streams[k]
		if st is AudioStreamWAV:
			_assert(st.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Music '%s' loop_mode not FORWARD" % k)
			_assert(st.loop_end > 0, "Music '%s' loop_end invalid" % k)

	# 3. Verify all 200 levels in BoardScene3D!
	var board: BoardSceneScript = main_node.board_3d
	board.save_mgr = null
	board.audio_mgr = null

	_assert(LevelDbScript.TOTAL_LEVELS == 200, "Expected 200 levels, got %d" % LevelDbScript.TOTAL_LEVELS)

	var passed_levels := 0
	for lvl in range(1, LevelDbScript.TOTAL_LEVELS + 1):
		board.start_level(lvl)
		var initial_count := board.arrows.size()
		_assert(initial_count >= 5, "Level %d has too few arrows: %d" % [lvl, initial_count])

		var safety := 0
		while not board.arrows.is_empty() and safety < 250:
			safety += 1
			var chosen = null
			for p in board.arrows:
				if board.can_arrow_escape(p)["ok"]:
					chosen = p
					if p.kind == "key":
						break
			if chosen == null:
				break
			var ok := board.attempt_select_arrow(chosen)
			_assert(ok, "Level %d attempt_select_arrow returned false for valid move" % lvl)

		var cleared := board.arrows.is_empty() and board.level_finished
		_assert(cleared, "Level %d was NOT solvable inside BoardScene3D! Remaining: %d" % [lvl, board.arrows.size()])
		_assert(board.calculate_projected_stars() == 3, "Level %d did not compute 3 stars on clean solve" % lvl)
		if cleared:
			passed_levels += 1

	# 4. Verify Undo, Hint, and Heart Depletion -> Fail/Retry Flow on Normal Level 25 (3 Hearts)
	board.level_failed.connect(_on_board_failed)
	board.start_level(25)
	_assert(board.max_hearts == 3 and board.hearts_left == 3, "Normal level 25 should start with 3 hearts")

	var start_arrows := board.arrows.size()
	_assert(board.show_hint(), "Hint should find a movable arrow on Level 25")
	var valid_piece = null
	for p in board.arrows:
		if board.can_arrow_escape(p)["ok"]:
			valid_piece = p
			break
	_assert(valid_piece != null, "Expected at least 1 movable arrow on Level 25")
	if valid_piece != null:
		board.attempt_select_arrow(valid_piece)
		_assert(board.arrows.size() == start_arrows - 1, "Arrow count should decrease by 1 after escape")
		_assert(board.undo_last_move(), "undo_last_move should succeed")
		_assert(board.arrows.size() == start_arrows, "Arrow count should restore after undo")

	var blocked_piece = null
	for p in board.arrows:
		if not board.can_arrow_escape(p)["ok"]:
			blocked_piece = p
			break
	_assert(blocked_piece != null, "Expected at least 1 blocked arrow on Level 25")
	if blocked_piece != null:
		# 3 wrong taps -> 0 hearts -> level_failed emitted + gameplay locked until retry
		_assert(not board.attempt_select_arrow(blocked_piece), "Wrong tap 1 returns false")
		_assert(board.hearts_left == 2 and board.gameplay_active, "After 1 mistake: 2 hearts left")
		_assert(not board.attempt_select_arrow(blocked_piece), "Wrong tap 2 returns false")
		_assert(board.hearts_left == 1 and board.gameplay_active, "After 2 mistakes: 1 heart left")
		_assert(not board.attempt_select_arrow(blocked_piece), "Wrong tap 3 returns false")
		_assert(board.hearts_left == 0 and board.level_finished and not board.gameplay_active, "0 hearts must end level and lock gameplay")
		_assert(_failed_signal_count == 1, "level_failed signal must emit when hearts hit 0")

		# Verify Retry restarts the exact same level 25 cleanly!
		board.restart_level()
		_assert(board.current_level == 25, "Retry must stay on Level 25")
		_assert(board.hearts_left == 3 and board.gameplay_active and not board.level_finished, "Retry must restore hearts and gameplay")

	# 5. Verify Master Level 125 (4 Hearts) & Final Boss Level 200 (5 Hearts)
	board.start_level(125)
	_assert(board.max_hearts == 4 and board.hearts_left == 4, "Master level 125 should start with 4 hearts")
	_assert(board.board_size == 8, "Level 125 should be 8x8")
	board.start_level(200)
	_assert(board.max_hearts == 5 and board.hearts_left == 5 and board.is_boss, "Boss level 200 should start with 5 hearts")
	_assert(board.board_size == 9, "Level 200 should be 9x9")

	# 6. Verify UpdateChecker version comparator & manifest parsing
	var uc = main_node.update_checker
	_assert(uc != null, "UpdateChecker not initialized on Main")
	_assert(uc.compare_versions("1.2.0", "1.1.0") == 1, "1.2.0 must be newer than 1.1.0")
	_assert(uc.compare_versions("1.1.0", "1.1.0") == 0, "1.1.0 must equal 1.1.0")
	_assert(uc.compare_versions("1.0.9", "1.1.0") == -1, "1.0.9 must be older than 1.1.0")
	var sample_manifest := '{"version":"9.9.9","play_store_url":"https://play.google.com/store/apps/details?id=com.desibrainpuzzle.game","apk_url":"https://github.com/dipakpal7408-dev/Desi-Brain-Puzzle/releases/latest/download/DesiBrainPuzzle.apk","notes":"New Boss Pack","force_update":false}'.to_utf8_buffer()
	var parsed_up: Dictionary = uc.process_manifest_bytes(sample_manifest)
	_assert(bool(parsed_up.get("has_update", false)), "UpdateChecker must detect newer manifest 9.9.9")
	var parsed_play: Dictionary = uc.process_manifest_bytes(sample_manifest, true)
	_assert(str(parsed_play.get("update_url", "")).begins_with("https://play.google.com/"), "Play Store build must route updates ONLY to Google Play URL")
	main_node.ui.show_update_available_modal(parsed_up)
	_assert(main_node.ui.update_modal.visible, "Update modal must open when newer version detected")
	main_node.ui._close_modals()

	main_node.queue_free()
	await process_frame

	print("Levels verified inside Godot BoardScene3D: %d / %d" % [passed_levels, LevelDbScript.TOTAL_LEVELS])
	if failures == 0:
		print("=== ALL TESTS PASSED (0 failures) ===")
		quit(0)
	else:
		printerr("=== TESTS FAILED: %d failure(s) ===" % failures)
		quit(1)
