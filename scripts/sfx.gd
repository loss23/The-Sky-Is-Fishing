extends Node
## Every sound effect and both music loops are made in code. Only the voices are recordings: see voice.gd.

const RATE: int = 22050
const MUSIC_RATE: int = 16000

var _sounds: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _music: AudioStreamPlayer
var _motor: AudioStreamPlayer
var _songs: Dictionary = {}
var _mood: String = "calm"
var _shanty: bool = false
var _wet: bool = false
var _mix: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	for bus: String in ["Sounds", "Music"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	_sounds["cast"] = _tone([[900.0, 250.0, 0.22]], 0.25, 0.6)
	_sounds["plop"] = _tone([[500.0, 120.0, 0.16]], 0.4, 0.15)
	_sounds["bite"] = _tone([[880.0, 880.0, 0.07], [1320.0, 1320.0, 0.14]], 0.5, 0.0)
	_sounds["catch"] = _tone([[523.0, 523.0, 0.09], [659.0, 659.0, 0.09], [784.0, 784.0, 0.2]], 0.45, 0.0)
	_sounds["bank"] = _tone([[988.0, 988.0, 0.07], [1319.0, 1319.0, 0.28]], 0.4, 0.0)
	_sounds["buy"] = _tone([[660.0, 660.0, 0.06], [880.0, 880.0, 0.06], [1100.0, 1100.0, 0.18]], 0.4, 0.0)
	_sounds["snap"] = _tone([[300.0, 80.0, 0.2]], 0.5, 0.5)
	_sounds["grab"] = _tone([[400.0, 900.0, 0.25]], 0.4, 0.0)
	_sounds["tick"] = _tone([[1500.0, 1500.0, 0.04]], 0.3, 0.0)
	_sounds["hooked"] = _tone([[220.0, 200.0, 0.18], [160.0, 90.0, 0.5]], 0.6, 0.1)
	_sounds["free"] = _tone([[600.0, 1200.0, 0.18], [1200.0, 1200.0, 0.15]], 0.4, 0.0)
	_sounds["eaten"] = _tone([[180.0, 60.0, 0.5], [90.0, 50.0, 0.4]], 0.7, 0.25)
	_sounds["roar"] = _tone([[110.0, 70.0, 0.5], [75.0, 45.0, 0.9]], 0.9, 0.35)
	_sounds["thunder"] = _tone([[90.0, 40.0, 1.3]], 0.9, 0.85)
	_sounds["boom"] = _tone([[160.0, 40.0, 0.5]], 0.9, 0.6)
	_sounds["fire"] = _tone([[200.0, 420.0, 0.45]], 0.4, 0.75)
	_sounds["quack"] = _tone([[620.0, 480.0, 0.09], [600.0, 430.0, 0.12]], 0.4, 0.12)
	_sounds["gull"] = _tone([[1500.0, 1050.0, 0.16], [1600.0, 1000.0, 0.22]], 0.3, 0.08)
	_sounds["chomp"] = _tone([[240.0, 60.0, 0.12], [140.0, 40.0, 0.3]], 0.8, 0.5)
	_sounds["horn"] = _tone([[392.0, 392.0, 0.2], [523.0, 523.0, 0.45]], 0.45, 0.0)
	_sounds["win"] = _tone([[523.0, 523.0, 0.14], [659.0, 659.0, 0.14], [784.0, 784.0, 0.14], [1047.0, 1047.0, 0.7]], 0.5, 0.0)
	_sounds["tune"] = _tone([[500.0, 1700.0, 0.1], [1500.0, 700.0, 0.09], [800.0, 1100.0, 0.1]], 0.35, 0.72)
	_sounds["splash"] = _tone([[300.0, 100.0, 0.35]], 0.35, 0.9)
	for i in 14:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = &"Sounds"
		add_child(p)
		_pool.append(p)
	var water: AudioStreamPlayer = AudioStreamPlayer.new()
	water.stream = _water_loop()
	water.volume_db = -22.0
	water.bus = &"Sounds"
	add_child(water)
	water.play()
	_motor = AudioStreamPlayer.new()
	_motor.stream = _motor_loop()
	_motor.bus = &"Sounds"
	add_child(_motor)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -13.0
	_music.bus = &"Music"
	add_child(_music)
	_compose()


func play(key: String, pitch: float = 1.0) -> void:
	if not _sounds.has(key):
		return
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _sounds[key]
	p.pitch_scale = pitch
	p.volume_db = -6.0
	p.play()


## 0 is off. Pitch and volume rise with speed.
func set_motor(power: float) -> void:
	if power <= 0.0:
		if _motor.playing:
			_motor.stop()
		return
	_motor.pitch_scale = 0.6 + power * 0.7
	_motor.volume_db = lerpf(-28.0, -15.0, clampf(power, 0.0, 1.0))
	if not _motor.playing:
		_motor.play()


func _motor_loop() -> AudioStreamWAV:
	var count: int = 22050
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t: float = float(i) / float(count)
		var s: float = sin(TAU * 60.0 * t) * 0.5 + sin(TAU * 120.0 * t) * 0.3 + sin(TAU * 181.0 * t) * 0.15
		s *= 0.7 + 0.3 * sin(TAU * 30.0 * t)
		data.encode_s16(i * 2, int(s * 26000.0))
	var w: AudioStreamWAV = _wav(data, RATE)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = count
	return w


## 0 is silent, 1 is the normal loudness.
func set_volume(bus: String, amount: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_mute(index, amount < 0.01)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(amount, 0.01)))


## Everything sounds far away with your head under water.
func set_under(wet: bool) -> void:
	if wet == _wet:
		return
	_wet = wet
	for bus: String in ["Sounds", "Music"]:
		var index: int = AudioServer.get_bus_index(bus)
		if AudioServer.get_bus_effect_count(index) == 0:
			var muffle: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
			muffle.cutoff_hz = 900.0 if bus == "Music" else 1800.0
			AudioServer.add_bus_effect(index, muffle)
		AudioServer.set_bus_effect_enabled(index, 0, wet)


func set_mood(mood: String) -> void:
	if mood == _mood and _music.playing:
		return
	_mood = mood
	if _shanty:
		return
	if _songs.has(mood):
		_music.stream = _songs[mood]
		_music.play()


## Makes room for a radio: 0 is the game's own music as usual, 1 is none of it.
func set_hush(amount: float) -> void:
	_music.volume_db = -13.0 + linear_to_db(maxf(1.0 - amount, 0.0001))


## The gramophone takes over from whatever was playing.
func set_shanty(on: bool) -> void:
	if on and not _songs.has("shanty"):
		return
	if on == _shanty:
		return
	_shanty = on
	var song: String = "shanty" if on else _mood
	if _songs.has(song):
		_music.stream = _songs[song]
		_music.play()


## Both loops are written a few notes per frame, so the game doesn't freeze while it starts.
func _compose() -> void:
	# Each bar is [bass, chord notes] in semitones from A3.
	var calm: Array = [[-12, [0, 4, 7, 11]], [-7, [5, 9, 12, 16]], [-15, [-3, 0, 4, 9]], [-5, [2, 7, 11, 14]]]
	var tense: Array = [[-12, [0, 3, 7, 12]], [-12, [0, 3, 8, 12]], [-14, [-2, 3, 7, 10]], [-13, [-1, 2, 7, 11]]]
	_songs["calm"] = await _song(calm, 0.32, [0, 2, 1, 3, 2, 1, 3, 2], 0.9)
	if _mood == "calm":
		set_mood("calm")
	_songs["tense"] = await _song(tense, 0.19, [0, 1, 2, 0, 3, 2, 1, 2], 0.35)
	if _mood == "tense":
		_music.stop()
		set_mood("tense")
	# Something with a swing to it, for the gramophone.
	var shanty: Array = [[-12, [0, 7, 12, 16]], [-7, [5, 9, 12, 17]], [-12, [0, 7, 12, 16]], [-5, [2, 7, 11, 14]], [-15, [-3, 4, 9, 12]], [-7, [5, 9, 12, 17]], [-5, [2, 7, 11, 17]], [-12, [0, 4, 7, 12]]]
	_songs["shanty"] = await _song(shanty, 0.15, [3, 2, 1, 2, 3, 1, 2, 0], 0.4)


func _song(bars: Array, step: float, order: Array, ring_time: float) -> AudioStreamWAV:
	var per_bar: int = 16
	var total: int = int(bars.size() * per_bar * step * MUSIC_RATE)
	_mix = PackedFloat32Array()
	_mix.resize(total)
	for b in bars.size():
		var bar: Array = bars[b]
		var chord: Array = bar[1]
		var start: int = int(b * per_bar * step * MUSIC_RATE)
		for half in 2:
			_note(start + int(half * 8 * step * MUSIC_RATE), 220.0 * pow(2.0, float(bar[0]) / 12.0), 7.0 * step, 0.3)
		await get_tree().process_frame
		for s in per_bar:
			if s % 8 == 7 and b % 2 == 0:
				continue
			var pick: int = order[s % order.size()]
			var lift: float = 12.0 if s >= 8 else 0.0
			var freq: float = 220.0 * pow(2.0, (float(chord[pick]) + lift) / 12.0)
			_note(start + int(s * step * MUSIC_RATE), freq, ring_time, 0.16 if s % 4 != 0 else 0.22)
			if s % 2 == 1:
				await get_tree().process_frame
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	for i in total:
		data.encode_s16(i * 2, int(clampf(_mix[i], -1.0, 1.0) * 32000.0))
		if i % 12000 == 11999:
			await get_tree().process_frame
	var w: AudioStreamWAV = _wav(data, MUSIC_RATE)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = total
	return w


## Adds one plucked note. Tails wrap round to the start so the loop has no seam.
func _note(at: int, freq: float, seconds: float, volume: float) -> void:
	var count: int = int(seconds * MUSIC_RATE)
	var size: int = _mix.size()
	var turn: float = TAU * freq / MUSIC_RATE
	for i in count:
		var k: float = float(i) / float(count)
		var env: float = minf(i / 60.0, 1.0) * (1.0 - k) * (1.0 - k)
		_mix[(at + i) % size] += (sin(turn * i) + sin(turn * i * 2.0) * 0.35 * (1.0 - k)) * env * volume


## Each part is [start frequency, end frequency, seconds]. noise is 0-1.
func _tone(parts: Array, volume: float, noise: float) -> AudioStreamWAV:
	var data: PackedByteArray = PackedByteArray()
	var phase: float = 0.0
	for part: Array in parts:
		var f0: float = part[0]
		var f1: float = part[1]
		var count: int = int(float(part[2]) * RATE)
		var base: int = data.size()
		data.resize(base + count * 2)
		for i in count:
			var k: float = float(i) / float(count)
			phase += lerpf(f0, f1, k) / RATE
			var s: float = sin(phase * TAU) * 0.8 + sin(phase * TAU * 2.0) * 0.2
			s = lerpf(s, randf_range(-1.0, 1.0), noise)
			var env: float = minf(k * 30.0, 1.0) * pow(1.0 - k, 1.5)
			data.encode_s16(base + i * 2, int(clampf(s * env * volume, -1.0, 1.0) * 32000.0))
	return _wav(data, RATE)


func _water_loop() -> AudioStreamWAV:
	var count: int = RATE * 4
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var low: float = 0.0
	for i in count:
		low += (randf_range(-1.0, 1.0) - low) * 0.06
		var swell: float = 0.6 + 0.4 * sin(TAU * float(i) / float(count) * 2.0)
		data.encode_s16(i * 2, int(clampf(low * swell * 2.0, -1.0, 1.0) * 32000.0))
	var w: AudioStreamWAV = _wav(data, RATE)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = count
	return w


func _wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w
