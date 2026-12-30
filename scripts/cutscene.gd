extends Node3D
## Plays short scenes with a camera of its own. Every screen plays its own copy, and the host says when to stop.
## A shot moves the camera from a to b while it looks from la to lb.
## "cast" puts out people and props, and "beast" sends the Big One somewhere.
## If "on" is a node, a and b follow it. If "near" is a node, they turn with it too.

const Kit := preload("res://scripts/kit.gd")
const Cast := preload("res://scripts/cast.gd")

var main: Node3D
var total: float = 0.0
var words: String = ""
var who: String = ""  # who is saying it, or nothing for the narrator
var title: String = ""
var fade: float = 0.0  # how visible the words are right now
var playing: bool = false
var steers: bool = false  # this scene has taken hold of the Big One
var beast_goal: Vector3 = Vector3.ZERO
var troupe: Node3D  # the story's people and props

var _shots: Array[Dictionary] = []
var _index: int = -1
var _age: float = 0.0
var _cues: Array = []  # [seconds from now, what]
var _cam: Camera3D


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.far = 420.0
	add_child(_cam)
	troupe = Cast.new()
	add_child(troupe)


func start(scene: String) -> void:
	_shots = _write(scene)
	steers = false
	total = 0.0
	for shot in _shots:
		# Nobody gets cut off. Everyone has the same recordings, so every screen still agrees on the time.
		var line: Array = split(shot.get("words", ""))
		shot.t = maxf(float(shot.t), main.voice.length_of(line[0], line[1]) + 0.7)
		total += float(shot.t)
	_index = -1
	_cues.clear()
	playing = not _shots.is_empty()
	if playing:
		_next_shot()
		_cam.make_current()


func stop() -> void:
	playing = false
	steers = false
	_cues.clear()
	troupe.strike(main.nell_is_back())
	words = ""
	who = ""
	title = ""
	main.voice.hush()


## "Nell: Go on." becomes ["Nell", "Go on."]. Lines with nobody in front belong to the narrator.
static func split(line: String) -> Array:
	return ["Nell", line.trim_prefix("Nell: ")] if line.begins_with("Nell: ") else ["", line]


func _next_shot() -> void:
	_index += 1
	_age = 0.0
	var shot: Dictionary = _shots[_index]
	var line: Array = split(shot.get("words", ""))
	who = line[0]
	words = line[1]
	if words != "":
		main.voice.say(who, words)
	title = shot.get("title", "")
	for cue: Array in shot.get("cues", []):
		_cues.append(cue.duplicate())
	troupe.dress(shot.get("cast", []), main.nell_is_back())
	if shot.has("beast_from"):
		main.world.angler.position = shot.beast_from
	steers = shot.has("beast")
	if steers:
		beast_goal = shot.beast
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
	troupe.move(shot.get("cast", []), k)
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
		"lamp":
			main.sfx.play("bank")
			world.set_lamp(true)
		"lamp_out":
			world.set_lamp(false)
		"heron_up":
			main.heron_show = true
		"heron_go":
			main.heron_show = false
		"screech":
			main.sfx.play("gull", 0.4)
		"stab":
			main.sfx.play("gull", 0.45)
			main.start_beak(Vector3(0, 0.6, 23.0), 1.4)
			world.add_mark(Vector3(0, 0.6, 23.0), 1.4, 4)
		"blink":
			troupe.blink()
		"eyes":
			world.sleeper.awake = true
		"sink":
			world.sleeper.reset()
			world.sleeper.awake = true
			world.sleeper.sinking = true
		"surge":
			main.sfx.play("boom", 0.8)
			world.splash(Vector3(0, 0, 44), 5.0)
			main.sky_home = true
		"tug":
			main.sfx.play("hooked", 0.6)
			world.splash(Vector3(6, 0, 40), 1.4)
		"drip":
			main.sfx.play("plop", 0.8)
			world.splash(Vector3(0.2, 0, 26.0), 1.2)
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
	var bird: Node3D = world.heron.torso()
	var week: int = 4 if main.free_play() else main.lap() + 1
	var paged: bool = main.crew.get("pig_done", false)  # already has the other half of the letter
	var shots: Array[Dictionary] = []
	# Places Nell stands, and where a camera looks to see her face.
	var dock: Vector3 = Vector3(0.2, 0.65, 21.5)
	var tower: Vector3 = Vector3(Cast.NELL_HOME.x, world.height(Cast.NELL_HOME.x, Cast.NELL_HOME.z), Cast.NELL_HOME.z)
	var fireside: Vector3 = Vector3(-7.0, world.height(-7.0, -5.1), -5.1)
	var by_dock: Dictionary = {"t": 5.0, "a": Vector3(0.7, 2.3, 17.4), "b": Vector3(0.4, 2.1, 18.4), "la": dock + Vector3(0, 1.3, 0), "fov": 48.0, "cast": [["nell", dock, dock, Vector3(0.4, 0, 18)]]}
	var by_tower: Dictionary = {"t": 5.0, "a": Vector3(-0.4, 2.3, 6.0), "b": Vector3(0.3, 2.0, 6.5), "la": tower + Vector3(0, 1.3, 0), "fov": 48.0, "cast": [["nell", tower, tower, Vector3(0, 0, 6.3)]]}
	var by_fire: Dictionary = {"t": 5.0, "a": Vector3(-3.2, 2.4, -2.2), "b": Vector3(-3.6, 2.2, -2.5), "la": fireside + Vector3(0, 1.2, 0), "fov": 48.0, "cast": [["nell", fireside, fireside, Vector3(-3.4, 0, -2.4)]]}
	# A bottle and its letter, close up at the end of the dock.
	var note: Vector3 = Vector3(0.1, 0.7, 22.0)
	var letter: Dictionary = {"t": 5.4, "a": Vector3(0.5, 1.75, 19.9), "b": Vector3(0.35, 1.6, 20.3), "la": note + Vector3(0.1, 0.45, 0), "fov": 42.0, "cast": [["bottle", note + Vector3(0.62, 0, 0), note + Vector3(0.62, 0, 0)], ["page", note + Vector3(-0.1, 0.55, 0), note + Vector3(-0.1, 0.6, 0), Vector3(0.4, 0, 20)]]}
	var glide: Dictionary = {"t": 3.6, "a": Vector3(4.5, 6.5, -3), "la": Vector3(0, 1.5, 6), "home": true}
	match scene:
		"intro":
			var land: Dictionary = Kit.MAPS[world.map_index]
			shots = [
				{"t": 5.0, "a": Vector3(62, 17, 72), "b": Vector3(38, 9, 47), "la": Vector3(0, 4, 0), "fov": 55.0, "title": land.name, "words": "A letter arrived. It said: the light is out. Bring a rod."},
				{"t": 5.0, "a": Vector3(-1.5, 5.5, 2.5), "b": Vector3(-1.0, 4.6, 3.5), "la": Vector3(4.6, 3.0, 9.6), "lb": Vector3(4.6, 7.0, 9.6), "words": "It was signed by Nell Marrow, the lighthouse keeper."},
				{"t": 4.5, "a": Vector3(-10, 2.4, 29), "b": Vector3(-5, 1.9, 26), "la": Vector3(0, 1.4, 21), "lb": Vector3(0, 1.8, 15), "words": "Nell Marrow vanished thirty years ago."},
				{"t": 5.5, "a": Vector3(0, 2.5, 11), "b": Vector3(0, 2.9, 8.5), "la": Vector3(0, 5, 30), "lb": [beast, Vector3(0, -1, 0)], "words": "Nobody mentioned what lives above the clouds.", "cues": [[2.4, "roar"]]},
				{"t": 4.4, "a": Vector3(5, 6.5, -3), "la": Vector3(0, 1, 0), "home": true, "words": "The lanterns burn fish oil. Fill the cooler to keep them lit."},
			]
		"tale_2":
			var over: Vector3 = Vector3(0.3, 0, 22.6)
			shots = [
				{"t": 5.4, "a": Vector3(3.6, 2.4, 15.0), "b": Vector3(2.6, 2.2, 16.0), "la": over + Vector3(0, 7, 0), "lb": over + Vector3(0, 2.0, 0), "title": Kit.STORY[1][0], "words": "On the second morning, a line comes down through the fog.", "cast": [["line", over + Vector3(0, 12, 0), over + Vector3(0, 2.1, 0)], ["bottle", over + Vector3(0.1, 11.2, 0), over + Vector3(0.1, 1.3, 0)]]},
				_with(letter, {"words": "Nell: It took me the night I let the lamp go dark."}),
				_with(glide, {"words": "Thirty years up there, and she's still writing."}),
			]
		"tale_3":
			shots = [
				{"t": 4.6, "a": Vector3(-0.6, 3.4, 15.0), "b": Vector3(-0.3, 2.7, 17.0), "la": Vector3(0, 4, 30), "lb": note + Vector3(0.6, 0.6, 0), "title": Kit.STORY[2][0], "words": "The next bottle comes with the storm.", "cues": [[0.6, "bolt"]], "cast": [["bottle", note + Vector3(0.62, 0, 0), note + Vector3(0.62, 0, 0)]]},
				_with(letter, {"words": "Nell: It isn't hungry. Everything it catches, it throws back."}),
				{"t": 5.0, "a": Vector3(0, 2.5, 11), "b": Vector3(0, 2.9, 9), "la": Vector3(0, 14, 30), "lb": [beast, Vector3.ZERO], "beast_from": Vector3(0, 33, 30), "beast": Vector3(0, 25, 32), "words": "Nell: Thirty years I've watched it. It has never kept a thing.", "cues": [[2.0, "bolt"]]},
				_with(glide, {"words": "Then what is it fishing for?"}),
			]
		"tale_4":
			var hole: Vector3 = Vector3(6, 0, 40)
			shots = [
				{"t": 5.0, "a": Vector3(1.5, 3.4, 27.5), "b": Vector3(2.5, 2.6, 29.5), "la": hole + Vector3(0, 7, 0), "lb": hole + Vector3(0, 1, 0), "title": Kit.STORY[3][0], "words": "On the fourth day, its line goes past the bottom of the lake.", "cues": [[3.3, "tug"]], "cast": [["line", hole + Vector3(0, 13, 0), hole + Vector3(0, -3, 0)]]},
				{"t": 4.4, "a": Vector3(2.8, 1.4, 32), "b": Vector3(3.4, 1.2, 33.5), "la": hole + Vector3(0, 0.6, 0), "words": "Something down there pulls back.", "cues": [[0.8, "tug"], [1.7, "tug"], [2.2, "deep_roar"]], "cast": [["line", hole + Vector3(-0.6, -3, 0), hole + Vector3(1.4, -8, 1)]]},
				_with(letter, {"words": "Nell: It's coming down tomorrow. When it does, you must ..."}),
				_with(glide, {"words": "You already have the other half of that page." if paged else "The rest of the page is torn off."}),
			]
		"sky_comes":
			# The same sum the game uses to steer it, since it hasn't set off yet.
			var turn: float = main.time_left * 0.11
			var out: Vector3 = Vector3(sin(turn), 0, cos(turn))
			var side: Vector3 = Vector3(out.z, 0, -out.x)
			var first: String = "On the fifth night, the clouds open."
			var second: String = "You must what? There's no time to look for the rest of the page."
			if paged:
				second = "Nell's page said not to hurt it. It isn't slowing down."
			if week > 1:
				first = "The clouds open. This time, it's wagging its tail."
				second = "Nell: It just likes a good fight. Go on."
			shots = [
				{"t": 4.0, "a": out * 3.0 + Vector3(0, 2.6, 0), "b": out * 1.8 + Vector3(0, 2.3, 0), "la": out * 17.0 + Vector3(0, 34, 0), "lb": [beast, Vector3.ZERO], "words": first, "cues": [[0.8, "bolt"]]},
				{"t": 4.8, "a": side * 25.0 + Vector3(0, 6, 0), "b": side * 20.0 + Vector3(0, 5, 0), "la": [beast, Vector3.ZERO], "words": second},
				{"t": 3.6, "on": beast, "a": out * -17.0 + Vector3(0, -5, 0), "b": out * -13.0 + Vector3(0, -3.5, 0), "la": [beast, Vector3(0, 0.5, 0)], "title": "The Big One", "words": "Aim at it and cast.", "cues": [[0.4, "roar"]]},
				{"t": 2.5, "a": out * 4.0 + Vector3(0, 6, 0), "la": [beast, Vector3.ZERO], "home": true},
			]
		"sky_falls":
			var down: Vector3 = _flat(beast.position)
			var beside: Vector3 = Vector3(down.z, 0, -down.x)
			var crash: Dictionary = {"t": 3.6, "a": down * 20.0 + beside * 17.0 + Vector3(0, 5, 0), "b": down * 22.0 + beside * 14.0 + Vector3(0, 4.2, 0), "la": [beast, Vector3.ZERO], "words": "Down it comes.", "cues": [[0.8, "crash"]]}
			var climb: Dictionary = {"t": 5.4, "a": Vector3(7.5, 2.2, 14), "b": Vector3(6.5, 2.6, 15), "la": Vector3(0, 2, 44), "lb": [beast, Vector3.ZERO], "beast_from": Vector3(0, -12, 44), "beast": Vector3(0, 30, 36), "cues": [[0.1, "surge"]]}
			var stir: Dictionary = {"t": 5.0, "a": Vector3(10, 1.7, 25), "b": Vector3(6, 1.4, 28), "la": Vector3(0, 0.3, 43), "lb": Vector3(0, 0.8, 43), "fov": 50.0, "cues": [[0.6, "plop"], [1.4, "peek"]]}
			var ladder: Vector3 = Vector3(0.2, 0.65, 24.3)
			shots = [
				crash,
				_with(by_dock, {"t": 4.6, "words": "Somebody climbs out of the lake. It was carrying her.", "cast": [["nell", ladder, dock, Vector3(0.4, 0, 18)]], "cues": [[0.1, "drip"]]}),
				_with(by_dock, {"a": Vector3(0.5, 2.15, 18.6), "b": Vector3(0.4, 2.1, 18.9), "fov": 40.0, "words": "Nell: Nell Marrow. You weren't supposed to hurt it."}),
				_with(climb, {"words": "Nell: It saw your lanterns. It was bringing me home."}),
				_with(stir, {"words": "Nell: And it was the only thing holding the other one down."}),
			]
			shots.append({"t": 4.2, "a": Vector3(-42, 12, -40), "b": Vector3(-34, 15, -46), "la": Vector3(0, 5, 0), "title": "Week %d complete" % week, "cues": [[0.2, "win"]]})
		"wakes":
			var spot: Vector3 = main.undertow_spot()
			var away: Vector3 = _flat(spot)
			# A step to one side, clear of the dock lantern.
			var step: Vector3 = Vector3(away.z, 0, -away.x) * 3.2
			shots = [
				_with(by_fire, {"title": Kit.STORY[5][0], "words": "Nell: There was a village here once, before the lake."}),
				_with(by_fire, {"t": 5.0, "a": Vector3(-4.4, 1.9, -3.0), "b": Vector3(-4.7, 1.85, -3.3), "fov": 42.0, "words": "Nell: The Undertow took it in one night. The Big One has fished for it ever since."}),
				{"t": 5.0, "a": away * 26.0 + step + Vector3(0, 2.4, 0), "b": away * 23.0 + step + Vector3(0, 3.4, 0), "la": spot, "lb": spot + Vector3(0, 6, 0), "words": "Nell: Now it's hurt, and nobody's holding the line.", "cues": [[0.2, "deep_up"]]},
				{"t": 3.8, "on": deep, "a": away * -17.0 + Vector3(0, 6, 0), "b": away * -14.0 + Vector3(0, 6.5, 0), "la": [deep, Vector3(0, 5, 0)], "title": "The Undertow", "words": "Week 2 begins", "cues": [[0.3, "deep_roar"]]},
				{"t": 3.0, "a": away * 14.0 + Vector3(0, 7, 0), "la": spot, "home": true},
			]
		"tale_7":
			var post: Vector3 = Vector3(0.4, 0.65, 23.0)
			shots = [
				{"t": 5.2, "a": Vector3(0.8, 2.3, 18.4), "b": Vector3(0.6, 2.2, 19.2), "la": Vector3(-0.4, 2.5, 24), "fov": 50.0, "title": Kit.STORY[6][0], "words": "Nell: It hates the light. That's what the lanterns are for.", "cast": [["nell", post, post, Vector3(0.6, 0, 19)]]},
				{"t": 5.0, "a": Vector3(5, 1.8, 27), "b": Vector3(4, 1.5, 29), "la": Vector3(0, 0.3, 43), "fov": 50.0, "words": "Nell: The night mine went out, it came for me.", "cues": [[0.5, "plop"], [1.0, "peek"]]},
				_with(glide, {"words": "Nell: The Big One got there first."}),
			]
		"tale_8":
			shots = [
				{"t": 5.2, "a": Vector3(-7, 2.4, 20), "b": Vector3(-6, 2.2, 22), "la": Vector3(1, 8, 36), "lb": Vector3(1, 1.5, 36), "title": Kit.STORY[7][0], "words": "Nell: Those hooks were never meant for us.", "cues": [[0.5, "bolt"], [4.2, "tug"]], "cast": [["line", Vector3(6, 13, 40), Vector3(6, -1, 40)], ["line2", Vector3(-3, 17, 36), Vector3(-3, 0.6, 36)], ["line3", Vector3(1, 20, 33), Vector3(1, 1.6, 33)]]},
				{"t": 5.4, "a": Vector3(0, 2.5, 11), "b": Vector3(0, 2.9, 9), "la": Vector3(0, 14, 30), "lb": [beast, Vector3.ZERO], "beast_from": Vector3(0, 33, 30), "beast": Vector3(0, 25, 32), "words": "Nell: It held me up there, out of reach, and looked for a light to land by."},
				_with(by_dock, {"t": 4.4, "words": "Nell: It looked for thirty years. Then you lit one."}),
				_with(glide, {"t": 3.0}),
			]
		"tale_9":
			shots = [
				{"t": 5.0, "a": Vector3(0, 2.5, 11), "b": Vector3(0, 2.9, 9), "la": Vector3(0, 14, 30), "lb": [beast, Vector3.ZERO], "beast_from": Vector3(0, 33, 30), "beast": Vector3(0, 25, 32), "title": Kit.STORY[8][0], "words": "It's still up there, still fishing, and its line is shaking.", "cues": [[1.6, "roar"]]},
				_with(by_fire, {"words": "Nell: It can't lift the Undertow alone. Not anymore."}),
				_with(by_fire, {"t": 4.4, "a": Vector3(-4.4, 1.9, -3.0), "b": Vector3(-4.7, 1.85, -3.3), "fov": 42.0, "words": "Nell: But I did ask for somebody with a rod."}),
				_with(glide, {"words": "Tomorrow, hook it and don't let go."}),
			]
		"deep_comes":
			var here: Vector3 = main.undertow_spot()
			var toward: Vector3 = _flat(here)
			var across: Vector3 = Vector3(toward.z, 0, -toward.x)
			if week == 2:
				shots = [
					_with(by_tower, {"t": 4.8, "words": "Nell: I'll light the lamp. You bring it up.", "cues": [[0.0, "lamp_out"]]}),
					{"t": 4.0, "a": Vector3(-1.5, 5.0, 2.5), "b": Vector3(-2.5, 7.5, 1.0), "la": Vector3(4.6, 4.0, 9.6), "lb": Vector3(4.6, 8.8, 9.6), "words": "For the first time in thirty years, the lighthouse is lit.", "cues": [[1.7, "lamp"]]},
				]
			shots.append({"t": 4.6, "a": toward * 20.0 + across * 9.0 + Vector3(0, 3, 0), "b": toward * 23.0 + across * 5.0 + Vector3(0, 2.2, 0), "la": here, "lb": here + Vector3(0, 6, 0), "words": "It's done hiding." if week == 2 else "It found another way up.", "cues": [[0.1, "deep_up"], [0.4, "bolt"]]})
			shots.append({"t": 4.0, "on": deep, "a": toward * -20.0 + across * 8.0 + Vector3(0, 9, 0), "b": toward * -15.0 + across * 3.0 + Vector3(0, 7, 0), "la": [deep, Vector3(0, 5, 0)], "title": "The Undertow", "words": "It comes up somewhere new each time.", "cues": [[0.3, "deep_roar"]]})
			shots.append({"t": 2.8, "a": toward * 12.0 + Vector3(0, 7, 0), "la": here, "home": true})
		"deep_falls":
			var grave: Vector3 = deep.position
			var way: Vector3 = _flat(grave)
			shots = [
				{"t": 4.6, "a": way * 23.0 + Vector3(0, 5, 0), "b": way * 19.0 + Vector3(0, 6.5, 0), "la": Vector3(grave.x, 5, grave.z), "lb": Vector3(grave.x, 0, grave.z), "words": "The Undertow goes down, and the whirlpool closes over it.", "cues": [[0.2, "deep_roar"]]},
			]
			var gift: Vector3 = Vector3(0.1, 0, 23.4)
			var watcher: Array = ["nell", dock, dock, Vector3(0.1, 0, 30)]
			shots.append({"t": 5.4, "a": Vector3(5, 2.4, 12), "b": Vector3(4.4, 2.4, 13.5), "la": Vector3(0, 14, 36), "lb": [beast, Vector3(0, -3, 0)], "beast_from": Vector3(0, 40, 42), "beast": Vector3(0, 21, 42), "words": "The clouds open. Nobody reaches for a rod.", "cues": [[2.6, "roar"]], "cast": [watcher]})
			shots.append({"t": 5.6, "a": Vector3(5.2, 2.2, 17.5), "b": Vector3(4.4, 2.1, 18.5), "la": gift + Vector3(0, 6, 0), "lb": gift + Vector3(0, 2.2, 0), "beast": Vector3(0, 21, 42), "words": "A line comes down to the dock. No hook on it, just a note.", "cast": [watcher, ["page", gift + Vector3(0, 13, 0), gift + Vector3(0, 2.0, 0), Vector3(4, 0, 16)], ["thread", gift + Vector3(0, 13.3, 0), gift + Vector3(0, 2.3, 0)]]})
			shots.append(_with(by_dock, {"beast": Vector3(0, 21, 42), "words": "Nell: It's a drawing of a small fish. It wants us to throw it back."}))
			shots.append({"t": 6.0, "a": Vector3(-42, 12, -40), "b": Vector3(-34, 15, -46), "la": Vector3(0, 5, 0), "beast": Vector3(0, 26, 20), "title": "Week 2 complete", "words": "The light stays on. A very long way off, something sees it.", "cues": [[0.2, "win"]]})
		"arrives":
			shots = [
				_with(by_tower, {"title": Kit.STORY[11][0], "words": "Nell: That's odd. There are two moons tonight."}),
				{"t": 5.0, "a": Vector3(0, 2.4, 11), "b": Vector3(0, 2.7, 9.5), "la": Vector3(0, 24, 62), "fov": 45.0, "words": "One of them blinks.", "cues": [[2.4, "blink"]], "cast": [["moon", Vector3(-9, 26, 70), Vector3(-9, 26, 70)], ["moon2", Vector3(8, 25, 70), Vector3(8, 25.6, 70)]]},
				{"t": 5.6, "a": Vector3(9, 2.4, 13.5), "b": Vector3(8, 2.8, 15), "la": Vector3(4, 26, 38), "lb": [bird, Vector3(0, 2, 0)], "fov": 68.0, "words": "Nell: My grandmother had a name for that.", "cues": [[0.0, "heron_up"]]},
				{"t": 4.0, "a": Vector3(-8, 2.2, 15), "b": Vector3(-6.5, 2.0, 16.5), "la": [bird, Vector3(0, 4, 0)], "fov": 62.0, "title": "The Night Heron", "words": "Week 3 begins", "cues": [[0.4, "screech"]]},
				_with(glide, {"cues": [[0.2, "heron_go"]]}),
			]
		"tale_12":
			shots = [
				{"t": 5.2, "a": Vector3(9, 2.4, 13.5), "b": Vector3(8, 2.8, 15), "la": [bird, Vector3(0, 0, 0)], "fov": 68.0, "title": Kit.STORY[12][0], "words": "Nell: It finds a full lake, empties it and moves on.", "cues": [[0.0, "heron_up"]]},
				_with(by_dock, {"words": "Nell: Thirty years of dark, and it never knew we were here.", "cues": [[0.0, "heron_go"]]}),
				_with(glide, {"words": "Nell: Then I lit the lamp. I'd do it again."}),
			]
		"tale_13":
			shots = [
				{"t": 5.2, "a": Vector3(0, 2.5, 11), "b": Vector3(0, 2.9, 9), "la": Vector3(0, 26, 30), "lb": [beast, Vector3.ZERO], "beast_from": Vector3(0, 33, 30), "beast": Vector3(0, 35, 30), "title": Kit.STORY[13][0], "words": "The Big One hasn't come out of the clouds all day.", "cues": [[1.8, "bolt"]]},
				_with(by_fire, {"words": "Nell: It's hiding. A bird that size isn't here for minnows."}),
				_with(glide, {"words": "It's here for the biggest fish in the sky."}),
			]
		"tale_14":
			var mark: Vector3 = Vector3(0, 0.6, 23.0)
			shots = [
				{"t": 6.0, "a": Vector3(9, 3.0, 13.5), "b": Vector3(8, 3.0, 15), "la": Vector3(3, 14, 36), "lb": mark + Vector3(0, 4, 3), "fov": 66.0, "title": Kit.STORY[14][0], "words": "Nell: It strikes so hard, it gets stuck. Every time.", "cues": [[0.0, "heron_up"], [2.2, "stab"]]},
				_with(by_tower, {"t": 5.6, "words": "Nell: So you stand still. Then you don't. Then you hook it.", "cues": [[0.0, "heron_go"]]}),
				_with(glide, {"words": "It's not a complicated plan."}),
			]
		"heron_comes":
			if week == 3:
				shots = [_with(by_tower, {"words": "Nell: The Big One kept me safe for thirty years. Our turn."})]
			shots.append({"t": 5.2, "a": Vector3(9, 2.4, 13.5), "b": Vector3(8, 2.8, 15), "la": Vector3(4, 26, 38), "lb": [bird, Vector3(0, 2, 0)], "fov": 68.0, "words": "It came for the Big One, and you're in the way." if week == 3 else "It remembers you.", "cues": [[0.0, "heron_up"], [0.6, "bolt"]]})
			shots.append({"t": 4.0, "a": Vector3(-8, 2.2, 15), "b": Vector3(-6.5, 2.0, 16.5), "la": [bird, Vector3(0, 4, 0)], "fov": 62.0, "title": "The Night Heron", "words": "Dodge the strike, then hook the stuck beak.", "cues": [[0.4, "screech"]]})
			shots.append(_with(glide, {"t": 2.8}))
		"heron_falls":
			var greeter: Array = ["nell", dock, dock, Vector3(0.1, 0, 30)]
			shots = [
				{"t": 5.4, "a": Vector3(9, 2.4, 13.5), "b": Vector3(8, 2.8, 15), "la": [bird, Vector3(0, 0, 0)], "fov": 68.0, "words": "It shakes itself off and decides this lake isn't worth the trouble.", "cues": [[0.0, "heron_up"], [0.6, "screech"], [2.2, "heron_go"]]},
				{"t": 5.4, "a": Vector3(5, 2.4, 12), "b": Vector3(4.4, 2.4, 13.5), "la": Vector3(0, 14, 36), "lb": [beast, Vector3(0, -3, 0)], "beast_from": Vector3(0, 40, 42), "beast": Vector3(0, 21, 42), "words": "The Big One comes down to see who won.", "cues": [[2.6, "roar"]], "cast": [greeter]},
				_with(by_dock, {"beast": Vector3(0, 21, 42), "words": "Nell: I kept this light so long, I forgot what it was for."}),
				_with(by_dock, {"a": Vector3(0.5, 2.15, 18.6), "b": Vector3(0.4, 2.1, 18.9), "fov": 40.0, "beast": Vector3(0, 21, 42), "words": "Nell: It's for coming home by. Go on, the fish are biting."}),
				{"t": 6.0, "a": Vector3(-42, 12, -40), "b": Vector3(-34, 15, -46), "la": Vector3(0, 5, 0), "beast": Vector3(0, 26, 20), "title": "The End", "words": "The lanterns are lit. The lake is yours. Stay as long as you like.", "cues": [[0.2, "win"]]},
			]
		"free":
			shots = [
				_with(by_tower, {"title": Kit.STORY[16][0], "words": "Nell: No quota today. Or tomorrow. Or ever."}),
				_with(by_dock, {"words": "Nell: If you miss the excitement, ask the lure shop about the locked drawer."}),
				glide,
			]
		"voyage":
			var wreck: Vector3 = world.reef.sites.ship
			var garden: Vector3 = world.reef.sites.garden
			shots = [
				_with(by_dock, {"title": "Deep Sea Adventure", "words": "Nell: I'm Nell. I keep the light. All that out there is the deep sea."}),
				{"t": 5.2, "a": Vector3(62, 17, 72), "b": Vector3(38, 9, 47), "la": Vector3(0, 4, 0), "fov": 60.0, "words": "Nobody has fished it in thirty years, and nobody has found the end of it."},
				{"t": 5.4, "a": garden + Vector3(13, 6, 10), "b": garden + Vector3(8, 4, 7), "la": garden + Vector3(0, 2, 0), "fov": 62.0, "words": "Some of it swims."},
				{"t": 5.4, "a": wreck + Vector3(14, 8, 12), "b": wreck + Vector3(10, 6, 9), "la": wreck + Vector3(0, 2, 0), "fov": 60.0, "words": "Some of it has been waiting."},
				_with(by_tower, {"words": "Nell: Take my trawler. Talk to people out there. They don't get many visitors."}),
				_with(glide, {"words": "Press C to dive and Space to come up. Mind your air."}),
			]
		"first_light":
			var deepest: Vector3 = world.reef.sites.light
			shots = [
				{"t": 5.6, "a": deepest + Vector3(6, 20, 26), "b": deepest + Vector3(4, 12, 19), "la": deepest + Vector3(0, 7, 0), "fov": 62.0, "title": "The First Light", "words": "At the bottom of the trench there's a lighthouse, and it's lit."},
				{"t": 5.4, "a": deepest + Vector3(12, 9, 11), "b": deepest + Vector3(10, 11, 9), "la": deepest + Vector3(0, 11, 0), "fov": 60.0, "words": "Small green lights go round and round it. A dozen or more."},
				{"t": 5.4, "a": deepest + Vector3(-10, 13, 9), "b": deepest + Vector3(-9, 12, 11), "la": deepest + Vector3(0, 11, 0), "fov": 55.0, "words": "Something has been keeping them safe down here."},
				_with(by_dock, {"words": "Nell: Little ones. So that's what it was guarding."}),
				{"t": 6.0, "a": Vector3(-42, 12, -40), "b": Vector3(-34, 15, -46), "la": Vector3(0, 5, 0), "beast": Vector3(0, 26, 20), "title": "All of Them Accounted For", "words": "One light above, and one below. Visit either, any time.", "cues": [[0.2, "win"]]},
			]
		"dream":
			var gate: Vector3 = world.reef.secrets[3]
			var him: Vector3 = Vector3(0, -300, 0)
			shots = [
				{"t": 5.0, "a": gate + Vector3(9, 9, 14), "b": gate + Vector3(4, 13, 8), "la": gate, "fov": 60.0, "words": "The door was never locked. It was waiting for a knock.", "cues": [[2.8, "deep_roar"]]},
				{"t": 5.0, "a": him + Vector3(0, 13, -33), "b": him + Vector3(0, 14, -29), "la": him + Vector3(0, 16, 0), "fov": 62.0, "words": "You can breathe down here. That isn't good news."},
				{"t": 5.2, "a": him + Vector3(-5, 15, -25), "b": him + Vector3(3, 16, -22), "la": him + Vector3(0, 17, 0), "fov": 60.0, "title": "Cthulhu", "words": "Harpoon his eyes. Look away when they turn red.", "cues": [[0.5, "eyes"], [0.9, "deep_roar"]]},
				{"t": 2.6, "a": him + Vector3(0, 18, -30), "la": him + Vector3(0, 17, 0), "home": true},
			]
		"slept":
			var bed: Vector3 = Vector3(0, -300, 0)
			shots = [
				{"t": 5.4, "a": bed + Vector3(4, 16, -27), "b": bed + Vector3(2, 18, -31), "la": bed + Vector3(0, 14, 0), "fov": 62.0, "words": "He settles. One eye stays open a little longer than the other.", "cues": [[0.0, "sink"]]},
				_with(by_dock, {"words": "Nell: You look terrible. What was down there?"}),
				_with(glide, {"words": "You tell her it was a big squid."}),
			]
		"lost":
			shots = [
				{"t": 4.6, "a": Vector3(2.6, 3.2, 29), "b": Vector3(3.4, 3.4, 31), "la": Vector3(-1.2, 3.6, 24.8), "lb": Vector3(0, 3, 12), "words": "The last lantern goes out."},
				{"t": 5.0, "a": Vector3(14, 2.4, 16), "b": Vector3(17, 3.2, 19), "la": Vector3(0, 6, 0), "lb": [beast, Vector3.ZERO], "words": "Something reaches for you in the dark. The sky gets there first."},
				{"t": 4.6, "a": Vector3(10, 1.7, 25), "b": Vector3(6, 1.4, 28), "la": Vector3(0, 0.4, 36), "words": "Thirty years from now, somebody gets a letter.", "cues": [[0.3, "drip"]], "cast": [["bottle", Vector3(1.5, -0.2, 33), Vector3(3.0, -0.12, 31.6)]]},
			]
		"vault":
			var pig: Node3D = world.piggy.figure()
			shots = [
				{"t": 4.6, "a": Vector3(3, 151.2, 15), "b": Vector3(2, 152.4, 12.5), "la": Vector3(0, 150.2, 8), "lb": Vector3(0, 154.5, 0), "words": "The drowned village had a bank. This was it."},
				{"t": 4.0, "near": pig, "a": Vector3(-6, 3.5, -15), "b": Vector3(-3, 4.5, -13), "la": [pig, Vector3(0, 5, 0)], "title": "Captain Oinkbeard", "words": "Undefeated. Unopened.", "cues": [[0.4, "oink"]]},
				{"t": 2.6, "a": Vector3(0, 158, 12), "la": Vector3(0, 154, 0), "home": true, "words": "Hook the coin slot on his back."},
			]
		"page":
			shots = [
				_with(letter, {"title": "The Torn Page", "words": "At the bottom of his hoard is half a page, in Nell's writing."}),
				_with(letter, {"t": 4.6, "a": Vector3(0.1, 1.55, 20.4), "b": Vector3(0.05, 1.45, 20.7), "la": note + Vector3(-0.1, 0.6, 0), "words": "Nell: ... not hurt it. It's the only thing holding the other one down."}),
				_with(glide, {"words": "Nell: So that's where that went." if week > 1 else "The other one?"}),
			]
	return shots


## A copy of a shot with some things changed.
func _with(shot: Dictionary, changes: Dictionary) -> Dictionary:
	var made: Dictionary = shot.duplicate()
	made.merge(changes, true)
	return made


func _flat(v: Vector3) -> Vector3:
	var flat: Vector3 = Vector3(v.x, 0, v.z)
	return flat.normalized() if flat.length() > 0.1 else Vector3(0, 0, 1)
