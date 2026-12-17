extends SceneTree

const SaveManagerScript = preload("res://scripts/core/save_manager.gd")
const AudioManagerScript = preload("res://scripts/core/audio_manager.gd")
const BoardSceneScript = preload("res://scripts/game/board_scene_3d.gd")
const LevelDbScript = preload("res://scripts/levels/level_data.gd")
const MainScene = preload("res://scenes/main.tscn")

var failures := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("[FAIL] ", msg)


func _initialize() -> void:
	print("=== Desi Brain Puzzle 3D Automated Test Suite ===")

	# 1. Verify Main Scene boots cleanly without errors
	var main_node = MainScene.instantiate()
	root.add_child(main_node)
	await process_frame
	await process_frame
	_assert(main_node != null, "Main scene failed to instantiate")
	_assert(main_node.save_mgr != null, "SaveManager not initialized")
	_assert(main_node.audio_mgr != null, "AudioManager not initialized")
	_assert(main_node.board_3d != null, "BoardScene3D not initialized")
	_assert(main_node.ui != null, "MainUI not initialized")
	if main_node.board_3d == null or main_node.audio_mgr == null:
		printerr("=== FATAL: Core nodes missing, aborting test run ===")
		quit(1)
		return

	# 2. Verify AudioManager loaded all 3 music loops and 10 SFX
	var am: AudioManagerScript = main_node.audio_mgr
	_assert(am.music_streams.size() == 3, "Expected 3 music tracks, got %d" % am.music_streams.size())
	_assert(am.sfx_streams.size() == 10, "Expected 10 SFX streams, got %d" % am.sfx_streams.size())
	for k in am.music_streams.keys():
		var st = am.music_streams[k]
		if st is AudioStreamWAV:
			_assert(st.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Music '%s' loop_mode not FORWARD" % k)
			_assert(st.loop_end > 0, "Music '%s' loop_end invalid" % k)

	# 3. Verify all 100 levels in BoardScene3D!
	var board: BoardSceneScript = main_node.board_3d
	# Detach save_mgr during exhaustive test so user save_data.json isn't polluted
	board.save_mgr = null
	board.audio_mgr = null

	var passed_levels := 0
	for lvl in range(1, LevelDbScript.TOTAL_LEVELS + 1):
		board.start_level(lvl)
		var initial_count := board.arrows.size()
		_assert(initial_count >= 5, "Level %d has too few arrows: %d" % [lvl, initial_count])

		var safety := 0
		while not board.arrows.is_empty() and safety < 200:
			safety += 1
			var chosen = null
			# Prefer key arrows first when clear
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

	# 4. Verify Undo, Hint, and Blocked Feedback on Level 25 (has Key + Locked + Pillars)
	board.start_level(25)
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

	# Verify blocked arrow triggers mistake counter
	var blocked_piece = null
	for p in board.arrows:
		if not board.can_arrow_escape(p)["ok"]:
			blocked_piece = p
			break
	if blocked_piece != null:
		var prev_mistakes := board.mistakes
		var res := board.attempt_select_arrow(blocked_piece)
		_assert(not res, "Blocked arrow must return false")
		_assert(board.mistakes == prev_mistakes + 1, "Blocked arrow must increment mistakes")

	# Clean up
	main_node.queue_free()
	await process_frame

	print("Levels verified inside Godot BoardScene3D: %d / %d" % [passed_levels, LevelDbScript.TOTAL_LEVELS])
	if failures == 0:
		print("=== ALL TESTS PASSED (0 failures) ===")
		quit(0)
	else:
		printerr("=== TESTS FAILED: %d failure(s) ===" % failures)
		quit(1)
