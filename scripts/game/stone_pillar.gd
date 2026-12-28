extends Node3D
class_name StonePillar

var grid_cell: Vector2i


func setup(cell: Vector2i, world_pos: Vector3, stone_col: Color, band_col: Color) -> void:
	grid_cell = cell
	position = world_pos

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = stone_col.darkened(0.08)
	stone_mat.roughness = 0.56
	stone_mat.metallic = 0.12
	stone_mat.clearcoat_enabled = true
	stone_mat.clearcoat = 0.15

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = band_col
	gold_mat.metallic = 0.78
	gold_mat.roughness = 0.18
	gold_mat.clearcoat_enabled = true
	gold_mat.clearcoat = 0.85
	gold_mat.emission_enabled = true
	gold_mat.emission = band_col
	gold_mat.emission_energy_multiplier = 0.24

	# Contact AO base shadow on tile
	var contact := MeshInstance3D.new()
	var cm_sh := BoxMesh.new()
	cm_sh.size = Vector3(0.96, 0.012, 0.96)
	contact.mesh = cm_sh
	var sh_mat := StandardMaterial3D.new()
	sh_mat.albedo_color = Color(0.01, 0.02, 0.05, 0.24)
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	contact.material_override = sh_mat
	contact.position = Vector3(0, 0.006, 0)
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact)

	# Square carved plinth base
	var plinth := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.86, 0.16, 0.86)
	plinth.mesh = pm
	plinth.material_override = stone_mat
	plinth.position = Vector3(0, 0.08, 0)
	plinth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(plinth)

	# 12-sided fluted Desi column
	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.28
	sm.bottom_radius = 0.34
	sm.height = 0.54
	sm.radial_segments = 12
	shaft.mesh = sm
	shaft.material_override = stone_mat
	shaft.position = Vector3(0, 0.42, 0)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(shaft)

	# Ornamental glowing brass/neon band
	var band := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.34
	bm.bottom_radius = 0.34
	bm.height = 0.09
	bm.radial_segments = 12
	band.mesh = bm
	band.material_override = gold_mat
	band.position = Vector3(0, 0.44, 0)
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(band)

	# Carved lotus-style capital crown + jewel finial
	var cap := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.74, 0.12, 0.74)
	cap.mesh = cm
	cap.material_override = stone_mat
	cap.position = Vector3(0, 0.73, 0)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(cap)

	var top_gem := MeshInstance3D.new()
	var gm := CylinderMesh.new()
	gm.top_radius = 0.18
	gm.bottom_radius = 0.24
	gm.height = 0.07
	gm.radial_segments = 8
	top_gem.mesh = gm
	top_gem.material_override = gold_mat
	top_gem.position = Vector3(0, 0.82, 0)
	top_gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(top_gem)

	scale = Vector3(0.1, 0.1, 0.1)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3.ONE, 0.30)
