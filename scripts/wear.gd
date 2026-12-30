extends Node
## How battered each boat is. Running into things, cannonballs, sharks, tentacles and lightning all do harm.
## Small boats sink. Ships never do, but they limp. The host keeps count in crew.wear: boat -> damage, 0 to 100.

const Kit := preload("res://scripts/kit.gd")
const Ship := preload("res://scripts/ship.gd")

const HOME: float = 48.0  # a boat lying still this close to home gets mended for nothing
const MEND: float = 4.0  # how much of it a second
const YARD_REACH: float = 110.0  # how far off a shipwright will come to work
const RATE: float = 0.8  # coins for each point of damage

var main: Node3D
var _mend_t: float = 1.0
var _bump_t: float = 0.0  # on this screen, since the last crash was reported
var _bumped: Dictionary = {}  # host: boat -> when it may be hurt by a crash again


## What's left of a boat, 0 to 100.
func left(index: int) -> float:
	if main.crew.is_empty():
		return 100.0
	return clampf(100.0 - float(main.crew.get("wear", {}).get(index, 0.0)), 0.0, 100.0)


## A battered boat is a slow one.
func pace(index: int) -> float:
	return lerpf(0.45, 1.0, clampf(left(index) / 50.0, 0.0, 1.0))


## What a shipwright wants for mending everything tied up near somebody.
func bill(pid: int) -> int:
	var hurt: float = 0.0
	for i: int in _close_to(pid):
		hurt += 100.0 - left(i)
	return ceili(hurt * RATE)


func _close_to(pid: int) -> Array[int]:
	var out: Array[int] = []
	if not main.players.has(pid):
		return out
	var at: Vector3 = main.players[pid].global_position
	for i in main.boats.size():
		var b: Vector3 = main.boats[i].pos
		if Vector2(b.x - at.x, b.z - at.z).length() < YARD_REACH:
			out.append(i)
	return out


# ------------------------------------------------------------------ on the driver's screen

func crashed(index: int, speed: float) -> void:
	if _bump_t > 0.0:
		return
	_bump_t = 0.6
	_req_crash.rpc_id(1, index, speed)


func _process(delta: float) -> void:
	_bump_t = maxf(_bump_t - delta, 0.0)
	if main.phase == "menu" or main.crew.is_empty():
		return
	# Anything badly hurt smokes.
	for i in mini(main.boats.size(), main.world._boats.size()):
		var boat: Node3D = main.world._boats[i]
		var smoke: GPUParticles3D = boat.get_node_or_null("Harm")
		var bad: bool = left(i) < 40.0
		if smoke == null and bad:
			smoke = Kit.particles(22, 2.2, Color(0.2, 0.19, 0.21, 0.55), 1.1, Vector3(0.4, 0.1, 0.6), Vector2(0.8, 1.7), Vector3(0.4, 0.7, 0.2), 0.0)
			smoke.name = "Harm"
			boat.add_child(smoke)
			smoke.position = Vector3(1.2, Ship.DECK + 0.4, 1.5) if Ship.is_ship(int(main.boats[i].type)) else Vector3(0, 0.6, 1.2)
		if smoke != null:
			smoke.emitting = bad


# ------------------------------------------------------------------ host

@rpc("any_peer", "call_local", "reliable")
func _req_crash(index: int, speed: float) -> void:
	if not main.hosting() or not main.playing() or index < 0 or index >= main.boats.size() or not is_finite(speed):
		return
	if int(main.boats[index].seats[0]) != main._from() or main._clock < float(_bumped.get(index, 0.0)):
		return
	_bumped[index] = main._clock + 0.5
	var hard: float = clampf(absf(speed), 0.0, 20.0)
	srv_harm(index, maxf(hard - 2.0, 0.0) * 2.6)
	if hard > 6.5 and Ship.is_ship(int(main.boats[index].type)) and main.wilds.on():
		main.wilds._srv_knock(index)


func srv_harm(index: int, amount: float) -> void:
	if amount <= 0.0 or index < 0 or index >= main.boats.size() or main.crew.is_empty():
		return
	var ship: bool = Ship.is_ship(int(main.boats[index].type))
	if ship:
		# There's a lot more of her, and iron helps.
		amount *= 0.6 * (1.0 - 0.15 * main.level("plate"))
	if not main.crew.has("wear"):
		main.crew.wear = {}
	var before: float = left(index)
	main.crew.wear[index] = minf(100.0 - before + amount, 100.0)
	main._crew_dirty = true
	var now: float = left(index)
	_harmed.rpc(index, before, now)
	if now <= 0.0 and not ship:
		_srv_sink(index)


## Whatever is afloat round a spot. Ships are measured from the hull.
func srv_harm_near(at: Vector3, reach: float, amount: float) -> void:
	for i in range(main.boats.size() - 1, -1, -1):
		var b: Dictionary = main.boats[i]
		var far: float = Vector2(b.pos.x - at.x, b.pos.z - at.z).length() - 1.6
		if Ship.is_ship(int(b.type)):
			far = Ship.gap(main.on_boat(i, at))
		if far < reach:
			srv_harm(i, amount)


## The same for the boat somebody is in.
func srv_harm_under(pid: int, amount: float) -> void:
	var seat: Array = main.seat_of(pid)
	if not seat.is_empty():
		srv_harm(int(seat[0]), amount)


## Down she goes. Somebody fishes her out and ties her up at home, half mended.
func _srv_sink(index: int) -> void:
	var at: Vector3 = main.boats[index].pos
	for pid: int in main.boats[index].seats.duplicate():
		if pid != 0:
			main.srv_cancel(pid)
			main._srv_unseat(pid)
	_sunk.rpc(index, at)
	main.crew.wear[index] = 50.0
	var data: Array = main._fleet_now()
	data[index] = main._berth(index, int(main.boats[index].type))
	main._launch.rpc(data)


func srv_mend(index: int, amount: float) -> void:
	var now: float = 100.0 - left(index) - amount
	if now > 0.0:
		main.crew.wear[index] = now
	elif main.crew.has("wear"):
		main.crew.wear.erase(index)
	main._crew_dirty = true


func srv_mend_all(pid: int) -> void:
	for i: int in _close_to(pid):
		if left(i) < 100.0:
			srv_mend(i, 100.0)


func srv_tick(delta: float) -> void:
	_mend_t -= delta
	if _mend_t > 0.0:
		return
	_mend_t = 1.0
	for i in main.boats.size():
		var b: Dictionary = main.boats[i]
		if left(i) < 100.0 and absf(float(b.speed)) < 1.0 and Vector2(b.pos.x, b.pos.z).length() < HOME:
			srv_mend(i, MEND)


# ------------------------------------------------------------------ news from the host

@rpc("authority", "call_local", "reliable")
func _harmed(index: int, before: float, now: float) -> void:
	var me: Node3D = main.my_player()
	if me == null:
		return
	var seat: Array = main.seat_of(me.id)
	if seat.is_empty() or int(seat[0]) != index:
		return
	me.shake = maxf(me.shake, 0.35)
	main.sfx.play("snap", 0.6)
	var ship: bool = Ship.is_ship(int(main.boats[index].type))
	if now <= 0.0:
		if ship and before > 0.0:
			main.hud.toast("She's barely afloat! Limp to a shipwright, or home", 1)
	elif now < 35.0 and before >= 35.0:
		main.hud.toast("The boat can't take much more of this", 1)


@rpc("authority", "call_local", "reliable")
func _sunk(index: int, at: Vector3) -> void:
	main.world.splash(at, 3.5)
	main.sfx.play("splash", 0.6)
	main.hud.toast("%s sank! It'll be back at the dock" % Kit.BOATS[int(main.boats[index].type)][0], 1)
