extends Node
class_name SaveManager

const SAVE_PATH := "user://save_data.json"

const ACHIEVEMENTS_DEF := [
	{"id": "first_escape", "title": "First Step", "desc": "Clear Level 1 in Jaipur Courtyard", "icon": "★"},
	{"id": "combo_5", "title": "Flow State", "desc": "Reach a 5x escape combo without mistakes", "icon": "⚡"},
	{"id": "combo_10", "title": "Chanakya Streak", "desc": "Reach a 10x escape combo in one level", "icon": "🔥"},
	{"id": "world_1", "title": "Jaipur Master", "desc": "Complete World 1 (Levels 1-20)", "icon": "🏛"},
	{"id": "key_breaker", "title": "Key Bearer", "desc": "Unlock Sealed Arrows with a Golden Key", "icon": "🔑"},
	{"id": "ice_breaker", "title": "Sun Thaw", "desc": "Melt and escape a Frost-locked Arrow", "icon": "❄"},
	{"id": "stars_50", "title": "Star Collector", "desc": "Earn 50 total stars across all levels", "icon": "✦"},
	{"id": "stars_150", "title": "Radiant Mind", "desc": "Earn 150 total stars across all levels", "icon": "👑"},
	{"id": "world_5", "title": "Cyber Rangoli", "desc": "Reach World 5 (Level 81+)", "icon": "💠"},
	{"id": "grandmaster", "title": "100/100 Legend", "desc": "Complete Level 100: Chanakya Finale", "icon": "🏆"},
	{"id": "beyond_100", "title": "Master Challenger", "desc": "Clear your first Master level (101+)", "icon": "⚔"},
	{"id": "stars_300", "title": "300 Star Sage", "desc": "Earn 300 total stars across all levels", "icon": "🌟"},
	{"id": "supreme_200", "title": "200/200 Singularity", "desc": "Complete all 200 levels of Desi Brain Puzzle", "icon": "🔱"},
]

var data: Dictionary = {}


func _ready() -> void:
	load_data()


func _default_data() -> Dictionary:
	return {
		"unlocked_level": 1,
		"current_level": 1,
		"stars": {},
		"best_moves": {},
		"hints_left": 5,
		"settings": {
			"music_enabled": true,
			"sfx_enabled": true,
			"music_volume": 0.70,
			"sfx_volume": 0.85,
			"haptics_enabled": true,
			"auto_reset_cam": false,
		},
		"achievements": {},
		"stats": {
			"total_arrows_escaped": 0,
			"total_levels_cleared": 0,
			"best_combo": 0,
			"keys_unlocked": 0,
			"ice_melted": 0,
			"perfect_levels": 0,
		},
	}


func load_data() -> void:
	data = _default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	_merge_dict(data, parsed)
	data["unlocked_level"] = clampi(int(data.get("unlocked_level", 1)), 1, 200)
	data["current_level"] = clampi(int(data.get("current_level", 1)), 1, 200)


func _merge_dict(target: Dictionary, incoming: Dictionary) -> void:
	for k in incoming.keys():
		if target.has(k) and typeof(target[k]) == TYPE_DICTIONARY and typeof(incoming[k]) == TYPE_DICTIONARY:
			_merge_dict(target[k], incoming[k])
		else:
			target[k] = incoming[k]


func save_data() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func get_unlocked_level() -> int:
	return int(data.get("unlocked_level", 1))


func get_current_level() -> int:
	return int(data.get("current_level", 1))


func set_current_level(lvl: int) -> void:
	data["current_level"] = clampi(lvl, 1, 200)
	save_data()


func get_level_stars(lvl: int) -> int:
	var stars_dict: Dictionary = data.get("stars", {})
	return int(stars_dict.get(str(lvl), 0))


func get_best_moves(lvl: int) -> int:
	var bm: Dictionary = data.get("best_moves", {})
	return int(bm.get(str(lvl), 0))


func get_total_stars() -> int:
	var total := 0
	var stars_dict: Dictionary = data.get("stars", {})
	for v in stars_dict.values():
		total += int(v)
	return total


func get_world_stars(world_id: int) -> int:
	var start_lvl := (world_id - 1) * 20 + 1
	var end_lvl := world_id * 20
	var total := 0
	for l in range(start_lvl, end_lvl + 1):
		total += get_level_stars(l)
	return total


func get_world_completed_count(world_id: int) -> int:
	var start_lvl := (world_id - 1) * 20 + 1
	var end_lvl := world_id * 20
	var count := 0
	for l in range(start_lvl, end_lvl + 1):
		if get_level_stars(l) > 0:
			count += 1
	return count


func get_completed_levels_count() -> int:
	var count := 0
	for l in range(1, 201):
		if get_level_stars(l) > 0:
			count += 1
	return count


func get_hints_left() -> int:
	return int(data.get("hints_left", 5))


func consume_hint() -> bool:
	var h := get_hints_left()
	if h <= 0:
		return false
	data["hints_left"] = h - 1
	save_data()
	return true


func add_hints(amount: int) -> void:
	data["hints_left"] = mini(99, get_hints_left() + amount)
	save_data()


func record_level_win(lvl: int, stars_earned: int, moves_taken: int, max_combo: int) -> Array[String]:
	var key := str(lvl)
	var stars_dict: Dictionary = data["stars"]
	var prev_stars := int(stars_dict.get(key, 0))
	if stars_earned > prev_stars:
		stars_dict[key] = stars_earned
		# Reward +1 hint when improving to 3 stars on a new level
		if stars_earned == 3 and prev_stars == 0:
			data["hints_left"] = mini(99, get_hints_left() + 1)

	var bm: Dictionary = data["best_moves"]
	var prev_best := int(bm.get(key, 0))
	if prev_best == 0 or moves_taken < prev_best:
		bm[key] = moves_taken

	if lvl >= get_unlocked_level() and lvl < 200:
		data["unlocked_level"] = lvl + 1
	data["current_level"] = mini(200, lvl + 1)

	var stats: Dictionary = data["stats"]
	stats["total_levels_cleared"] = int(stats.get("total_levels_cleared", 0)) + 1
	if max_combo > int(stats.get("best_combo", 0)):
		stats["best_combo"] = max_combo
	if stars_earned == 3:
		stats["perfect_levels"] = int(stats.get("perfect_levels", 0)) + 1

	var newly_unlocked: Array[String] = _evaluate_achievements(lvl, max_combo)
	save_data()
	return newly_unlocked


func record_arrow_escaped(was_key: bool, was_frozen: bool, combo: int) -> Array[String]:
	var stats: Dictionary = data["stats"]
	stats["total_arrows_escaped"] = int(stats.get("total_arrows_escaped", 0)) + 1
	if was_key:
		stats["keys_unlocked"] = int(stats.get("keys_unlocked", 0)) + 1
	if was_frozen:
		stats["ice_melted"] = int(stats.get("ice_melted", 0)) + 1
	if combo > int(stats.get("best_combo", 0)):
		stats["best_combo"] = combo
	var unlocked := _evaluate_achievements(0, combo)
	save_data()
	return unlocked


func _evaluate_achievements(cleared_lvl: int, combo: int) -> Array[String]:
	var newly: Array[String] = []
	var ach: Dictionary = data["achievements"]
	var stats: Dictionary = data["stats"]

	if cleared_lvl >= 1 and not ach.has("first_escape"):
		ach["first_escape"] = true
		newly.append("first_escape")
	if combo >= 5 and not ach.has("combo_5"):
		ach["combo_5"] = true
		newly.append("combo_5")
	if combo >= 10 and not ach.has("combo_10"):
		ach["combo_10"] = true
		newly.append("combo_10")
	if get_world_completed_count(1) >= 20 and not ach.has("world_1"):
		ach["world_1"] = true
		newly.append("world_1")
	if int(stats.get("keys_unlocked", 0)) >= 1 and not ach.has("key_breaker"):
		ach["key_breaker"] = true
		newly.append("key_breaker")
	if int(stats.get("ice_melted", 0)) >= 1 and not ach.has("ice_breaker"):
		ach["ice_melted"] = int(stats.get("ice_melted", 0))
		ach["ice_breaker"] = true
		newly.append("ice_breaker")
	if get_total_stars() >= 50 and not ach.has("stars_50"):
		ach["stars_50"] = true
		newly.append("stars_50")
	if get_total_stars() >= 150 and not ach.has("stars_150"):
		ach["stars_150"] = true
		newly.append("stars_150")
	if get_unlocked_level() >= 81 and not ach.has("world_5"):
		ach["world_5"] = true
		newly.append("world_5")
	if get_level_stars(100) > 0 and not ach.has("grandmaster"):
		ach["grandmaster"] = true
		newly.append("grandmaster")
	if cleared_lvl >= 101 and not ach.has("beyond_100"):
		ach["beyond_100"] = true
		newly.append("beyond_100")
	if get_total_stars() >= 300 and not ach.has("stars_300"):
		ach["stars_300"] = true
		newly.append("stars_300")
	if get_completed_levels_count() >= 200 and not ach.has("supreme_200"):
		ach["supreme_200"] = true
		newly.append("supreme_200")

	return newly


func is_achievement_unlocked(id: String) -> bool:
	return bool(data.get("achievements", {}).get(id, false))


func get_setting(key: String, fallback: Variant = true) -> Variant:
	var s: Dictionary = data.get("settings", {})
	return s.get(key, fallback)


func set_setting(key: String, value: Variant) -> void:
	if not data.has("settings"):
		data["settings"] = {}
	data["settings"][key] = value
	save_data()


func reset_progress() -> void:
	var keep_settings: Dictionary = data.get("settings", {}).duplicate(true)
	data = _default_data()
	data["settings"] = keep_settings
	save_data()
