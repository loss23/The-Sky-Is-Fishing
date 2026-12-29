extends Node
## The secret at the bottom of the deep sea: three stones, one door, and a fight in somebody else's dream.
## Works like the other secret vault. The day waits, the crew goes somewhere else, and then comes back.
## Names starting with srv run on the host.

const Kit := preload("res://scripts/kit.gd")
const Sleeper := preload("res://scripts/sleeper.gd")

const TIME: float = 210.0
const PAY_FIRST: int = 5000
const PAY_AGAIN: int = 500
const MASK: int = 6  # the hat he leaves behind
const GRIP: float = 3.4  # how far from the middle of a grab still counts
const HINTS: Array[String] = ["past The Singing Stones", "out beyond Far Palm", "a long way out from Fathom's Station"]

var main: Node3D
var mood: String = "calm"
var won: bool = false  # how the last visit ended, for the scene afterwards

var _mood_left: float = 0.0
var _look_t: float = 0.0
var _hum_t: float = 0.0
# Host only
var _turn: int = 0
var _grab_t: float = 4.0
var _grabs: Array[Dictionary] = []  # where, when
var _out: float = 0.0
var _seen_at: Dictionary = {}


func here() -> bool:
	return main.phase == "dream"


func awake_stones() -> int:
	if main.crew.is_empty():
		return 0
	return main.crew.stones.count(true)


## 1 to 3 for a stone, 4 for the door, 0 for nothing.
func near_thing(pos: Vector3) -> int:
	if not main.deep_sea() or main.world.reef == null or main.phase != "day":
		return 0
	var spots: Array = main.world.reef.secrets
	for i in spots.size():
		if spots[i].distance_to(pos) < (9.0 if i == 3 else 4.5):
			return i + 1
	return 0


func hint(thing: int) -> String:
	if thing == 4:
		return "E  knock" if awake_stones() >= 3 else "A door with no handle. Three marks on it, %d of them lit" % awake_stones()
	return "The stone is humming" if main.crew.stones[thing - 1] else "E  touch the stone"


func _process(delta: float) -> void:
	if main.crew.is_empty() or not main.deep_sea() or main.world.reef == null:
		return
	main.world.reef.light_stones(main.crew.stones)
	var him: Node3D = main.world.sleeper
	var me: Node3D = main.my_player()
	if me == null:
		return
	if not here():
		_listen(delta, me)
		return
	him.mood = mood
	him.angry = bool(main.crew.rage)
	if main.cut != "" or main.frozen():
		return
	him.awake = true
	_mood_left = maxf(_mood_left - delta, 0.0)
	# He turns to whoever is closest to a good shot.
	var middle: Vector3 = Vector3.ZERO
	for pid: int in main.players:
		middle += main.players[pid].global_position
	him.face_toward = middle / float(maxi(main.players.size(), 1))
	if me.fainted:
		return
	if mood == "stare":
		_look_t -= delta
		if _look_t <= 0.0 and looking():
			_look_t = 0.5
			me.shake = 0.5
			main.ask("gazed", 0)
	elif mood == "inhale":
		var way: Vector3 = him.mouth() - me.global_position
		me.velocity += way.normalized() * 17.0 * delta
		if way.length() < 7.0 and _look_t <= 0.0:
			_look_t = 2.0
			main.ask("bitten", 0)
		_look_t = maxf(_look_t - delta, 0.0)


## Is this player's own camera pointed at his face?
func looking() -> bool:
	var me: Node3D = main.my_player()
	var to: Vector3 = main.world.sleeper.eye_spots()[0].lerp(main.world.sleeper.eye_spots()[1], 0.5) - me.cam.global_position
	return (-me.cam.global_transform.basis.z).angle_to(to) < 0.95


## The nearer eye, if the harpoon is lined up with it.
func aimed(from: Vector3, look: Vector3, reach: float) -> bool:
	for spot: Vector3 in main.world.sleeper.eye_spots():
		var to: Vector3 = spot - from
		if to.length() < reach + 12.0 and look.angle_to(to) < 0.07 + 1.8 / maxf(to.length(), 1.0):
			return true
	return false


## A low hum near anything that ought to be left alone.
func _listen(delta: float, me: Node3D) -> void:
	_hum_t -= delta
	if _hum_t > 0.0 or not me.under():
		return
	var spots: Array = main.world.reef.secrets
	for i in spots.size():
		var far: float = spots[i].distance_to(me.global_position)
		if far < 34.0 and (i == 3 or not main.crew.stones[i]):
			_hum_t = lerpf(1.4, 4.0, far / 34.0)
			main.sfx.play("roar", 0.32)
			return


# ------------------------------------------------------------------ host: getting in

## Returns true if E was meant for a stone or the door.
func srv_touch(pid: int, at: Vector3) -> bool:
	var thing: int = near_thing(at)
	if thing == 0:
		return false
	if thing == 4:
		if awake_stones() >= 3:
			_srv_open()
		else:
			main._note.rpc_id(pid, "Nothing answers. Something listens, though", "tick")
		return true
	if main.crew.stones[thing - 1]:
		return true
	main.crew.stones[thing - 1] = true
	main._crew_dirty = true
	_stone.rpc(awake_stones(), _next_hint())
	return true


func _next_hint() -> String:
	for i in 3:
		if not main.crew.stones[i]:
			return HINTS[i]
	return ""


## What the Singing Stones let slip after an offering.
func srv_whisper() -> void:
	if not main.deep_sea() or main.crew.slept:
		return
	var where: String = _next_hint()
	main._toast.rpc("The stones hum something about %s" % where if where != "" else "The stones have stopped singing. Something else has started", 0)


func _srv_open() -> void:
	main._held_time = maxf(main.time_left, 20.0)
	main._baits.clear()
	main._marks.clear()
	main._send_baits()
	main._srv_end_event()
	for pid: int in main._srv:
		main.srv_cancel(pid)
		main._srv_unseat(pid)
		var p: Dictionary = main._srv[pid]
		p.gull = false
		p.down = 0.0
		p.hp = 100.0
		p.air = 100.0
	main.crew.boss_max = 22 + 14 * main._srv.size() + (12 if int(main.crew.diff) == 2 else 0)
	main.crew.boss = main.crew.boss_max
	main.crew.rage = false
	_turn = 0
	_out = 0.0
	_grab_t = 4.0
	_grabs.clear()
	_seen_at.clear()
	main._flush()
	main._send_vitals()
	main._set_phase.rpc("dream", TIME)
	_set_mood.rpc("calm", 8.0)


# ------------------------------------------------------------------ host: the fight

func srv_tick(delta: float) -> void:
	main._second_t -= delta
	if main._second_t <= 0.0:
		main._second_t = 1.0
		main._set_time.rpc(main.time_left)
	if _out > 0.0:
		_out -= delta
		if _out <= 0.0:
			_srv_leave()
		return
	var standing: int = 0
	for pid: int in main._srv:
		var p: Dictionary = main._srv[pid]
		if p.down > 0.0:
			p.down = maxf(p.down - delta, 0.0)
			if p.down <= 0.0:
				p.hp = 55.0
				standing += 1
		elif p.hp <= 0.0:
			p.hp = 0.0
			p.down = 9.0
			main._fell.rpc(pid)
		else:
			standing += 1
	if standing == 0 or main.time_left <= 0.0:
		_out = 3.5
		_ended.rpc(false, 0)
		return
	_srv_grabs(delta)
	if _mood_left <= 0.0:
		_srv_next_mood()


## Eyes open, then a warning, then the stare. Once he's angry he also breathes in.
func _srv_next_mood() -> void:
	var rage: bool = main.crew.rage
	match mood:
		"calm":
			_turn += 1
			if rage and _turn % 2 == 0:
				_set_mood.rpc("inhale", 3.4)
			else:
				_set_mood.rpc("warn", 1.3 if rage else 1.8)
		"warn":
			_set_mood.rpc("stare", 2.6)
		_:
			_set_mood.rpc("calm", (6.0 if rage else 8.0) * float(main.level_row()[2]))


func _srv_grabs(delta: float) -> void:
	for i in range(_grabs.size() - 1, -1, -1):
		if main._clock < float(_grabs[i].at):
			continue
		var spot: Vector3 = _grabs[i].pos
		_grabs.remove_at(i)
		for pid: int in main._srv.keys():
			if main.players.has(pid) and main._srv[pid].down <= 0.0 and main.players[pid].global_position.distance_to(spot) < GRIP + 0.4:
				main._srv_hurt(pid, 24.0)
				_gripped.rpc(pid)
	if mood == "inhale":
		return
	_grab_t -= delta
	if _grab_t > 0.0:
		return
	_grab_t = randf_range(2.6, 3.6) * (0.6 if main.crew.rage else 1.0) * float(main.level_row()[2])
	var ids: Array = main.players.keys().filter(func(who: int) -> bool: return main._srv.has(who) and main._srv[who].down <= 0.0)
	if ids.is_empty():
		return
	var target: Node3D = main.players[ids[randi() % ids.size()]]
	var at: Vector3 = target.global_position + Vector3(0, 0.8, 0) + Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6), randf_range(-1.0, 1.0))
	_grabs.append({"pos": at, "at": main._clock + 2.0})
	_grab.rpc(at, 2.0)


func srv_spear(pid: int) -> void:
	if not here() or _out > 0.0 or int(main.crew.boss) <= 0 or not main.players.has(pid) or main._srv[pid].down > 0.0:
		return
	if main._clock < float(main.voyage._ready_at.get(pid, 0.0)):
		return
	main.voyage._ready_at[pid] = main._clock + main.voyage.SPEAR_REST - 0.15
	var best: Vector3 = Vector3.ZERO
	var least: float = 999.0
	for spot: Vector3 in main.world.sleeper.eye_spots():
		var far: float = spot.distance_to(main.players[pid].global_position)
		if far < least:
			least = far
			best = spot
	if least > main.voyage.reach() + 10.0:
		return
	var counts: bool = mood != "stare"
	if counts:
		main.crew.boss = maxi(int(main.crew.boss) - 1, 0)
		main._crew_dirty = true
	_hit.rpc(pid, best, counts)
	if not counts:
		return
	if not main.crew.rage and int(main.crew.boss) * 2 <= int(main.crew.boss_max):
		main.crew.rage = true
		_enraged.rpc()
	if int(main.crew.boss) > 0:
		return
	var first: bool = not main.crew.slept
	var pay: int = PAY_FIRST if first else PAY_AGAIN
	main.crew.slept = true
	main.crew.wallet = int(main.crew.wallet) + pay
	if not main.crew.hats.has(MASK):
		main.crew.hats.append(MASK)
	_grabs.clear()
	_out = 6.0
	main._flush()
	_ended.rpc(true, pay)


func srv_ask(pid: int, what: String) -> void:
	if not here() or _out > 0.0 or main._srv[pid].down > 0.0:
		return
	if main._clock < float(_seen_at.get(pid, 0.0)):
		return
	if what == "gazed" and mood == "stare":
		_seen_at[pid] = main._clock + 0.4
		main._srv_hurt(pid, 11.0)
	elif what == "bitten" and mood == "inhale":
		_seen_at[pid] = main._clock + 1.5
		main._srv_hurt(pid, 38.0)
		main._yank.rpc_id(pid, (main.players[pid].global_position - main.world.sleeper.mouth()).normalized() * 16.0)
		_gripped.rpc(pid)


func _srv_leave() -> void:
	main.crew.rage = false
	main.crew.boss = 0
	for pid: int in main._srv:
		main._srv[pid].down = 0.0
		main._srv[pid].hp = maxf(main._srv[pid].hp, 60.0)
		main._srv[pid].air = 100.0
	main._srv_launch()
	main._flush()
	main._send_vitals()
	main._set_phase.rpc("day", main._held_time)


# ------------------------------------------------------------------ news from the host

@rpc("authority", "call_local", "reliable")
func _stone(lit: int, next: String) -> void:
	main.sfx.play("roar", 0.4)
	main.sfx.play("horn", 0.5)
	if lit < 3:
		main.hud.announce("%d of 3" % lit, "Something answers from %s" % next, 5.0)
	else:
		main.hud.announce("3 of 3", "Somewhere below, a door remembers what it's for", 6.0)


@rpc("authority", "call_local", "reliable")
func _set_mood(kind: String, seconds: float) -> void:
	mood = kind
	_mood_left = seconds
	_look_t = 0.35
	match kind:
		"warn":
			main.sfx.play("hooked", 0.5)
		"stare":
			main.sfx.play("roar", 0.5)
		"inhale":
			main.sfx.play("thunder", 0.6)


@rpc("authority", "call_local", "reliable")
func _grab(at: Vector3, seconds: float) -> void:
	main.world.sleeper.grab(at, seconds, GRIP)
	main.sfx.play("tick", 0.5)


@rpc("authority", "call_local", "reliable")
func _gripped(pid: int) -> void:
	if main.players.has(pid):
		main.players[pid].act_out("hurt")
	if main.is_me(pid):
		main.sfx.play("chomp", 0.7)
		main.my_player().shake = 0.7


@rpc("authority", "call_local", "reliable")
func _hit(pid: int, spot: Vector3, counts: bool) -> void:
	if main.players.has(pid):
		main.players[pid].act_out("shot")
		main.world.reef.shoot(main.players[pid].global_position + Vector3(0, 1.1, 0), spot, counts)
	if counts:
		main.world.sleeper.hurt()
		main.sfx.play("hooked", 0.8 + randf() * 0.15)
	elif main.is_me(pid):
		main.sfx.play("snap", 0.7)
		main.hud.toast("It melts before it gets there. Wait for the eyes to turn yellow", 1)


@rpc("authority", "call_local", "reliable")
func _enraged() -> void:
	main.sfx.play("roar", 0.35)
	main.hud.toast("HE'S WAKING UP. When he breathes in, swim away as hard as you can", 1)


@rpc("authority", "call_local", "reliable")
func _ended(good: bool, pay: int) -> void:
	won = good
	mood = "calm"
	if not good:
		main.sfx.play("eaten", 0.6)
		main.hud.announce("You wake up", "It was only a dream. Your boots are wet", 4.0)
		return
	main.world.sleeper.sinking = true
	main.sfx.play("roar", 0.3)
	main.sfx.play("win")
	main.hud.announce("He goes back to sleep", "+%s coins, and he left you something to wear" % Kit.commas(pay), 6.0)
	main.trophy("woken")
