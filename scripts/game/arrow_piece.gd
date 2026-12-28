extends StaticBody3D
class_name ArrowPiece

signal selected(piece)

var grid_cell: Vector2i
var direction: Vector2i
var kind: String = "normal"  # normal | key | locked | frozen
var ice_remaining: int = 0
var color_idx: int = 0
var base_color: Color = Color.WHITE
var moving := false
var is_hinted := false

var visual_root: Node3D
var shaft_mesh_node: MeshInstance3D
var head_mesh_node: MeshInstance3D
var collar_mesh_node: MeshInstance3D
var stripe_mesh_node: MeshInstance3D
var base_ring_node: MeshInstance3D

var key_halo_node: Node3D
var lock_cage_node: Node3D
var ice_shell_node: MeshInstance3D
var frost_label: Label3D

var body_material: StandardMaterial3D
var stripe_material: StandardMaterial3D
var accent_material: StandardMaterial3D

var _base_y := 0.12
var _pulse_time := 0.0


func setup(
	cell: Vector2i,
	dir: Vector2i,
	world_position: Vector3,
	color: Color,
	arrow_kind: String = "normal",
	ice_steps: int = 0,
	c_idx: int = 0
) -> void:
	grid_cell = cell
	direction = dir
	kind = arrow_kind
	ice_remaining = ice_steps
	color_idx = c_idx
	base_color = color
	position = world_position
	_base_y = world_position.y

	visual_root = Node3D.new()
	add_child(visual_root)

	_build_materials()
	_build_arrow_geometry()
	_build_special_visuals()
	_build_collider()

	rotation.y = _rotation_for_direction(direction)
	input_ray_pickable = true

	# Crisp pop-in entrance animation
	visual_root.scale = Vector3(0.05, 0.05, 0.05)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(visual_root, "scale", Vector3.ONE, 0.28)


func _build_materials() -> void:
	body_material = StandardMaterial3D.new()
	if kind == "key":
		body_material.albedo_color = Color("#ffd043")
		body_material.metallic = 0.78
		body_material.roughness = 0.14
		body_material.clearcoat_enabled = true
		body_material.clearcoat = 0.90
		body_material.clearcoat_roughness = 0.08
		body_material.emission_enabled = true
		body_material.emission = Color("#ff9f1a")
		body_material.emission_energy_multiplier = 0.32
	elif kind == "locked":
		body_material.albedo_color = base_color.darkened(0.35)
		body_material.metallic = 0.32
		body_material.roughness = 0.38
		body_material.clearcoat_enabled = true
		body_material.clearcoat = 0.35
	else:
		body_material.albedo_color = base_color
		body_material.metallic = 0.28
		body_material.roughness = 0.16
		body_material.clearcoat_enabled = true
		body_material.clearcoat = 0.88
		body_material.clearcoat_roughness = 0.10
		body_material.rim_enabled = true
		body_material.rim = 0.42
		body_material.rim_tint = 0.35

	stripe_material = StandardMaterial3D.new()
	stripe_material.albedo_color = base_color.lightened(0.58) if kind != "key" else Color("#fff6cc")
	stripe_material.emission_enabled = true
	stripe_material.emission = stripe_material.albedo_color
	stripe_material.emission_energy_multiplier = 0.50 if kind != "locked" else 0.12
	stripe_material.roughness = 0.14

	accent_material = StandardMaterial3D.new()
	accent_material.albedo_color = Color("#2e3f63")
	accent_material.metallic = 0.45
	accent_material.roughness = 0.36


func _build_arrow_geometry() -> void:
	# 0. Soft contact shadow ring directly on tile
	var contact_shadow := MeshInstance3D.new()
	var csm := CylinderMesh.new()
	csm.top_radius = 0.44
	csm.bottom_radius = 0.46
	csm.height = 0.010
	csm.radial_segments = 24
	contact_shadow.mesh = csm
	var cs_mat := StandardMaterial3D.new()
	cs_mat.albedo_color = Color(0.01, 0.02, 0.05, 0.24)
	cs_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cs_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	contact_shadow.material_override = cs_mat
	contact_shadow.position = Vector3(0, 0.008, 0.03)
	contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual_root.add_child(contact_shadow)

	# 1. Grounded dark metallic disc pedestal
	base_ring_node = MeshInstance3D.new()
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 0.38
	ring_mesh.bottom_radius = 0.42
	ring_mesh.height = 0.08
	ring_mesh.radial_segments = 28
	base_ring_node.mesh = ring_mesh
	base_ring_node.material_override = accent_material
	base_ring_node.position = Vector3(0, 0.045, 0)
	base_ring_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	visual_root.add_child(base_ring_node)

	# 2. Main 3D sculpted shaft (raised cleanly so it throws crisp diagonal shadow)
	shaft_mesh_node = MeshInstance3D.new()
	var shaft_mesh := BoxMesh.new()
	shaft_mesh.size = Vector3(0.24, 0.22, 0.56)
	shaft_mesh_node.mesh = shaft_mesh
	shaft_mesh_node.material_override = body_material
	shaft_mesh_node.position = Vector3(0, 0.25, -0.09)
	shaft_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	visual_root.add_child(shaft_mesh_node)

	# 3. Sculpted tail fin bevel for richer 3D silhouette
	var tail_fin := MeshInstance3D.new()
	var tail_mesh := BoxMesh.new()
	tail_mesh.size = Vector3(0.32, 0.14, 0.14)
	tail_fin.mesh = tail_mesh
	tail_fin.material_override = accent_material
	tail_fin.position = Vector3(0, 0.23, -0.34)
	tail_fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	visual_root.add_child(tail_fin)

	# 4. Glowing top energy inlay stripe
	stripe_mesh_node = MeshInstance3D.new()
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(0.09, 0.05, 0.48)
	stripe_mesh_node.mesh = stripe_mesh
	stripe_mesh_node.material_override = stripe_material
	stripe_mesh_node.position = Vector3(0, 0.37, -0.06)
	stripe_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual_root.add_child(stripe_mesh_node)

	# 5. Neck flange collar for clean 3D silhouette
	collar_mesh_node = MeshInstance3D.new()
	var collar_mesh := BoxMesh.new()
	collar_mesh.size = Vector3(0.33, 0.20, 0.085)
	collar_mesh_node.mesh = collar_mesh
	collar_mesh_node.material_override = accent_material
	collar_mesh_node.position = Vector3(0, 0.24, 0.16)
	collar_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	visual_root.add_child(collar_mesh_node)

	# 6. Faceted diamond-cone 3D arrowhead
	head_mesh_node = MeshInstance3D.new()
	var head_mesh := CylinderMesh.new()
	head_mesh.top_radius = 0.0
	head_mesh.bottom_radius = 0.36
	head_mesh.height = 0.49
	head_mesh.radial_segments = 4
	head_mesh_node.mesh = head_mesh
	head_mesh_node.material_override = body_material
	head_mesh_node.rotation.x = PI / 2.0
	head_mesh_node.position = Vector3(0, 0.25, 0.40)
	head_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	visual_root.add_child(head_mesh_node)


func _build_special_visuals() -> void:
	if kind == "key":
		key_halo_node = Node3D.new()
		key_halo_node.position = Vector3(0, 0.56, 0.05)
		visual_root.add_child(key_halo_node)

		var torus := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.16
		tm.outer_radius = 0.23
		tm.rings = 18
		tm.ring_segments = 10
		torus.mesh = tm
		var gold_mat := StandardMaterial3D.new()
		gold_mat.albedo_color = Color("#ffe36e")
		gold_mat.metallic = 0.85
		gold_mat.roughness = 0.15
		gold_mat.emission_enabled = true
		gold_mat.emission = Color("#ffb700")
		gold_mat.emission_energy_multiplier = 0.85
		torus.material_override = gold_mat
		torus.rotation.x = PI / 2.0
		key_halo_node.add_child(torus)

		var gem := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.09
		gm.height = 0.18
		gem.mesh = gm
		gem.material_override = gold_mat
		key_halo_node.add_child(gem)

	elif kind == "locked":
		lock_cage_node = Node3D.new()
		lock_cage_node.position = Vector3(0, 0.25, 0.08)
		visual_root.add_child(lock_cage_node)

		var seal_mat := StandardMaterial3D.new()
		seal_mat.albedo_color = Color("#d96bff")
		seal_mat.metallic = 0.72
		seal_mat.roughness = 0.18
		seal_mat.emission_enabled = true
		seal_mat.emission = Color("#a838ff")
		seal_mat.emission_energy_multiplier = 0.65

		for rot_deg in [45.0, -45.0]:
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.68, 0.065, 0.075)
			bar.mesh = bm
			bar.material_override = seal_mat
			bar.position = Vector3(0, 0.17, 0)
			bar.rotation_degrees.y = rot_deg
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			lock_cage_node.add_child(bar)

		var lock_badge := Label3D.new()
		lock_badge.text = "LOCK"
		lock_badge.font_size = 32
		lock_badge.outline_size = 11
		lock_badge.modulate = Color("#ffe5ff")
		lock_badge.outline_modulate = Color("#1e0830")
		lock_badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lock_badge.position = Vector3(0, 0.44, 0)
		lock_cage_node.add_child(lock_badge)

	elif kind == "frozen" and ice_remaining > 0:
		ice_shell_node = MeshInstance3D.new()
		var im := BoxMesh.new()
		im.size = Vector3(0.76, 0.44, 0.92)
		ice_shell_node.mesh = im
		var ice_mat := StandardMaterial3D.new()
		ice_mat.albedo_color = Color(0.58, 0.92, 1.0, 0.44)
		ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ice_mat.roughness = 0.05
		ice_mat.metallic = 0.18
		ice_mat.clearcoat_enabled = true
		ice_mat.clearcoat = 1.0
		ice_mat.emission_enabled = true
		ice_mat.emission = Color("#6beaff")
		ice_mat.emission_energy_multiplier = 0.35
		ice_shell_node.material_override = ice_mat
		ice_shell_node.position = Vector3(0, 0.28, 0.10)
		ice_shell_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual_root.add_child(ice_shell_node)

		frost_label = Label3D.new()
		frost_label.text = "ICE x%d" % ice_remaining
		frost_label.font_size = 32
		frost_label.outline_size = 11
		frost_label.modulate = Color("#ffffff")
		frost_label.outline_modulate = Color("#042840")
		frost_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		frost_label.position = Vector3(0, 0.64, 0.05)
		visual_root.add_child(frost_label)


func _build_collider() -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.84, 0.72, 1.08)
	collision.shape = shape
	collision.position = Vector3(0, 0.24, 0.12)
	add_child(collision)


func _process(delta: float) -> void:
	if moving:
		return
	_pulse_time += delta
	if key_halo_node != null and is_instance_valid(key_halo_node):
		key_halo_node.rotation.y += delta * 1.9
		key_halo_node.position.y = 0.56 + sin(_pulse_time * 3.0) * 0.045
	if is_hinted and visual_root != null:
		var s := 1.0 + 0.075 * sin(_pulse_time * 7.5)
		visual_root.scale = Vector3(s, s, s)


func set_hinted(active: bool) -> void:
	is_hinted = active
	if not active and visual_root != null:
		visual_root.scale = Vector3.ONE
	if body_material != null:
		if active:
			body_material.emission_enabled = true
			body_material.emission = Color("#ffffff")
			body_material.emission_energy_multiplier = 0.55
		else:
			if kind == "key":
				body_material.emission_enabled = true
				body_material.emission = Color("#ff9f1a")
				body_material.emission_energy_multiplier = 0.35
			else:
				body_material.emission_enabled = false


func unlock_seal() -> void:
	if kind != "locked":
		return
	kind = "normal"
	body_material.albedo_color = base_color
	body_material.roughness = 0.24
	stripe_material.emission_energy_multiplier = 0.45
	if lock_cage_node != null and is_instance_valid(lock_cage_node):
		var cage := lock_cage_node
		lock_cage_node = null
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(cage, "scale", Vector3(1.5, 1.5, 1.5), 0.24)
		tw.tween_property(cage, "position:y", 0.75, 0.24)
		tw.chain().tween_callback(cage.queue_free)
	_spawn_burst(Color("#ffd65c"), 14)


func restore_lock_seal() -> void:
	kind = "locked"
	_rebuild_special_visuals()


func thaw_step() -> bool:
	"""Reduces frost by 1. Returns true if it just fully thawed."""
	if kind != "frozen" or ice_remaining <= 0:
		return false
	ice_remaining -= 1
	if ice_remaining <= 0:
		kind = "normal"
		if ice_shell_node != null and is_instance_valid(ice_shell_node):
			var shell := ice_shell_node
			ice_shell_node = null
			var tw := create_tween()
			tw.tween_property(shell, "scale", Vector3(1.35, 0.1, 1.35), 0.22)
			tw.tween_callback(shell.queue_free)
		if frost_label != null and is_instance_valid(frost_label):
			frost_label.queue_free()
			frost_label = null
		_spawn_burst(Color("#8ff2ff"), 14)
		return true
	else:
		if frost_label != null and is_instance_valid(frost_label):
			frost_label.text = "ICE x%d" % ice_remaining
		if ice_shell_node != null and is_instance_valid(ice_shell_node):
			var tw := create_tween()
			tw.tween_property(ice_shell_node, "scale", Vector3(1.12, 1.12, 1.12), 0.08)
			tw.tween_property(ice_shell_node, "scale", Vector3.ONE, 0.10)
		return false


func restore_ice(steps: int) -> void:
	ice_remaining = steps
	if steps > 0:
		kind = "frozen"
	_rebuild_special_visuals()


func _rebuild_special_visuals() -> void:
	if key_halo_node != null and is_instance_valid(key_halo_node):
		key_halo_node.queue_free()
		key_halo_node = null
	if lock_cage_node != null and is_instance_valid(lock_cage_node):
		lock_cage_node.queue_free()
		lock_cage_node = null
	if ice_shell_node != null and is_instance_valid(ice_shell_node):
		ice_shell_node.queue_free()
		ice_shell_node = null
	if frost_label != null and is_instance_valid(frost_label):
		frost_label.queue_free()
		frost_label = null
	_build_materials()
	if shaft_mesh_node != null:
		shaft_mesh_node.material_override = body_material
	if head_mesh_node != null:
		head_mesh_node.material_override = body_material
	if stripe_mesh_node != null:
		stripe_mesh_node.material_override = stripe_material
	_build_special_visuals()


func _rotation_for_direction(dir: Vector2i) -> float:
	if dir == Vector2i(0, -1):
		return PI
	if dir == Vector2i(1, 0):
		return PI / 2.0
	if dir == Vector2i(0, 1):
		return 0.0
	return -PI / 2.0


func _input_event(_camera: Camera3D, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if moving:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		selected.emit(self)
	elif event is InputEventScreenTouch and event.pressed:
		selected.emit(self)


func escape(board_size: int, cell_size: float) -> void:
	moving = true
	set_hinted(false)
	_spawn_burst(base_color if kind != "key" else Color("#ffd84f"), 18)

	var distance := float(board_size + 4) * cell_size
	var travel := Vector3(direction.x, 0.0, direction.y) * distance
	var windup := Vector3(-direction.x, 0.0, -direction.y) * 0.14
	var origin := position

	var tw := create_tween()
	tw.tween_property(self, "position", origin + windup + Vector3(0, 0.06, 0), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", origin + travel + Vector3(0, 0.35, 0), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(visual_root, "scale", Vector3(0.45, 0.45, 1.35), 0.42)
	tw.tween_callback(queue_free)


func play_blocked_feedback() -> void:
	var nudge := Vector3(direction.x, 0.0, direction.y) * 0.16
	var origin := position
	var orig_col := body_material.albedo_color
	body_material.albedo_color = Color("#ff4757")
	body_material.emission_enabled = true
	body_material.emission = Color("#ff3b4d")
	body_material.emission_energy_multiplier = 0.85

	var tw := create_tween()
	tw.tween_property(self, "position", origin + nudge, 0.06).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(self, "position", origin - nudge * 0.45, 0.06)
	tw.tween_property(self, "position", origin, 0.07)
	tw.tween_callback(func():
		if is_instance_valid(self) and body_material != null:
			body_material.albedo_color = orig_col
			if kind == "key":
				body_material.emission = Color("#ff9f1a")
				body_material.emission_energy_multiplier = 0.35
			else:
				body_material.emission_enabled = false
	)


func _spawn_burst(col: Color, count: int) -> void:
	if get_parent() == null:
		return
	var particles := CPUParticles3D.new()
	particles.position = position + Vector3(0, 0.28, 0)
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.amount = count
	particles.lifetime = 0.55
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 75.0
	particles.initial_velocity_min = 2.2
	particles.initial_velocity_max = 4.6
	particles.gravity = Vector3(0, -6.5, 0)
	particles.scale_amount_min = 0.08
	particles.scale_amount_max = 0.16

	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.14, 0.14, 0.14)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.2
	mesh.material = mat
	particles.mesh = mesh

	get_parent().add_child(particles)
	particles.emitting = true
	get_tree().create_timer(0.8).timeout.connect(func():
		if is_instance_valid(particles):
			particles.queue_free()
	)
