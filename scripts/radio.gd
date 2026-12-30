extends Node
## The pocket radio. Six stations that never stop, whether or not anybody's listening, plus whatever music you put in
## a folder yourself. Everybody hears the same thing at the same moment, because a station is only ever a clock.
## The songs are written by extras/music/make.py and the talking is recorded by extras/voices/make.py.

const Kit := preload("res://scripts/kit.gd")

const FOLDER: String = "res://radio/"
const MINE: String = "user://radio"
const YOURS: int = 7  # the station that plays your own files. Only you can hear that one
const GAP: float = 0.7  # quiet between one thing and the next
const REACH: float = 34.0  # how far off you can hear somebody else's radio
const LOUD: float = -5.0

const TINTS: Array[Color] = [Color(0.6, 0.85, 1.0), Color(0.55, 0.9, 0.75), Color(1.0, 0.5, 0.35), Color(1.0, 0.8, 0.4), Color(1.0, 0.5, 0.85), Color(0.65, 0.65, 1.0), Color(1.0, 0.95, 0.8), Color(0.75, 1.0, 0.55)]

## [name, frequency, show], and a show is a list of [who, words] or ["song", file, title, band]. It goes round for ever.
const STATIONS: Array = [
	["Lagoon", "88.1", [
		["DJ Drift", "This is Lagoon, eighty-eight point one. I'm Drift. There's no hurry."],
		["song", "lofi_1", "Low Tide, Slow Day", "The Quiet Buoys"],
		["DJ Drift", "That was the Quiet Buoys. They recorded it in one take, because the drummer fell asleep."],
		["DJ Drift", "If you've just lost a big one, breathe out. It's having a nice day too."],
		["song", "lofi_2", "Rain on the Tackle Box", "Moss and the Mooring Lines"],
		["DJ Drift", "Somebody wrote in to ask if this is the same song all day. It's a fair question. I didn't answer it."],
	]],
	["Rustbucket Rock", "94.5", [
		["Rusty Vance", "You're on Rustbucket Rock, ninety-four five! If your boat isn't rattling, turn it up!"],
		["song", "rock_1", "Barnacle Boogie", "Captain Splinter's Regret"],
		["Rusty Vance", "Wow. My hat came off. That was my good hat. It's in the sea now."],
		["Rusty Vance", "This hour is brought to you by rust. Rust: it's holding most of the boat together."],
		["song", "rock_2", "Outboard Heart", "The Propeller Heads of State"],
		["Rusty Vance", "The harbourmaster called to complain about the noise, so this next one's for him, and so is the one after that."],
	]],
	["The Salty Accordion", "97.3", [
		["Auntie Reel", "Welcome aboard the Salty Accordion. Mind the step, and mind your feet, because they'll be going by themselves in a minute."],
		["song", "folk_1", "The Cook Fell In", "Auntie Reel's Deckhands"],
		["Auntie Reel", "The cook is fine, by the way. People always ask. It was the soup we lost."],
		["song", "folk_2", "Forty Chickens to Candle Hook", "The Bilge Ceilidh Band"],
		["Auntie Reel", "That's a true story. It was thirty-eight chickens by the end, and nobody will say what happened."],
	]],
	["Neon Tide", "101.9", [
		["Vesper", "Neon Tide. One oh one point nine. It's always midnight somewhere out here."],
		["song", "wave_1", "Lighthouse Drive", "Glasswater"],
		["Vesper", "Glasswater, with Lighthouse Drive. You can't drive to the lighthouse. That's what makes it sad."],
		["Vesper", "Look up. If something up there is looking back, don't wave. Just turn me up."],
		["song", "wave_2", "Phosphorescent", "Night Ferry"],
		["Vesper", "Stay off the rocks, stay in the light, and stay with me."],
	]],
	["Deep Blue Jazz", "104.2", [
		["Professor Ink", "Good evening, and welcome to Deep Blue Jazz. I'm Professor Ink. I play four of the instruments you're about to hear."],
		["song", "jazz_1", "Last Ferry Home", "The Professor Ink Trio"],
		["Professor Ink", "Thank you. There are three of us in the trio. Two of them are me."],
		["song", "jazz_2", "The Octopus Tips Well", "Ink, Ink and Lou"],
		["Professor Ink", "That was Lou on the piano. Lou's a clam. You'd never know it."],
	]],
	["Squawk Talk", "107.7", [
		["Gil", "Squawk Talk, one oh seven point seven! All talk, no fish. I'm Gil Gannet."],
		["Marjorie", "And I'm Marjorie. I'm here to stop Gil from eating the microphone."],
		["Gil", "One time, Marjorie. Our big question today: is the sky fishing for us?"],
		["Marjorie", "Yes. Next question."],
		["Gil", "Let's go to the phones. Dennis is on line one, and he's calling from a boat."],
		["Dennis", "Hi Gil, long-time listener. I saw a hook come down out of a cloud with a sandwich on it."],
		["Gil", "And what did you do, Dennis?"],
		["Dennis", "Well, it was a good sandwich, Gil. I'm quite high up now."],
		["Marjorie", "Dennis, let go of the sandwich."],
		["Dennis", "I can see my house."],
		["Advert", "Tired of leaks? Try Plug! It's a cork! That's Plug, from the makers of Bigger Plug. Plug: it's in the hole."],
		["Gil", "Welcome back. It's time for the fish market report. Marjorie?"],
		["Marjorie", "Trout is up. Carp is down. Eel is behind you."],
		["Gil", "I hate this segment. Pat's on line two, and she has a tip about pirates."],
		["Pat", "They're pigs, Gil. The whole crew. I sold one a hat. He was very polite, and then he took my boat."],
		["Gil", "Did he pay for the hat?"],
		["Pat", "He did, actually. With my money."],
		["Advert", "This winter, come to Smouldering Rock! Warm sand! Lovely views! Do not touch the middle! Smouldering Rock: stay on the outside."],
		["Marjorie", "A listener asks what lives at the very bottom of the sea."],
		["Gil", "We're not allowed to answer that one, Marjorie. It listens."],
		["Marjorie", "It says hello."],
		["Gil", "That's all we've got time for. We'll be right back, because it's the only thing we know how to do."],
	]],
	["Your music", "", []],
]

var main: Node3D
var dials: Dictionary = {}  # player -> station, for every radio that's switched on
var heard: Dictionary = {}  # stations this screen has tuned in to, for the trophy

var _ahead: float = 0.0  # how far the host's clock is ahead of ours
var _sets: Dictionary = {}  # player -> what's playing out of their radio
var _shows: Dictionary = {}  # station -> [[stream, starts, name], ...] with the whole length last
var _songs: Array[String] = []  # your own files
var _at: int = -1
var _hush: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _mine() -> int:
	return int(dials.get(multiplayer.get_unique_id(), 0))


func _now() -> float:
	return Time.get_ticks_msec() * 0.001 + _ahead


static func title(station: int) -> String:
	var row: Array = STATIONS[station - 1]
	return row[0] if row[1] == "" else "%s %s" % [row[0], row[1]]


## What this player's radio is doing: [station, what's on], or an empty list when it's off.
func playing() -> Array:
	var station: int = _mine()
	if station == 0:
		return []
	if station == YOURS:
		return [title(station), _songs[_at].get_file().get_basename() if _at >= 0 and _at < _songs.size() else "Nothing in the folder"]
	var on_air: Array = _on_air(station)
	return [title(station), on_air[2]]


# ------------------------------------------------------------------ the dial

## Q: on, along the dial, and off again at the end of it.
func turn() -> void:
	var next: int = (_mine() + 1) % (STATIONS.size() + 1)
	main.sfx.play("tune" if next > 0 else "tick", 1.0 if next > 0 else 0.7)
	_ask_dial.rpc_id(1, next)


@rpc("any_peer", "call_local", "reliable")
func _ask_dial(station: int) -> void:
	var pid: int = main._from()
	if not main.hosting() or not main._srv.has(pid) or station < 0 or station > STATIONS.size() or not main.owns("tool", main.tools.RADIO):
		return
	_set_dial.rpc(pid, station, _now())


## Tells someone who just joined which radios are on.
func srv_welcome(pid: int) -> void:
	for other: int in dials:
		_set_dial.rpc_id(pid, other, dials[other], _now())


@rpc("authority", "call_local", "reliable")
func _set_dial(pid: int, station: int, clock: float) -> void:
	if not main.hosting():
		_ahead = clock - Time.get_ticks_msec() * 0.001
	if station > 0:
		dials[pid] = station
	else:
		dials.erase(pid)
	if not main.is_me(pid):
		return
	if station == 0:
		return
	if station == YOURS:
		look_for_songs()
		_at = -1
		if _songs.is_empty():
			main.hud.toast("Put MP3 or OGG files in your radio folder. Settings has a button that opens it", 0)
	else:
		heard[station] = true
		if heard.size() >= STATIONS.size() - 1:
			main.trophy("tuned")


## Everything off.
func clear() -> void:
	dials.clear()
	heard.clear()
	for pid: int in _sets.keys():
		_drop(pid)
	_hush = 0.0
	main.sfx.set_hush(0.0)


# ------------------------------------------------------------------ what's on

## A show laid end to end: where each part starts, and how long it all is.
func _show_of(station: int) -> Array:
	if _shows.has(station):
		return _shows[station]
	var out: Array = []
	var at: float = 0.0
	for part: Array in STATIONS[station - 1][2]:
		var stream: AudioStream = null
		var called: String = ""
		if part[0] == "song":
			var file: String = FOLDER + str(part[1]) + ".ogg"
			stream = load(file) if ResourceLoader.exists(file) else null
			called = "%s, by %s" % [part[2], part[3]]
		else:
			stream = main.voice._find(part[0], part[1])
			called = "%s is talking" % part[0] if part[0] != "Advert" else "Adverts"
		if stream != null:
			out.append([stream, at, called])
			at += stream.get_length() + GAP
	out.append(at)
	_shows[station] = out
	return out


## [stream, seconds into it, name] for this moment. The stream is null in the gaps.
func _on_air(station: int) -> Array:
	var show: Array = _show_of(station)
	var long: float = show[show.size() - 1]
	if long <= 0.0:
		return [null, 0.0, "Static"]
	# Every station is somewhere else in its show.
	var t: float = fposmod(_now() + station * 71.0, long)
	for i in range(show.size() - 2, -1, -1):
		if t >= float(show[i][1]):
			var into: float = t - float(show[i][1])
			var stream: AudioStream = show[i][0]
			return [stream if into < stream.get_length() - 0.05 else null, into, show[i][2]]
	return [null, 0.0, ""]


## Your own files, by name.
func look_for_songs() -> void:
	_songs.clear()
	DirAccess.make_dir_recursive_absolute(MINE)
	for file: String in DirAccess.get_files_at(MINE):
		if ["mp3", "ogg"].has(file.get_extension().to_lower()):
			_songs.append(MINE + "/" + file)
	_songs.sort()


func open_folder() -> void:
	DirAccess.make_dir_recursive_absolute(MINE)
	OS.shell_open(ProjectSettings.globalize_path(MINE))


static func open_song(file: String) -> AudioStream:
	if file.get_extension().to_lower() == "ogg":
		return AudioStreamOggVorbis.load_from_file(file)
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(file)
	if bytes.is_empty():
		return null
	var song: AudioStreamMP3 = AudioStreamMP3.new()
	song.data = bytes
	return song if song.get_length() > 0.0 else null


# ------------------------------------------------------------------ playing it

func _drop(pid: int) -> void:
	if _sets.has(pid):
		_sets[pid].player.queue_free()
		_sets.erase(pid)


func _process(delta: float) -> void:
	if main.phase == "menu":
		if not dials.is_empty() or not _sets.is_empty() or _hush > 0.0:
			clear()
		return
	for pid: int in _sets.keys():
		if not dials.has(pid) or not main.players.has(pid):
			_drop(pid)
	# Cutscenes, dreams and vaults are no place for a radio.
	var quiet: bool = main.cut != "" or main.phase == "dream" or main.phase == "vault"
	var near: float = 0.0
	for pid: int in dials:
		if not main.players.has(pid):
			continue
		var station: int = dials[pid]
		if main.is_me(pid):
			_play_mine(station, quiet)
			near = 1.0
		elif station != YOURS and _mine() == 0:
			near = maxf(near, _play_theirs(pid, station, quiet))
		else:
			# Two radios at once is just noise, and your own one wins.
			_drop(pid)
	if quiet:
		near = 0.0
	if not is_equal_approx(_hush, near):
		_hush = move_toward(_hush, near, delta * 1.6)
		main.sfx.set_hush(_hush)


func _play_mine(station: int, quiet: bool) -> void:
	var id: int = multiplayer.get_unique_id()
	if not _sets.has(id):
		var made: AudioStreamPlayer = AudioStreamPlayer.new()
		made.bus = &"Music"
		add_child(made)
		_sets[id] = {"player": made, "stream": null, "station": 0}
	var box: Dictionary = _sets[id]
	box.player.volume_db = -80.0 if quiet else LOUD
	if station != YOURS:
		_follow(box, station)
		return
	if box.station != YOURS:
		box.station = YOURS
		box.stream = null
		box.player.stop()
	if box.player.playing or _songs.is_empty():
		return
	# On to the next file, skipping any that won't open.
	for i in _songs.size():
		_at = (_at + 1) % _songs.size()
		var song: AudioStream = open_song(_songs[_at])
		if song != null:
			box.stream = song
			box.player.stream = song
			box.player.play()
			return
	_songs.clear()


## Somebody else's, coming from wherever they are. Returns how well you can hear it.
func _play_theirs(pid: int, station: int, quiet: bool) -> float:
	var me: Node3D = main.my_player()
	var them: Node3D = main.players[pid]
	var far: float = me.global_position.distance_to(them.global_position) if me != null else REACH
	if far > REACH:
		_drop(pid)
		return 0.0
	if not _sets.has(pid):
		var made: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		made.bus = &"Music"
		made.unit_size = 7.0
		made.max_distance = REACH
		add_child(made)
		_sets[pid] = {"player": made, "stream": null, "station": 0}
	var box: Dictionary = _sets[pid]
	box.player.global_position = them.global_position + Vector3(0, 1.2, 0)
	box.player.volume_db = -80.0 if quiet else LOUD
	_follow(box, station)
	return clampf(1.0 - far / REACH, 0.0, 1.0)


## Keeps one radio on what its station is playing right now.
func _follow(box: Dictionary, station: int) -> void:
	var air: Array = _on_air(station)
	if box.stream == air[0] and box.station == station:
		return
	box.stream = air[0]
	box.station = station
	if air[0] == null:
		box.player.stop()
		return
	box.player.stream = air[0]
	box.player.play(maxf(float(air[1]), 0.0))
