extends Node3D
class_name StonePillar

var grid_cell: Vector2i


func setup(cell: Vector2i, world_pos: Vector3, stone_col: Color, band_col: Color) -> void:
	grid_cell = cell
	position = world_pos

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = stone_col
	stone_mat.roughness = 0.62
	stone_mat.metallic = 0.12

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = band_col
	gold_mat.metallic = 0.68
	gold_mat.roughness = 0.22
	gold_mat.emission_enabled = true
	gold_mat.emission = band_col
	gold_mat.emission_energy_multiplier = 0.22

	# Square carved plinth base
	var plinth := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.86, 0.16, 0.86)
	plinth.mesh = pm
	plinth.material_override = stone_mat
	plinth.position = Vector3(0, 0.08, 0)
	add_child(plinth)

	# Octagonal fluted Desi column
	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.29
	sm.bottom_radius = 0.34
	sm.height = 0.52
	sm.radial_segments = 8
	shaft.mesh = sm
	shaft.material_override = stone_mat
	shaft.position = Vector3(0, 0.40, 0)
	add_child(shaft)

	# Ornamental glowing brass/neon band
	var band := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.33
	bm.bottom_radius = 0.33
	bm.height = 0.09
	bm.radial_segments = 8
	band.mesh = bm
	band.material_override = gold_mat
	band.position = Vector3(0, 0.42, 0)
	add_child(band)

	# Carved lotus-style capital crown
	var cap := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.72, 0.12, 0.72)
	cap.mesh = cm
	cap.material_override = stone_mat
	cap.position = Vector3(0, 0.70, 0)
	add_child(cap)

	scale = Vector3(0.1, 0.1, 0.1)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3.ONE, 0.30)
