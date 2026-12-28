extends Node
class_name AudioManager

const MUSIC_TRACKS := {
	"heritage": "res://assets/audio/music/music_heritage.wav",
	"twilight": "res://assets/audio/music/music_twilight.wav",
	"cyber": "res://assets/audio/music/music_cyber.wav",
	"grandmaster": "res://assets/audio/music/music_grandmaster.wav",
}

const SFX_FILES := {
	"escape": "res://assets/audio/sfx/arrow_escape.wav",
	"blocked": "res://assets/audio/sfx/arrow_blocked.wav",
	"unlock": "res://assets/audio/sfx/key_unlock.wav",
	"ice": "res://assets/audio/sfx/ice_crack.wav",
	"undo": "res://assets/audio/sfx/undo.wav",
	"hint": "res://assets/audio/sfx/hint.wav",
	"ui": "res://assets/audio/sfx/ui_tap.wav",
	"star": "res://assets/audio/sfx/star_pop.wav",
	"win": "res://assets/audio/sfx/level_win.wav",
	"fail": "res://assets/audio/sfx/level_fail.wav",
}

var music_player_a: AudioStreamPlayer
var music_player_b: AudioStreamPlayer
var active_music_is_a := true
var current_track_key := ""

var sfx_pool: Array[AudioStreamPlayer] = []
var sfx_streams: Dictionary = {}
var music_streams: Dictionary = {}

var music_enabled := true
var sfx_enabled := true
var music_volume := 0.70
var sfx_volume := 0.85


func _ready() -> void:
	music_player_a = AudioStreamPlayer.new()
	music_player_b = AudioStreamPlayer.new()
	add_child(music_player_a)
	add_child(music_player_b)

	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		sfx_pool.append(p)

	_preload_audio()


func _preload_audio() -> void:
	for k in MUSIC_TRACKS.keys():
		var path: String = MUSIC_TRACKS[k]
		if ResourceLoader.exists(path):
			var stream = load(path)
			if stream is AudioStreamWAV:
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				stream.loop_begin = 0
				stream.loop_end = int(stream.data.size() / 2)
			music_streams[k] = stream

	for k in SFX_FILES.keys():
		var path: String = SFX_FILES[k]
		if ResourceLoader.exists(path):
			sfx_streams[k] = load(path)


func apply_settings(m_enabled: bool, s_enabled: bool, m_vol: float, s_vol: float) -> void:
	music_enabled = m_enabled
	sfx_enabled = s_enabled
	music_volume = clampf(m_vol, 0.0, 1.0)
	sfx_volume = clampf(s_vol, 0.0, 1.0)

	var active := _get_active_music_player()
	var inactive := _get_inactive_music_player()
	inactive.stop()

	if not music_enabled or music_volume <= 0.001:
		if active.playing:
			active.stop()
	else:
		active.volume_db = linear_to_db(music_volume * 0.55)
		if not active.playing and current_track_key != "":
			play_music(current_track_key)


func _get_active_music_player() -> AudioStreamPlayer:
	return music_player_a if active_music_is_a else music_player_b


func _get_inactive_music_player() -> AudioStreamPlayer:
	return music_player_b if active_music_is_a else music_player_a


func play_music(track_key: String) -> void:
	if track_key == "":
		track_key = "heritage"
	if not music_streams.has(track_key):
		return
	if current_track_key == track_key and _get_active_music_player().playing:
		return

	current_track_key = track_key
	if not music_enabled or music_volume <= 0.001:
		return

	var target_db := linear_to_db(music_volume * 0.55)
	var old_player := _get_active_music_player()
	var new_player := _get_inactive_music_player()
	active_music_is_a = not active_music_is_a

	new_player.stream = music_streams[track_key]
	if old_player.playing:
		new_player.volume_db = -36.0
		new_player.play()
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(new_player, "volume_db", target_db, 0.75)
		tw.tween_property(old_player, "volume_db", -40.0, 0.75)
		tw.chain().tween_callback(old_player.stop)
	else:
		new_player.volume_db = target_db
		new_player.play()


func play_sfx(key: String, pitch: float = 1.0) -> void:
	if not sfx_enabled or sfx_volume <= 0.001:
		return
	if not sfx_streams.has(key):
		return
	var player := _pick_sfx_player()
	player.stream = sfx_streams[key]
	player.pitch_scale = clampf(pitch, 0.65, 1.85)
	player.volume_db = linear_to_db(sfx_volume * 0.85)
	player.play()


func play_escape(combo: int) -> void:
	var pitch := 1.0 + float(mini(combo, 10)) * 0.045
	play_sfx("escape", pitch)


func _pick_sfx_player() -> AudioStreamPlayer:
	for p in sfx_pool:
		if not p.playing:
			return p
	return sfx_pool[0]
