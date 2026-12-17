extends RefCounted
class_name UIStyles


static func card_glass(
	bg: Color = Color(0.065, 0.095, 0.20, 0.88),
	border: Color = Color(0.45, 0.72, 1.0, 0.28),
	radius: int = 22,
	shadow_sz: int = 16
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	if shadow_sz > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		sb.shadow_size = shadow_sz
		sb.shadow_offset = Vector2(0, 6)
	return sb


static func button_box(
	fill: Color,
	border: Color,
	radius: int = 16,
	border_w: int = 2
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.30)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func apply_primary_button(btn: Button, accent: Color = Color("#2fd3ff")) -> void:
	var normal := button_box(accent.darkened(0.18), accent.lightened(0.35), 18, 2)
	var hover := button_box(accent.darkened(0.05), Color.WHITE, 18, 2)
	var pressed := button_box(accent.darkened(0.32), accent, 18, 2)
	var disabled := button_box(Color(0.16, 0.20, 0.30, 0.70), Color(0.30, 0.36, 0.50, 0.40), 18, 1)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", Color("#071124"))
	btn.add_theme_color_override("font_hover_color", Color("#040b18"))
	btn.add_theme_color_override("font_pressed_color", Color("#071124"))
	btn.add_theme_color_override("font_disabled_color", Color(0.65, 0.70, 0.80, 0.55))


static func apply_secondary_button(btn: Button, border: Color = Color(0.45, 0.68, 1.0, 0.35)) -> void:
	var normal := button_box(Color(0.11, 0.16, 0.31, 0.90), border, 16, 2)
	var hover := button_box(Color(0.16, 0.24, 0.44, 0.95), border.lightened(0.25), 16, 2)
	var pressed := button_box(Color(0.08, 0.12, 0.24, 0.95), border, 16, 2)
	var disabled := button_box(Color(0.09, 0.12, 0.22, 0.50), Color(0.30, 0.35, 0.48, 0.25), 16, 1)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", Color("#eaf2ff"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color("#b8d4ff"))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.62, 0.76, 0.45))


static func apply_gold_button(btn: Button) -> void:
	apply_primary_button(btn, Color("#ffbe3d"))


static func pop_in(ctrl: Control) -> void:
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(0.86, 0.86)
	ctrl.modulate.a = 0.0
	var tw := ctrl.create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.26)
	tw.tween_property(ctrl, "modulate:a", 1.0, 0.20)
