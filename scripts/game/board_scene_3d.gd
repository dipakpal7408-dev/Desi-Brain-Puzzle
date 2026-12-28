extends Node3D
class_name BoardScene3D

const ArrowPieceScript = preload("res://scripts/game/arrow_piece.gd")
const StonePillarScript = preload("res://scripts/game/stone_pillar.gd")
const ThemePaletteScript = preload("res://scripts/game/theme_palette.gd")
const LevelDbScript = preload("res://scripts/levels/level_data.gd")
const SaveManagerScript = preload("res://scripts/core/save_manager.gd")
const AudioManagerScript = preload("res://scripts/core/audio_manager.gd")

signal state_changed(info: Dictionary)
signal level_won(result: Dictionary)
signal level_failed(reason: String)
signal arrow_feedback(msg: String, is_positive: bool)
signal achievement_unlocked(ach_id: String)

const CELL_SIZE := 1.24
const BOSS_MAX_HEARTS := 5

var audio_mgr: AudioManagerScript
var save_mgr: SaveManagerScript

var world_env: WorldEnvironment
var env_res: Environment
var sky_mat: ProceduralSkyMaterial
var key_light: DirectionalLight3D
var rim_light: DirectionalLight3D
var stage_floor: MeshInstance3D
var stage_floor_mat: StandardMaterial3D
var cam_pivot: Node3D
var camera: Camera3D

var backdrop_root: Node3D
var mandala_ring_outer: MeshInstance3D
var mandala_ring_inner: MeshInstance3D
var ambient_motes: CPUParticles3D

var board_root: Node3D
var hint_beam_node: MeshInstance3D

var showcase_mode := true
var gameplay_active := false
var level_finished := false

var current_level := 1
var current_world := 1
var board_size := 4
var is_boss := false
var level_title := ""
var level_hint_text := ""
var current_palette: Dictionary = {}

var arrows: Array = []
var pillars: Array = []
var pillar_cells: Dictionary = {}
var total_arrows := 0
var moves := 0
var mistakes := 0
var max_hearts := 3
var hearts_left := 3
var combo := 0
var max_combo := 0
var undo_stack: Array = []

# Orbit / Touch Camera state
var cam_yaw_deg := 0.0
var cam_pitch_deg := -47.0
var cam_zoom := 1.0
var _pointer_down := false
var _pointer_start := Vector2.ZERO
var _pointer_last := Vector2.ZERO
var _pointer_drag_dist := 0.0
var _active_touch_points: Dictionary = {}
var _last_pinch_dist := 0.0


func _ready() -> void:
	_build_world()
	load_showcase()


func bind_managers(p_save: SaveManagerScript, p_audio: AudioManagerScript) -> void:
	save_mgr = p_save
	audio_mgr = p_audio


func _build_world() -> void:
	world_env = WorldEnvironment.new()
	env_res = Environment.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#070d1e")
	sky_mat.sky_horizon_color = Color("#16284f")
	sky_mat.ground_bottom_color = Color("#050914")
	sky_mat.ground_horizon_color = Color("#101d3b")
	sky_mat.sky_energy_multiplier = 0.55

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env_res.background_mode = Environment.BG_SKY
	env_res.sky = sky
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_res.ambient_light_color = Color("#a9c4ff")
	env_res.ambient_light_energy = 0.46
	env_res.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_res.tonemap_exposure = 1.04
	env_res.fog_enabled = true
	env_res.fog_light_color = Color("#080f22")
	env_res.fog_density = 0.016
	world_env.environment = env_res
	add_child(world_env)

	key_light = DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-48, -36, 0)
	key_light.light_energy = 1.55
	key_light.shadow_enabled = true
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key_light.directional_shadow_max_distance = 26.0
	key_light.shadow_bias = 0.015
	key_light.shadow_normal_bias = 0.35
	key_light.shadow_blur = 1.4
	add_child(key_light)

	rim_light = DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-24, 144, 0)
	rim_light.light_energy = 0.48
	rim_light.shadow_enabled = false
	add_child(rim_light)

	# Grounded stage floor below floating arena to catch board shadow smoothly
	stage_floor = MeshInstance3D.new()
	var sfm := CylinderMesh.new()
	sfm.top_radius = 42.0
	sfm.bottom_radius = 44.0
	sfm.height = 0.20
	sfm.radial_segments = 48
	stage_floor.mesh = sfm
	stage_floor_mat = StandardMaterial3D.new()
	stage_floor_mat.albedo_color = Color("#0c1428")
	stage_floor_mat.roughness = 0.55
	stage_floor_mat.metallic = 0.18
	stage_floor.material_override = stage_floor_mat
	stage_floor.position = Vector3(0, -1.05, 0)
	stage_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stage_floor)

	cam_pivot = Node3D.new()
	add_child(cam_pivot)

	camera = Camera3D.new()
	camera.fov = 44.0
	camera.current = true
	cam_pivot.add_child(camera)

	backdrop_root = Node3D.new()
	add_child(backdrop_root)
	_build_mandala_backdrop()

	board_root = Node3D.new()
	add_child(board_root)

	_apply_camera_transform()


func _build_mandala_backdrop() -> void:
	mandala_ring_outer = MeshInstance3D.new()
	var tm1 := TorusMesh.new()
	tm1.inner_radius = 6.2
	tm1.outer_radius = 6.38
	tm1.rings = 48
	tm1.ring_segments = 8
	mandala_ring_outer.mesh = tm1
	mandala_ring_outer.position = Vector3(0, -0.78, 0)
	backdrop_root.add_child(mandala_ring_outer)

	mandala_ring_inner = MeshInstance3D.new()
	var tm2 := TorusMesh.new()
	tm2.inner_radius = 5.15
	tm2.outer_radius = 5.26
	tm2.rings = 8  # Octagonal Desi rangoli ring!
	tm2.ring_segments = 6
	mandala_ring_inner.mesh = tm2
	mandala_ring_inner.position = Vector3(0, -0.72, 0)
	backdrop_root.add_child(mandala_ring_inner)

	ambient_motes = CPUParticles3D.new()
	ambient_motes.amount = 28
	ambient_motes.lifetime = 5.5
	ambient_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ambient_motes.emission_box_extents = Vector3(7.0, 1.5, 7.0)
	ambient_motes.direction = Vector3(0, 1, 0)
	ambient_motes.spread = 25.0
	ambient_motes.initial_velocity_min = 0.25
	ambient_motes.initial_velocity_max = 0.65
	ambient_motes.gravity = Vector3.ZERO
	ambient_motes.position = Vector3(0, -0.5, 0)

	var dot_mesh := SphereMesh.new()
	dot_mesh.radius = 0.045
	dot_mesh.height = 0.09
	var dot_mat := StandardMaterial3D.new()
	dot_mat.albedo_color = Color(1.0, 0.9, 0.6, 0.55)
	dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot_mat.emission_enabled = true
	dot_mat.emission = Color("#ffd070")
	dot_mat.emission_energy_multiplier = 0.9
	dot_mesh.material = dot_mat
	ambient_motes.mesh = dot_mesh
	backdrop_root.add_child(ambient_motes)


func _process(delta: float) -> void:
	if mandala_ring_outer != null:
		mandala_ring_outer.rotation.y += delta * 0.14
	if mandala_ring_inner != null:
		mandala_ring_inner.rotation.y -= delta * 0.21
	if showcase_mode:
		cam_yaw_deg = fmod(cam_yaw_deg + delta * 14.0, 360.0)
		_apply_camera_transform()


func load_showcase() -> void:
	showcase_mode = true
	gameplay_active = false
	level_finished = false
	var target_lvl := 1
	var target_world := 1
	if save_mgr != null:
		target_lvl = save_mgr.get_current_level()
	var lvl_data := LevelDbScript.get_level(target_lvl)
	target_world = int(lvl_data.get("w", 1))
	_load_level_internal(target_lvl, true)
	cam_pitch_deg = -42.0
	cam_zoom = 1.24
	if cam_pivot != null:
		cam_pivot.position = Vector3(0.0, -0.45, 0.0)
	_apply_camera_transform()
	if audio_mgr != null:
		var world_info := LevelDbScript.get_world(target_world)
		audio_mgr.play_music(String(world_info.get("music", "heritage")))


func start_level(level_num: int) -> void:
	showcase_mode = false
	gameplay_active = true
	level_finished = false
	cam_yaw_deg = 0.0
	cam_pitch_deg = -48.0
	cam_zoom = 1.0
	if cam_pivot != null:
		cam_pivot.position = Vector3.ZERO
	_load_level_internal(level_num, false)
	_apply_camera_transform()
	if save_mgr != null:
		save_mgr.set_current_level(level_num)
	if audio_mgr != null:
		var world_info := LevelDbScript.get_world(current_world)
		audio_mgr.play_music(String(world_info.get("music", "heritage")))


func restart_level() -> void:
	start_level(current_level)


func reset_camera() -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float):
		cam_yaw_deg = v
		_apply_camera_transform()
	, cam_yaw_deg, 0.0, 0.35)
	tw.tween_method(func(v: float):
		cam_pitch_deg = v
		_apply_camera_transform()
	, cam_pitch_deg, -48.0, 0.35)
	tw.tween_method(func(v: float):
		cam_zoom = v
		_apply_camera_transform()
	, cam_zoom, 1.0, 0.35)


func _load_level_internal(level_num: int, is_showcase: bool) -> void:
	_clear_board()
	var lvl_data := LevelDbScript.get_level(level_num)
	current_level = int(lvl_data["l"])
	current_world = int(lvl_data["w"])
	board_size = int(lvl_data["s"])
	is_boss = bool(lvl_data["b"])
	level_title = String(lvl_data["t"])
	level_hint_text = String(lvl_data["h"])
	current_palette = ThemePaletteScript.get_world_theme(current_world)

	moves = 0
	mistakes = 0
	max_hearts = _max_hearts_for_level(current_level, is_boss)
	hearts_left = max_hearts
	combo = 0
	max_combo = 0
	undo_stack.clear()

	_apply_world_atmosphere()
	_build_board_arena()

	# Spawn Stone Pillars
	var raw_pillars: Array = lvl_data.get("p", [])
	for pt in raw_pillars:
		var cell := Vector2i(int(pt[0]), int(pt[1]))
		pillar_cells[cell] = true
		var pillar := StonePillarScript.new()
		board_root.add_child(pillar)
		pillar.setup(
			cell,
			_cell_to_world(cell) + Vector3(0, 0.03, 0),
			current_palette["pillar"],
			current_palette["pillar_band"]
		)
		pillars.append(pillar)

	# Spawn 3D Arrows
	var raw_arrows: Array = lvl_data.get("a", [])
	total_arrows = raw_arrows.size()
	var arrow_colors: Array = current_palette["arrow_colors"]
	for item in raw_arrows:
		var cell := Vector2i(int(item[0]), int(item[1]))
		var dir := Vector2i(int(item[2]), int(item[3]))
		var kind_str := LevelDbScript.kind_from_code(int(item[4]))
		var ice_val := int(item[5])
		var c_idx := int(item[6])
		var col: Color = arrow_colors[c_idx % arrow_colors.size()]

		var piece := ArrowPieceScript.new()
		board_root.add_child(piece)
		piece.setup(cell, dir, _cell_to_world(cell) + Vector3(0, 0.06, 0), col, kind_str, ice_val, c_idx)
		arrows.append(piece)

	if not is_showcase:
		_emit_state(level_hint_text)


func _clear_board() -> void:
	for child in board_root.get_children():
		child.queue_free()
	arrows.clear()
	pillars.clear()
	pillar_cells.clear()
	hint_beam_node = null


func _apply_world_atmosphere() -> void:
	var bg_col: Color = current_palette["bg_color"]
	env_res.background_color = bg_col
	env_res.ambient_light_color = current_palette["ambient"]
	key_light.light_color = current_palette["key_light"]
	rim_light.light_color = current_palette["rim_light"]

	if sky_mat != null:
		sky_mat.sky_top_color = bg_col.darkened(0.25)
		sky_mat.sky_horizon_color = bg_col.lerp(current_palette["rim_light"], 0.24)
		sky_mat.ground_bottom_color = bg_col.darkened(0.45)
		sky_mat.ground_horizon_color = bg_col.lerp(current_palette["accent"], 0.14)

	if stage_floor_mat != null:
		stage_floor_mat.albedo_color = current_palette["board_frame"].darkened(0.45)
	env_res.fog_light_color = bg_col.darkened(0.18)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = current_palette["mandala"]
	ring_mat.emission_enabled = true
	ring_mat.emission = current_palette["mandala"]
	ring_mat.emission_energy_multiplier = 0.55
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color.a = 0.35
	mandala_ring_outer.material_override = ring_mat
	mandala_ring_inner.material_override = ring_mat
	var ring_scale := clampf(float(board_size) / 6.0, 0.95, 1.48)
	mandala_ring_outer.scale = Vector3(ring_scale, 1.0, ring_scale)
	mandala_ring_inner.scale = Vector3(ring_scale, 1.0, ring_scale)


func _build_board_arena() -> void:
	var span := float(board_size) * CELL_SIZE
	var frame_pad := 0.54

	# Deep architectural lower plinth
	var plinth := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(span + frame_pad * 1.45, 0.38, span + frame_pad * 1.45)
	plinth.mesh = pm
	var plinth_mat := StandardMaterial3D.new()
	plinth_mat.albedo_color = current_palette["board_frame"]
	plinth_mat.metallic = 0.38
	plinth_mat.roughness = 0.34
	plinth_mat.clearcoat_enabled = true
	plinth_mat.clearcoat = 0.35
	plinth.material_override = plinth_mat
	plinth.position = Vector3(0, -0.28, 0)
	plinth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	board_root.add_child(plinth)

	# Dark recessed grout bed so tile gaps catch real depth and shadows
	var grout := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(span + 0.08, 0.08, span + 0.08)
	grout.mesh = gm
	var grout_mat := StandardMaterial3D.new()
	grout_mat.albedo_color = current_palette["board_frame"].darkened(0.55)
	grout_mat.roughness = 0.78
	grout.material_override = grout_mat
	grout.position = Vector3(0, -0.09, 0)
	board_root.add_child(grout)

	# Glowing metallic trim ring around board
	var trim := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(span + frame_pad * 0.82, 0.10, span + frame_pad * 0.82)
	trim.mesh = tm
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = current_palette["board_trim"]
	trim_mat.metallic = 0.84
	trim_mat.roughness = 0.18
	trim_mat.clearcoat_enabled = true
	trim_mat.clearcoat = 0.75
	trim_mat.emission_enabled = true
	trim_mat.emission = current_palette["board_trim"]
	trim_mat.emission_energy_multiplier = 0.24
	trim.material_override = trim_mat
	trim.position = Vector3(0, -0.08, 0)
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	board_root.add_child(trim)

	# 4 Corner architectural brass/neon finials
	var corner_dist := (span + frame_pad * 0.72) * 0.5
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var stud := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.14
			sm.bottom_radius = 0.19
			sm.height = 0.18
			sm.radial_segments = 12
			stud.mesh = sm
			stud.material_override = trim_mat
			stud.position = Vector3(sx * corner_dist, 0.04, sz * corner_dist)
			stud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			board_root.add_child(stud)

	# Individual raised beveled ceramic-stone tiles
	var mat_a := StandardMaterial3D.new()
	mat_a.albedo_color = current_palette["tile_a"]
	mat_a.roughness = 0.34
	mat_a.metallic = 0.16
	mat_a.clearcoat_enabled = true
	mat_a.clearcoat = 0.25

	var mat_b := StandardMaterial3D.new()
	mat_b.albedo_color = current_palette["tile_b"]
	mat_b.roughness = 0.38
	mat_b.metallic = 0.14
	mat_b.clearcoat_enabled = true
	mat_b.clearcoat = 0.22

	for row in range(board_size):
		for col in range(board_size):
			var tile := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(CELL_SIZE - 0.09, 0.14, CELL_SIZE - 0.09)
			tile.mesh = mesh
			tile.material_override = mat_a if (row + col) % 2 == 0 else mat_b
			tile.position = _cell_to_world(Vector2i(col, row)) + Vector3(0, -0.015, 0)
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			board_root.add_child(tile)


func _cell_to_world(cell: Vector2i) -> Vector3:
	var offset := float(board_size - 1) * CELL_SIZE / 2.0
	return Vector3(float(cell.x) * CELL_SIZE - offset, 0.0, float(cell.y) * CELL_SIZE - offset)


func _apply_camera_transform() -> void:
	if cam_pivot == null or camera == null:
		return
	var vp := get_viewport()
	var vp_size := Vector2(720.0, 1280.0)
	if vp != null:
		vp_size = vp.get_visible_rect().size
	var aspect := maxf(0.45, vp_size.x / maxf(1.0, vp_size.y))
	# Ensure wide 7x7, 8x8, and 9x9 boards fit comfortably inside portrait mobile margins!
	var portrait_comp := clampf(0.80 / aspect, 1.0, 1.68)
	var base_dist := (6.2 + float(board_size) * 1.68) * portrait_comp * cam_zoom

	cam_pivot.rotation_degrees = Vector3(cam_pitch_deg, cam_yaw_deg, 0.0)
	camera.position = Vector3(0.0, 0.0, base_dist)
	camera.look_at(cam_pivot.global_position, Vector3.UP)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_SIZE_CHANGED:
		_apply_camera_transform()


func _unhandled_input(event: InputEvent) -> void:
	if not gameplay_active or level_finished:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pointer_down = true
				_pointer_start = event.position
				_pointer_last = event.position
				_pointer_drag_dist = 0.0
			else:
				if _pointer_down and _pointer_drag_dist < 14.0:
					_raycast_select(event.position)
				_pointer_down = false
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			cam_zoom = clampf(cam_zoom - 0.06, 0.78, 1.38)
			_apply_camera_transform()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			cam_zoom = clampf(cam_zoom + 0.06, 0.78, 1.38)
			_apply_camera_transform()

	elif event is InputEventMouseMotion and _pointer_down:
		var delta: Vector2 = event.position - _pointer_last
		_pointer_last = event.position
		_pointer_drag_dist += delta.length()
		if _pointer_drag_dist >= 10.0:
			cam_yaw_deg -= delta.x * 0.35
			cam_pitch_deg = clampf(cam_pitch_deg - delta.y * 0.25, -74.0, -26.0)
			_apply_camera_transform()

	elif event is InputEventScreenTouch:
		if event.pressed:
			_active_touch_points[event.index] = event.position
			if _active_touch_points.size() == 1:
				_pointer_down = true
				_pointer_start = event.position
				_pointer_last = event.position
				_pointer_drag_dist = 0.0
			elif _active_touch_points.size() == 2:
				var pts := _active_touch_points.values()
				var p0: Vector2 = pts[0]
				var p1: Vector2 = pts[1]
				_last_pinch_dist = p0.distance_to(p1)
		else:
			if _active_touch_points.size() == 1 and _pointer_down and _pointer_drag_dist < 18.0:
				_raycast_select(event.position)
			_active_touch_points.erase(event.index)
			if _active_touch_points.is_empty():
				_pointer_down = false
				_last_pinch_dist = 0.0

	elif event is InputEventScreenDrag:
		_active_touch_points[event.index] = event.position
		if _active_touch_points.size() == 2:
			var pts := _active_touch_points.values()
			var p0: Vector2 = pts[0]
			var p1: Vector2 = pts[1]
			var d: float = p0.distance_to(p1)
			if _last_pinch_dist > 0.0:
				var diff: float = _last_pinch_dist - d
				cam_zoom = clampf(cam_zoom + diff * 0.0022, 0.78, 1.38)
				_apply_camera_transform()
			_last_pinch_dist = d
		elif _active_touch_points.size() == 1:
			var delta: Vector2 = event.relative
			_pointer_drag_dist += delta.length()
			if _pointer_drag_dist >= 12.0:
				cam_yaw_deg -= delta.x * 0.38
				cam_pitch_deg = clampf(cam_pitch_deg - delta.y * 0.28, -74.0, -26.0)
				_apply_camera_transform()


func _raycast_select(screen_pos: Vector2) -> void:
	if camera == null:
		return
	var origin := camera.project_ray_origin(screen_pos)
	var normal := camera.project_ray_normal(screen_pos)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(origin, origin + normal * 80.0)
	var hit := space.intersect_ray(query)
	if hit.has("collider"):
		var col = hit["collider"]
		if col is ArrowPieceScript or (col != null and col.has_method("escape")):
			attempt_select_arrow(col)


func can_arrow_escape(piece) -> Dictionary:
	"""Returns {'ok': bool, 'reason': String} for deterministic testing and gameplay."""
	if piece == null or not is_instance_valid(piece) or piece.moving:
		return {"ok": false, "reason": "invalid"}

	if piece.kind == "locked":
		for other in arrows:
			if is_instance_valid(other) and not other.moving and other != piece and other.kind == "key":
				return {"ok": false, "reason": "Free the Golden Key arrow first!"}

	if piece.kind == "frozen" and piece.ice_remaining > 0:
		return {"ok": false, "reason": "Frozen! Clear %d more arrow(s) to thaw." % piece.ice_remaining}

	var cell: Vector2i = piece.grid_cell + piece.direction
	while cell.x >= 0 and cell.x < board_size and cell.y >= 0 and cell.y < board_size:
		if pillar_cells.has(cell):
			return {"ok": false, "reason": "Blocked by a Stone Pillar!"}
		for other in arrows:
			if is_instance_valid(other) and other != piece and not other.moving and other.grid_cell == cell:
				return {"ok": false, "reason": "Path blocked by another arrow!"}
		cell += piece.direction

	return {"ok": true, "reason": "Clear!"}


func attempt_select_arrow(piece) -> bool:
	if not gameplay_active or level_finished:
		return false
	if piece == null or not is_instance_valid(piece) or piece.moving:
		return false

	_clear_hint_visuals()
	var check := can_arrow_escape(piece)
	if check["ok"]:
		var was_key: bool = (piece.kind == "key")
		var was_frozen_orig: bool = false
		moves += 1
		combo += 1
		max_combo = maxi(max_combo, combo)

		# Record snapshot before removing
		var unlocked_cells: Array = []
		var thawed_states: Dictionary = {}

		arrows.erase(piece)

		# Check if this was the last key arrow -> unlock all sealed arrows!
		var keys_remaining := false
		for other in arrows:
			if is_instance_valid(other) and other.kind == "key":
				keys_remaining = true
				break

		if was_key and not keys_remaining:
			for other in arrows:
				if is_instance_valid(other) and other.kind == "locked":
					unlocked_cells.append(other.grid_cell)
					other.unlock_seal()

		# Thaw all frozen arrows by 1 step
		var any_ice_cracked := false
		var any_ice_melted := false
		for other in arrows:
			if is_instance_valid(other) and other.kind == "frozen" and other.ice_remaining > 0:
				thawed_states[other.grid_cell] = other.ice_remaining
				any_ice_cracked = true
				if other.thaw_step():
					any_ice_melted = true

		undo_stack.append({
			"cell": piece.grid_cell,
			"dir": piece.direction,
			"kind": piece.kind,
			"ice": piece.ice_remaining,
			"color_idx": piece.color_idx,
			"base_color": piece.base_color,
			"unlocked_cells": unlocked_cells,
			"thawed_states": thawed_states,
			"prev_combo": combo - 1,
		})

		piece.escape(board_size, CELL_SIZE)

		if audio_mgr != null:
			audio_mgr.play_escape(combo)
			if unlocked_cells.size() > 0:
				audio_mgr.play_sfx("unlock")
			elif any_ice_cracked:
				audio_mgr.play_sfx("ice")

		if save_mgr != null:
			var achs := save_mgr.record_arrow_escaped(unlocked_cells.size() > 0, any_ice_melted, combo)
			for a in achs:
				achievement_unlocked.emit(a)

		var msg := "Nice! %dx Combo" % combo if combo >= 2 else "Clean escape!"
		if unlocked_cells.size() > 0:
			msg = "Golden Key cleared! Sealed arrows unlocked!"
		elif any_ice_melted:
			msg = "Ice shattered! Path opened!"

		arrow_feedback.emit(msg, true)
		_emit_state(msg)

		if arrows.is_empty():
			_handle_level_win()
		return true
	else:
		# Blocked! Every mistake costs 1 Heart on ALL levels.
		moves += 1
		mistakes += 1
		combo = 0
		hearts_left = maxi(0, hearts_left - 1)

		piece.play_blocked_feedback()
		_shake_camera()
		if audio_mgr != null:
			audio_mgr.play_sfx("blocked")
		if save_mgr == null or bool(save_mgr.get_setting("haptics_enabled", true)):
			if OS.has_feature("mobile"):
				Input.vibrate_handheld(45)

		var reason: String = check["reason"]
		if hearts_left == 1:
			reason += "  (Last Heart!)"
		arrow_feedback.emit(reason, false)
		_emit_state(reason)

		if hearts_left <= 0:
			level_finished = true
			gameplay_active = false
			if audio_mgr != null:
				audio_mgr.play_sfx("fail")
			level_failed.emit("All hearts lost on Level %d! Tap Retry to play this level again." % current_level)
		return false


func undo_last_move() -> bool:
	if not gameplay_active or level_finished or undo_stack.is_empty():
		return false
	_clear_hint_visuals()
	var snap: Dictionary = undo_stack.pop_back()

	# Revert unlocked seals
	var unlocked_cells: Array = snap.get("unlocked_cells", [])
	for other in arrows:
		if is_instance_valid(other) and other.grid_cell in unlocked_cells:
			other.restore_lock_seal()

	# Revert thawed ice counts
	var thawed_states: Dictionary = snap.get("thawed_states", {})
	for other in arrows:
		if is_instance_valid(other) and thawed_states.has(other.grid_cell):
			other.restore_ice(int(thawed_states[other.grid_cell]))

	# Re-spawn the escaped arrow
	var piece := ArrowPieceScript.new()
	board_root.add_child(piece)
	piece.setup(
		snap["cell"],
		snap["dir"],
		_cell_to_world(snap["cell"]) + Vector3(0, 0.06, 0),
		snap["base_color"],
		snap["kind"],
		int(snap["ice"]),
		int(snap["color_idx"])
	)
	arrows.append(piece)
	combo = int(snap.get("prev_combo", 0))

	if audio_mgr != null:
		audio_mgr.play_sfx("undo")
	_emit_state("Move undone.")
	return true


func show_hint() -> bool:
	if not gameplay_active or level_finished or arrows.is_empty():
		return false
	_clear_hint_visuals()

	var movable: Array = []
	for p in arrows:
		if can_arrow_escape(p)["ok"]:
			movable.append(p)
	if movable.is_empty():
		return false

	# Prefer key arrows first, then arrows closest to unblocking others
	var chosen = movable[0]
	for p in movable:
		if p.kind == "key":
			chosen = p
			break

	chosen.set_hinted(true)
	_spawn_hint_laser(chosen)
	if audio_mgr != null:
		audio_mgr.play_sfx("hint")
	arrow_feedback.emit("Follow the glowing path!", true)
	return true


func _spawn_hint_laser(piece) -> void:
	var start_pos := _cell_to_world(piece.grid_cell) + Vector3(0, 0.25, 0)
	var edge_cells := float(board_size) * CELL_SIZE * 0.65
	var dir3 := Vector3(piece.direction.x, 0.0, piece.direction.y)
	var end_pos := start_pos + dir3 * edge_cells

	var length := start_pos.distance_to(end_pos)
	hint_beam_node = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.16, 0.07, length)
	hint_beam_node.mesh = bm

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.95, 1.0, 0.72)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color("#6beaff")
	mat.emission_energy_multiplier = 1.6
	hint_beam_node.material_override = mat

	hint_beam_node.position = (start_pos + end_pos) * 0.5
	hint_beam_node.rotation.y = piece.rotation.y
	board_root.add_child(hint_beam_node)


func _clear_hint_visuals() -> void:
	for p in arrows:
		if is_instance_valid(p):
			p.set_hinted(false)
	if hint_beam_node != null and is_instance_valid(hint_beam_node):
		hint_beam_node.queue_free()
		hint_beam_node = null


func _shake_camera() -> void:
	if camera == null:
		return
	var orig := camera.h_offset
	var tw := create_tween()
	tw.tween_property(camera, "h_offset", orig + 0.14, 0.04)
	tw.tween_property(camera, "h_offset", orig - 0.14, 0.04)
	tw.tween_property(camera, "h_offset", orig, 0.04)


func _max_hearts_for_level(lvl: int, boss: bool) -> int:
	if boss:
		return BOSS_MAX_HEARTS
	if lvl > 100:
		return 4
	return 3


func calculate_projected_stars() -> int:
	if mistakes == 0:
		return 3
	if mistakes <= 2:
		return 2
	return 1


func _handle_level_win() -> void:
	level_finished = true
	gameplay_active = false
	var stars_earned := calculate_projected_stars()
	var unlocked_achs: Array[String] = []
	if save_mgr != null:
		unlocked_achs = save_mgr.record_level_win(current_level, stars_earned, moves, max_combo)
	if audio_mgr != null:
		audio_mgr.play_sfx("win")
	_emit_state("Level %d Cleared!" % current_level)
	level_won.emit({
		"level": current_level,
		"world": current_world,
		"is_boss": is_boss,
		"stars": stars_earned,
		"moves": moves,
		"mistakes": mistakes,
		"max_combo": max_combo,
		"achievements": unlocked_achs,
	})


func _emit_state(status_msg: String) -> void:
	state_changed.emit({
		"level": current_level,
		"world": current_world,
		"world_name": String(current_palette.get("name", "Desi Arena")),
		"title": level_title,
		"is_boss": is_boss,
		"moves": moves,
		"mistakes": mistakes,
		"hearts_left": hearts_left,
		"max_hearts": max_hearts,
		"combo": combo,
		"max_combo": max_combo,
		"arrows_left": arrows.size(),
		"total_arrows": total_arrows,
		"stars_proj": calculate_projected_stars(),
		"can_undo": not undo_stack.is_empty(),
		"status": status_msg,
	})
