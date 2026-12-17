extends RefCounted
class_name ThemePalette

static func get_world_theme(world_id: int) -> Dictionary:
	match world_id:
		1:
			# Jaipur Courtyard - Royal Sandstone & Terracotta
			return {
				"name": "Jaipur Courtyard",
				"bg_color": Color("#130e1c"),
				"ambient": Color("#ffdcb8"),
				"key_light": Color("#fff2dc"),
				"rim_light": Color("#ff9f43"),
				"board_frame": Color("#4a2826"),
				"board_trim": Color("#e8a848"),
				"tile_a": Color("#693932"),
				"tile_b": Color("#582e29"),
				"pillar": Color("#d6a374"),
				"pillar_band": Color("#ffbe4f"),
				"mandala": Color("#ffab4c"),
				"accent": Color("#ffae42"),
				"arrow_colors": [
					Color("#2fd3ff"),
					Color("#ffbe42"),
					Color("#ff5c8a"),
					Color("#6be87a"),
					Color("#b48eff"),
					Color("#ff7b54"),
				],
			}
		2:
			# Varanasi Twilight - Indigo River & Diya Amber
			return {
				"name": "Varanasi Twilight",
				"bg_color": Color("#091024"),
				"ambient": Color("#a9c4ff"),
				"key_light": Color("#ffe9c9"),
				"rim_light": Color("#ff7b3b"),
				"board_frame": Color("#152345"),
				"board_trim": Color("#ffaa40"),
				"tile_a": Color("#213866"),
				"tile_b": Color("#1a2d54"),
				"pillar": Color("#8b95b5"),
				"pillar_band": Color("#ffb547"),
				"mandala": Color("#ff9a3c"),
				"accent": Color("#42d6ff"),
				"arrow_colors": [
					Color("#42d6ff"),
					Color("#ffba42"),
					Color("#ff6699"),
					Color("#7ee687"),
					Color("#c294ff"),
					Color("#ff8559"),
				],
			}
		3:
			# Kerala Backwaters - Emerald Jade & Bamboo Gold
			return {
				"name": "Kerala Backwaters",
				"bg_color": Color("#071b18"),
				"ambient": Color("#a6f2dc"),
				"key_light": Color("#f5ffe8"),
				"rim_light": Color("#45e3b5"),
				"board_frame": Color("#113830"),
				"board_trim": Color("#d6b55c"),
				"tile_a": Color("#1a5246"),
				"tile_b": Color("#144239"),
				"pillar": Color("#b39b6e"),
				"pillar_band": Color("#46ebba"),
				"mandala": Color("#3de0ad"),
				"accent": Color("#3ee6b5"),
				"arrow_colors": [
					Color("#48e5ff"),
					Color("#ffd15c"),
					Color("#ff6b8b"),
					Color("#7bf28a"),
					Color("#b99eff"),
					Color("#ff9757"),
				],
			}
		4:
			# Himalayan Zenith - Glacier Slate & Aurora
			return {
				"name": "Himalayan Zenith",
				"bg_color": Color("#0b1426"),
				"ambient": Color("#c8e4ff"),
				"key_light": Color("#eef8ff"),
				"rim_light": Color("#a57aff"),
				"board_frame": Color("#1c2b47"),
				"board_trim": Color("#7be0ff"),
				"tile_a": Color("#2a4063"),
				"tile_b": Color("#223454"),
				"pillar": Color("#cbd9eb"),
				"pillar_band": Color("#7de2ff"),
				"mandala": Color("#8b7dff"),
				"accent": Color("#78e3ff"),
				"arrow_colors": [
					Color("#57e3ff"),
					Color("#ffca58"),
					Color("#ff70a6"),
					Color("#80f095"),
					Color("#be96ff"),
					Color("#ff9466"),
				],
			}
		_:
			# World 5: Cyber Rangoli - Obsidian & Electric Neon
			return {
				"name": "Cyber Rangoli",
				"bg_color": Color("#080712"),
				"ambient": Color("#b8b5ff"),
				"key_light": Color("#f2f4ff"),
				"rim_light": Color("#ff3ea5"),
				"board_frame": Color("#171330"),
				"board_trim": Color("#00f0ff"),
				"tile_a": Color("#231c47"),
				"tile_b": Color("#1b1538"),
				"pillar": Color("#463b78"),
				"pillar_band": Color("#ff47b3"),
				"mandala": Color("#00f0ff"),
				"accent": Color("#ff47b3"),
				"arrow_colors": [
					Color("#00f0ff"),
					Color("#ffbf24"),
					Color("#ff3d9a"),
					Color("#5eff8a"),
					Color("#b76eff"),
					Color("#ff6d42"),
				],
			}
