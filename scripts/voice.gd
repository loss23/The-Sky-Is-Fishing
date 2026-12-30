extends Node
## Spoken lines. Each one is a recording in res://voice, named after who says it and what they say, so changing
## a line in the game quietly drops its old recording until extras/voices/make.py is run again.

const FOLDER: String = "res://voice/"
const DUCK: float = -7.0  # how far the music drops while somebody talks

var main: Node3D
var _player: AudioStreamPlayer
var _known: Dictionary = {}  # file name -> recording, or null
var _told: Dictionary = {}  # what Nell has already said on this day
var _dip: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("Voice") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Voice")
	_player = AudioStreamPlayer.new()
	_player.bus = "Voice"
	add_child(_player)


static func file_for(who: String, words: String) -> String:
	return FOLDER + ("%s|%s" % [who, words]).md5_text().substr(0, 14) + ".ogg"


func _find(who: String, words: String) -> AudioStream:
	var file: String = file_for(who, words)
	if not _known.has(file):
		_known[file] = load(file) if ResourceLoader.exists(file) else null
	return _known[file]


func length_of(who: String, words: String) -> float:
	var line: AudioStream = _find(who, words) if words != "" else null
	return line.get_length() if line != null else 0.0


## Says a line and returns how long it takes, or 0 if nobody recorded it. A new line cuts off the last one.
func say(who: String, words: String) -> float:
	var line: AudioStream = _find(who, words) if words != "" else null
	if line == null:
		return 0.0
	_player.stream = line
	_player.play()
	return line.get_length()


func hush() -> void:
	_player.stop()


func _process(delta: float) -> void:
	var goal: float = DUCK if _player.playing and float(main.prefs.voice) > 0.01 else 0.0
	if not is_equal_approx(_dip, goal):
		_dip = move_toward(_dip, goal, delta * 24.0)
		var bus: int = AudioServer.get_bus_index("Music")
		if bus >= 0:
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(float(main.prefs.music), 0.01)) + _dip)
	_greet()


## Nell says the thing over her head, once a day, when you walk up to her.
func _greet() -> void:
	if main.phase != "day" or main.cut != "" or _player.playing or not main.nell_is_back():
		return
	var me: Node3D = main.my_player()
	if me == null or me.global_position.distance_to(Vector3(3.1, 0.6, 8.1)) > 4.2 or _told.get("day", -1) == int(main.crew.day):
		return
	_told.day = int(main.crew.day)
	say("Nell", main._nell_line())
