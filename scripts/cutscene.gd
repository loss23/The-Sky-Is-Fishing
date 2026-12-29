extends Node3D
## Plays short scenes with a camera of its own. Every screen plays its own copy, and the host says when to stop.
## A shot moves the camera from a to b while it looks from la to lb.
## If "on" is a node, a and b follow it. If "near" is a node, they turn with it too.

const Kit := preload("res://scripts/kit.gd")

var main: Node3D
var total: float = 0.0
var words: String = ""
var title: String = ""
var fade: float = 0.0  # how visible the words are right now
var playing: bool = false

var _shots: Array[Dictionary] = []
var _index: int = -1
var _age: float = 0.0
var _cues: Array = []  # [seconds from now, what]
var _cam: Camera3D


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.far = 420.0
	add_child(_cam)


func start(scene: String) -> void:
	_shots = _write(scene)
	total = 0.0
	for shot in _shots:
		total += float(shot.t)
	_index = -1
	_cues.clear()
	playing = not _shots.is_empty()
	if playing:
		_next_shot()
		_cam.make_current()


func stop() -> void:
	playing = false
	_cues.clear()
	words = ""
	title = ""


func _next_shot() -> void:
	_index += 1
	_age = 0.0
	var shot: Dictionary = _shots[_index]
	words = shot.get("words", "")
	title = shot.get("title", "")
	for cue: Array in shot.get("cues", []):
		_cues.append(cue.duplicate())
	_aim(shot, 0.0)


func _process(delta: float) -> void:
	if not playing:
		return
	for i in range(_cues.size() - 1, -1, -1):
		_cues[i][0] -= delta
		if _cues[i][0] <= 0.0:
			var what: String = _cues[i][1]
			_cues.remove_at(i)
			_cue(what)
	_age += delta
	var shot: Dictionary = _shots[_index]
	var length: float = shot.t
	fade = clampf(minf(_age * 2.0, (length - _age) * 2.5), 0.0, 1.0)
	if _age >= length:
		if _index < _shots.size() - 1:
			_next_shot()
			return
		fade = 0.0
	_aim(shot, clampf(_age / length, 0.0, 1.0))


func _aim(shot: Dictionary, k: float) -> void:
	k = smoothstep(0.0, 1.0, k)
	var a: Vector3 = _place(shot, "a")
	var b: Vector3 = _place(shot, "b")
	var at: Vector3 = a.lerp(b, k)
	var look: Vector3 = _target(shot.la).lerp(_target(shot.get("lb", shot.la)), k)
	if shot.get("home", false):
		# Glides into the player's own camera, so the cut back can't be seen.
		var me: Node3D = main.my_player()
		if me != null:
			var own: Transform3D = me.cam.global_transform
			at = a.lerp(own.origin, k)
			look = _target(shot.la).lerp(own.origin - own.basis.z * 12.0, k)
	if at.distance_to(look) < 0.05:
		return
	_cam.fov = float(shot.get("fov", 60.0))
	var up: Vector3 = Vector3.UP if absf((look - at).normalized().y) < 0.98 else Vector3.FORWARD
	_cam.look_at_from_position(at, look, up)


func _place(shot: Dictionary, key: String) -> Vector3:
	var spot: Vector3 = shot.get(key, shot.a)
	if shot.has("near"):
		return shot.near.global_transform.orthonormalized() * spot
	if shot.has("on"):
		return shot.on.global_position + spot
	return spot


## A fixed point, or [node, offset] for something that moves.
func _target(value: Variant) -> Vector3:
	if value is Array:
		return value[0].global_position + value[1]
	return value


func _cue(what: String) -> void:
	var world: Node3D = main.world
	match what:
		"roar":
			main.sfx.play("roar", 0.8)
		"deep_roar":
			main.sfx.play("roar", 0.55)
		"oink":
			main.sfx.play("roar", 1.8)
		"bolt":
			main.sfx.play("thunder")
			world.bolt(Vector3(randf_range(-6.0, 6.0), 0, 40.0))
		"deep_up":
			main.deep_show = true
		"peek":
			world.undertow.spot = Vector3(0, 0, 43)
			world.undertow.peek = true
			main.sfx.play("hooked", 0.5)
		"crash":
			main.sfx.play("boom", 0.6)
			world.splash(Vector3(world.angler.position.x, 0, world.angler.position.z), 6.0)
		"plop":
			main.sfx.play("plop", 0.7)
			world.ripple(Vector3(0, 0, 43), 4.0)
		"horn":
			main.sfx.play("horn", 0.9)
		"win":
			main.sfx.play("win")


# ------------------------------------------------------------------ the scenes

func _write(scene: String) -> Array[Dictionary]:
	var world: Node3D = main.world
	var beast: Node3D = world.angler
	var deep: Node3D = world.undertow
	var week: int = main.lap() + 1
	var shots: Array[Dictionary] = []
	match scene:
		"intro":
			var land: Dictionary = Kit.MAPS[world.map_index]
			shots = [
				{"t": 5.0, "a": Vector3(62, 17, 72), "b": Vector3(38, 9, 47), "la": Vector3(0, 4, 0), "fov": 55.0, "title": land.name, "words": land.about},
				{"t": 4.5, "a": Vector3(-10, 2.4, 29), "b": Vector3(-5, 1.9, 26), "la": Vector3(0, 1.4, 21), "lb": Vector3(0, 1.8, 15), "words": "You came for the fishing."},
				{"t": 5.5, "a": Vector3(0, 2.5, 11), "b": Vector3(0, 2.9, 8.5), "la": Vector3(0, 5, 30), "lb": [beast, Vector3(0, -1, 0)], "words": "So did something else.", "cues": [[2.4, "roar"]]},
				{"t": 4.0, "a": Vector3(5, 6.5, -3), "la": Vector3(0, 1, 0), "home": true, "words": "Fill the cooler. Mind the fire. Don't trust gifts."},
			]
		"sky_comes":
			# The same sum the game uses to steer it, since it hasn't set off yet.
			var turn: float = main.time_left * 0.11
			var out: Vector3 = Vector3(sin(turn), 0, cos(turn))
			var side: Vector3 = Vector3(out.z, 0, -out.x)
			shots = [
				{"t": 4.0, "a": out * 3.0 + Vector3(0, 2.6, 0), "b": out * 1.8 + Vector3(0, 2.3, 0), "la": out * 17.0 + Vector3(0, 34, 0), "lb": [beast, Vector3.ZERO], "words": "On the fifth night, the clouds open.", "cues": [[0.8, "bolt"]]},
				{"t": 4.5, "a": side * 25.0 + Vector3(0, 6, 0), "b": side * 20.0 + Vector3(0, 5, 0), "la": [beast, Vector3.ZERO], "words": "It wants to know who keeps stealing its bait."},
				{"t": 3.6, "on": beast, "a": out * -17.0 + Vector3(0, -5, 0), "b": out * -13.0 + Vector3(0, -3.5, 0), "la": [beast, Vector3(0, 0.5, 0)], "title": "The Big One", "words": "Aim at it and cast", "cues": [[0.4, "roar"]]},
				{"t": 2.5, "a": out * 4.0 + Vector3(0, 6, 0), "la": [beast, Vector3.ZERO], "home": true},
			]
		"sky_falls":
			var down: Vector3 = _flat(beast.position)
			var beside: Vector3 = Vector3(down.z, 0, -down.x)
			shots = [
				{"t": 3.6, "a": down * 20.0 + beside * 17.0 + Vector3(0, 5, 0), "b": down * 22.0 + beside * 14.0 + Vector3(0, 4.2, 0), "la": [beast, Vector3.ZERO], "words": "Down it comes.", "cues": [[0.8, "crash"]]},
				{"t": 5.0, "a": Vector3(10, 1.7, 25), "b": Vector3(6, 1.4, 28), "la": Vector3(0, 0.3, 43), "lb": Vector3(0, 0.8, 43), "fov": 50.0, "words": "The lake goes still. Almost.", "cues": [[0.6, "plop"], [1.6, "peek"]]},
				{"t": 4.2, "a": Vector3(-42, 12, -40), "b": Vector3(-34, 15, -46), "la": Vector3(0, 5, 0), "title": "Week %d complete" % week, "cues": [[0.2, "win"]]},
			]
		"wakes":
			var spot: Vector3 = main.undertow_spot()
			var away: Vector3 = _flat(spot)
			# A step to one side, clear of the dock lantern.
			var step: Vector3 = Vector3(away.z, 0, -away.x) * 3.2
			shots = [
				{"t": 4.5, "a": away * 19.0 + step + Vector3(0, 6, 0), "b": away * 24.0 + step + Vector3(0, 3, 0), "la": spot, "words": "The sky has gone quiet."},
				{"t": 5.0, "a": away * 26.0 + step + Vector3(0, 2.4, 0), "b": away * 23.0 + step + Vector3(0, 3.4, 0), "la": spot, "lb": spot + Vector3(0, 6, 0), "words": "But that splash woke something older.", "cues": [[0.2, "deep_up"]]},
				{"t": 3.8, "on": deep, "a": away * -17.0 + Vector3(0, 6, 0), "b": away * -14.0 + Vector3(0, 6.5, 0), "la": [deep, Vector3(0, 5, 0)], "title": "The Undertow", "words": "Week 2 begins", "cues": [[0.3, "deep_roar"]]},
				{"t": 3.0, "a": away * 14.0 + Vector3(0, 7, 0), "la": spot, "home": true},
			]
		"deep_comes":
			var here: Vector3 = main.undertow_spot()
			var toward: Vector3 = _flat(here)
			var across: Vector3 = Vector3(toward.z, 0, -toward.x)
			shots = [
				{"t": 4.6, "a": toward * 20.0 + across * 9.0 + Vector3(0, 3, 0), "b": toward * 23.0 + across * 5.0 + Vector3(0, 2.2, 0), "la": here, "lb": here + Vector3(0, 6, 0), "words": "It's done hiding.", "cues": [[0.1, "deep_up"], [0.4, "bolt"]]},
				{"t": 4.0, "on": deep, "a": toward * -20.0 + across * 8.0 + Vector3(0, 9, 0), "b": toward * -15.0 + across * 3.0 + Vector3(0, 7, 0), "la": [deep, Vector3(0, 5, 0)], "title": "The Undertow", "words": "It comes up somewhere new each time", "cues": [[0.3, "deep_roar"]]},
				{"t": 2.8, "a": toward * 12.0 + Vector3(0, 7, 0), "la": here, "home": true},
			]
		"deep_falls":
			var grave: Vector3 = deep.position
			var way: Vector3 = _flat(grave)
			shots = [
				{"t": 4.6, "a": way * 23.0 + Vector3(0, 5, 0), "b": way * 19.0 + Vector3(0, 6.5, 0), "la": Vector3(grave.x, 5, grave.z), "lb": Vector3(grave.x, 0, grave.z), "words": "The whirlpool closes over it.", "cues": [[0.2, "deep_roar"]]},
				{"t": 4.6, "a": Vector3(20, 3, -20), "b": Vector3(23, 4, -23), "la": Vector3(0, 12, 0), "lb": [beast, Vector3.ZERO], "words": "Up above, the clouds begin to move.", "cues": [[2.6, "roar"]]},
				{"t": 4.0, "a": Vector3(-42, 12, -40), "b": Vector3(-34, 15, -46), "la": Vector3(0, 5, 0), "title": "Week %d complete" % week, "cues": [[0.2, "win"]]},
			]
		"lost":
			shots = [
				{"t": 4.6, "a": Vector3(2.6, 3.2, 29), "b": Vector3(3.4, 3.4, 31), "la": Vector3(-1.2, 3.6, 24.8), "lb": Vector3(0, 3, 12), "words": "The last lantern goes out."},
				{"t": 5.0, "a": Vector3(14, 2.4, 16), "b": Vector3(17, 3.2, 19), "la": Vector3(0, 6, 0), "lb": [beast, Vector3.ZERO], "words": "Something below rolls over and goes back to sleep." if main.undertow_week() else "High above, a line is reeled back in."},
			]
		"vault":
			var pig: Node3D = world.piggy.figure()
			shots = [
				{"t": 4.4, "a": Vector3(3, 151.2, 15), "b": Vector3(2, 152.4, 12.5), "la": Vector3(0, 150.2, 8), "lb": Vector3(0, 154.5, 0), "words": "The map led here."},
				{"t": 4.0, "near": pig, "a": Vector3(-6, 3.5, -15), "b": Vector3(-3, 4.5, -13), "la": [pig, Vector3(0, 5, 0)], "title": "Captain Oinkbeard", "words": "Undefeated. Unopened.", "cues": [[0.4, "oink"]]},
				{"t": 2.6, "a": Vector3(0, 158, 12), "la": Vector3(0, 154, 0), "home": true, "words": "Hook the coin slot on his back."},
			]
	return shots


func _flat(v: Vector3) -> Vector3:
	var flat: Vector3 = Vector3(v.x, 0, v.z)
	return flat.normalized() if flat.length() > 0.1 else Vector3(0, 0, 1)
