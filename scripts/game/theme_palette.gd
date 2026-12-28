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
		5:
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
		6:
			# World 6: Konark Sun Vault - Solar Bronze & Amber
			return {
				"name": "Konark Sun Vault",
				"bg_color": Color("#160b07"),
				"ambient": Color("#ffd59e"),
				"key_light": Color("#fff0cf"),
				"rim_light": Color("#ff7b1c"),
				"board_frame": Color("#381c10"),
				"board_trim": Color("#ffaa2b"),
				"tile_a": Color("#5c2e19"),
				"tile_b": Color("#482313"),
				"pillar": Color("#d99b52"),
				"pillar_band": Color("#ff5e2b"),
				"mandala": Color("#ff9d2e"),
				"accent": Color("#ffaa2b"),
				"arrow_colors": [
					Color("#35dcff"),
					Color("#ffd23f"),
					Color("#ff5983"),
					Color("#6ef07a"),
					Color("#be8eff"),
					Color("#ff8347"),
				],
			}
		7:
			# World 7: Ajanta Obsidian - Basalt & Crimson Torchlight
			return {
				"name": "Ajanta Obsidian",
				"bg_color": Color("#14060d"),
				"ambient": Color("#ffb5c8"),
				"key_light": Color("#ffeae6"),
				"rim_light": Color("#ff3565"),
				"board_frame": Color("#2a121d"),
				"board_trim": Color("#ff4575"),
				"tile_a": Color("#3d1c2c"),
				"tile_b": Color("#2e1421"),
				"pillar": Color("#9c788b"),
				"pillar_band": Color("#ff5480"),
				"mandala": Color("#ff4a7d"),
				"accent": Color("#ff4f81"),
				"arrow_colors": [
					Color("#3de2ff"),
					Color("#ffca4a"),
					Color("#ff477e"),
					Color("#73ee82"),
					Color("#c294ff"),
					Color("#ff8652"),
				],
			}
		8:
			# World 8: Thar Mirage - Sapphire Dusk & Desert Gold
			return {
				"name": "Thar Mirage",
				"bg_color": Color("#0a1226"),
				"ambient": Color("#ffe1a8"),
				"key_light": Color("#fff5d8"),
				"rim_light": Color("#36b8ff"),
				"board_frame": Color("#1c2b4a"),
				"board_trim": Color("#f5c142"),
				"tile_a": Color("#273e69"),
				"tile_b": Color("#1e3154"),
				"pillar": Color("#e0bb79"),
				"pillar_band": Color("#3dd6ff"),
				"mandala": Color("#f5c142"),
				"accent": Color("#f5c142"),
				"arrow_colors": [
					Color("#3de0ff"),
					Color("#ffd154"),
					Color("#ff5e8c"),
					Color("#74ed83"),
					Color("#b78cff"),
					Color("#ff8954"),
				],
			}
		9:
			# World 9: Kailash Storm - Electric Violet & Silver Lightning
			return {
				"name": "Kailash Storm",
				"bg_color": Color("#0d081c"),
				"ambient": Color("#d4bfff"),
				"key_light": Color("#f2eeff"),
				"rim_light": Color("#9d63ff"),
				"board_frame": Color("#20153d"),
				"board_trim": Color("#a978ff"),
				"tile_a": Color("#2e2057"),
				"tile_b": Color("#231744"),
				"pillar": Color("#b4a8db"),
				"pillar_band": Color("#54e6ff"),
				"mandala": Color("#a978ff"),
				"accent": Color("#a978ff"),
				"arrow_colors": [
					Color("#48e5ff"),
					Color("#ffd14f"),
					Color("#ff5294"),
					Color("#6ff088"),
					Color("#c88fff"),
					Color("#ff7e57"),
				],
			}
		_:
			# World 10: Aryabhata Singularity - Deep Quantum & Gold Core
			return {
				"name": "Aryabhata Singularity",
				"bg_color": Color("#040611"),
				"ambient": Color("#a8dcff"),
				"key_light": Color("#ffffff"),
				"rim_light": Color("#ffd045"),
				"board_frame": Color("#101733"),
				"board_trim": Color("#ffd447"),
				"tile_a": Color("#18224a"),
				"tile_b": Color("#121938"),
				"pillar": Color("#cfd9f2"),
				"pillar_band": Color("#ffd447"),
				"mandala": Color("#ffd447"),
				"accent": Color("#ffd447"),
				"arrow_colors": [
					Color("#00ecff"),
					Color("#ffca3a"),
					Color("#ff428e"),
					Color("#61f285"),
					Color("#be7cff"),
					Color("#ff7744"),
				],
			}
