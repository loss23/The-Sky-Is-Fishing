extends Node3D
## What you run into on the way across the deep sea: pirates, bottles, whales, cargo for the villages and the trawl net.
## The host decides everything. The other screens are told about it, and draw it.
## Names starting with srv run on the host.

const Kit := preload("res://scripts/kit.gd")
const Ship := preload("res://scripts/ship.gd")

const WILD: float = 230.0  # nothing in here happens closer to home than this
const GUN_FAR: float = 95.0
const GUN_REST: float = 1.6
const BALL_SPEED: float = 46.0
const THEIR_SPEED: float = 24.0
const RAIDER_LONG: float = 17.0
const RAIDER_BEAM: float = 2.6
const RAIDER_NAMES: Array[String] = ["The Last Rasher", "The Black Trotter", "The Swill Queen", "The Crackling"]
const TAPS: int = 3  # hammer blows to close a leak
const LEAK_RATE: float = 1.7  # how much of the hold one leak fills in a second
const NET_BEST: Vector2 = Vector2(2.5, 8.0)  # the speeds a net fishes well at
const WHALE_TIME: float = 80.0

## Where a hull can spring a leak: which side, and how far back.
const LEAKS: Array[Vector2] = [Vector2(-1, -2.55), Vector2(1, -2.55), Vector2(-1, 0.6), Vector2(1, 0.6), Vector2(1, 3.65), Vector2(-1, 5.6), Vector2(1, 7.2)]

const GOODS: Array[String] = ["lamp oil", "turnips", "one very old piano", "love letters", "plum jam", "forty live chickens", "wool socks", "a wedding cake", "church bells", "library books"]

const NOTES: Array[String] = [
	"Help. I am stuck on an island. P.S. It is quite nice here. Never mind.",
	"If found, please return to the sea. I wasn't finished with it.",
	"Dear Mum. The new job is going well. The captain is a pig. I mean that he is a pig.",
	"Day 40. The gull has taken my hat. Day 41. The gull is captain now.",
	"IOU one boat.",
	"To whoever finds this: the soup recipe is on the back. The back is blank.",
	"The fish are watching the sky. Has anybody else noticed the fish watching the sky?",
	"I threw this off a pier in 1911, and I'd like the bottle back.",
]

var main: Node3D

# What every screen knows.
var raider: Dictionary = {}  # name, hp, max, pos, yaw, speed, and view and view_yaw for the drawn one
var hulls: Dictionary = {}  # ship -> {"holes": {place: blows left}, "water": 0 to 100}
var net: Dictionary = {}  # ship, fill
var bottle: Vector3 = Vector3.INF
var whale: Dictionary = {}  # from, way, white, age, shot
var gun_t: float = 0.0  # until this player's cannon is loaded

# Host only.
var _raid_t: float = 100.0
var _shoot_t: float = 6.0
var _bottle_t: float = 40.0
var _whale_t: float = 90.0
var _storm_t: float = 45.0
var _tell_t: float = 0.0
var _slow_t: float = 0.0
var _balls: Array[Dictionary] = []
var _loaded: Dictionary = {}  # player -> when their gun is ready again
var _digs: int = 0
var _turn: float = 1.0
var _ram_t: float = 0.0

# Only for drawing.
var _raider_node: Node3D
var _whale_node: Node3D
var _bottle_node: Node3D
var _net_node: Node3D
var _cross: Node3D
var _cross_at: Vector3 = Vector3.INF
var _holds: Dictionary = {}  # ship -> its water and jets
var _flying: Array[Dictionary] = []
var _wake_t: float = 0.0


func on() -> bool:
	return main.deep_sea() and main.playing()


## Nothing left over from the last run.
func clear() -> void:
	raider = {}
	hulls = {}
	net = {}
	bottle = Vector3.INF
	whale = {}
	_balls.clear()
	_loaded.clear()
	_digs = 0
	_cross_at = Vector3.INF
	for ball: Dictionary in _flying:
		ball.node.queue_free()
	_flying.clear()
	for index: int in _holds:
		_holds[index].node.queue_free()
	_holds.clear()
	for node: Node3D in [_raider_node, _whale_node, _bottle_node, _net_node, _cross]:
		if node != null:
			node.queue_free()
	_raider_node = null
	_whale_node = null
	_bottle_node = null
	_net_node = null
	_cross = null


# ------------------------------------------------------------------ small questions

static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Water aboard and a net behind both slow a ship down.
func drag(index: int) -> float:
	var out: float = 1.0
	if hulls.has(index):
		out -= 0.55 * float(hulls[index].water) / 100.0
	if not net.is_empty() and int(net.ship) == index:
		out *= 0.75
	return out


static func leak_at(which: int) -> Vector3:
	var row: Vector2 = LEAKS[which]
	return Vector3((Ship.half_at(row.y, Ship.HOLD + 0.55) - 0.12) * row.x, Ship.HOLD + 0.55, row.y)


## The leak in reach of somebody aboard, or -1.
func near_leak(index: int, p: Vector3) -> int:
	if not hulls.has(index) or not Ship.below(p):
		return -1
	var best: int = -1
	var least: float = 1.6
	for which: int in hulls[index].holes:
		var far: float = _flat(leak_at(which), p)
		if far < least:
			least = far
			best = which
	return best


func board_spot(isle: Dictionary) -> Vector3:
	var at: Vector3 = isle.camp + Vector3(sin(2.8), 0, cos(2.8)) * 4.2
	at.y = main.world.height(at.x, at.z)
	return at


## The village whose notice board you're standing at, or an empty one.
func near_board(p: Vector3) -> Dictionary:
	if not on() or p.y < 0.0:
		return {}
	var isle: Dictionary = main.world.ocean.isle_at(p)
	if isle.is_empty() or not isle.lived_in or _flat(board_spot(isle), p) > 2.8:
		return {}
	return isle


## Where you stand to talk to a village's shipwright. The stall is a step farther out.
func yard_spot(isle: Dictionary, out: float = 3.5) -> Vector3:
	var at: Vector3 = isle.camp + Vector3(sin(6.0), 0, cos(6.0)) * out
	at.y = main.world.height(at.x, at.z)
	return at


## The village whose shipwright is in reach, or an empty one.
func near_yard(p: Vector3, reach: float) -> Dictionary:
	if not on() or p.y < 0.0 or Vector2(p.x, p.z).length() < WILD * 0.5:
		return {}
	var isle: Dictionary = main.world.ocean.isle_at(p)
	if isle.is_empty() or not isle.lived_in or _flat(yard_spot(isle), p) > reach:
		return {}
	return isle


## The last level of anything needs a yard a long way out.
func too_near(key: String, p: Vector3) -> bool:
	var isle: Dictionary = near_yard(p, 4.0)
	var most: int = Kit.UPGRADES[key][3]
	return not isle.is_empty() and most > 1 and main.level(key) == most - 1 and Vector2(isle.pos.x, isle.pos.z).length() < Kit.YARD_FAR


## Seconds between shots.
func reload() -> float:
	return GUN_REST * (1.0 - 0.25 * main.level("loader"))


func cargo() -> Dictionary:
	return main.crew.get("cargo", {})


func chart() -> Dictionary:
	return main.crew.get("chart", {})


func near_cross(p: Vector3) -> bool:
	return on() and not chart().is_empty() and p.y > -1.0 and _flat(chart().pos, p) < 2.8


## What E does here on land, or an empty string.
func hint(p: Vector3) -> String:
	if near_cross(p):
		return "Tap E to dig"
	var isle: Dictionary = near_board(p)
	if isle.is_empty():
		return ""
	var freight: Dictionary = cargo()
	if freight.is_empty():
		return "E  take on cargo"
	if freight.key == isle.key:
		return "E  hand over the %s" % freight.what
	return "Still aboard: %s for %s" % [freight.what, freight.name]


## [where it is, how it's turned] for the whale at some age. It breathes, dives, and jumps twice.
static func whale_spot(row: Dictionary, age: float) -> Array:
	var way: Vector3 = row.way
	var at: Vector3 = row.from + way * age * 2.4
	at.y = -1.75 + sin(age * 0.55) * 1.0
	var pitch: float = cos(age * 0.55) * 0.12
	for start: float in [20.0, 52.0]:
		var k: float = (age - start) / 4.0
		if k > 0.0 and k < 1.0:
			at.y = -2.0 + sin(k * PI) * 8.0
			pitch = cos(k * PI) * 0.95
	if age < 4.0:
		at.y -= (4.0 - age) * 3.0
	if age > WHALE_TIME - 5.0:
		at.y -= (age - WHALE_TIME + 5.0) * 3.0
		pitch = -0.4
	return [at, Vector3(pitch, atan2(-way.x, -way.z), 0)]


## Is there a whale in this screen's picture right now?
func whale_in_view() -> bool:
	var viewer: Camera3D = get_viewport().get_camera_3d()
	if whale.is_empty() or bool(whale.shot) or viewer == null:
		return false
	var at: Vector3 = whale_spot(whale, float(whale.age))[0]
	var to: Vector3 = at - viewer.global_position
	return at.y > -3.2 and to.length() < 75.0 and (-viewer.global_transform.basis.z).angle_to(to) < 0.55


# ------------------------------------------------------------------ the cannon, on the screen of whoever's at it

## Where the crosshair is pointing: at the raider if it's on her, otherwise at the water.
func aim_point() -> Vector3:
	var viewer: Camera3D = get_viewport().get_camera_3d()
	if viewer == null:
		return Vector3.ZERO
	var from: Vector3 = viewer.global_position
	var look: Vector3 = -viewer.global_transform.basis.z
	if not raider.is_empty() and _raider_node != null:
		var into: Transform3D = _raider_node.global_transform.affine_inverse()
		for i in 80:
			var p: Vector3 = into * (from + look * (i + 1) * 1.5)
			if absf(p.z) < RAIDER_LONG * 0.5 and absf(p.x) < RAIDER_BEAM + 0.4 and p.y > -0.5 and p.y < 7.5:
				return from + look * (i + 1) * 1.5
	var far: float = GUN_FAR
	if look.y < -0.02:
		far = minf(-from.y / look.y, GUN_FAR)
	var spot: Vector3 = from + look * far
	return Vector3(spot.x, 0.0, spot.z)


## Where the raider will be by the time a ball gets there.
func lead_point(from: Vector3) -> Vector3:
	var at: Vector3 = raider.view
	var wait: float = _flat(from, at) / BALL_SPEED
	return at + Vector3(-sin(raider.view_yaw), 0, -cos(raider.view_yaw)) * float(raider.speed) * wait + Vector3(0, 1.8, 0)


func fire_gun() -> void:
	if gun_t > 0.0:
		return
	gun_t = reload()
	_req_shot.rpc_id(1, aim_point())


func take_picture() -> void:
	if whale_in_view():
		main.ask("whale", 0)


# ------------------------------------------------------------------ host: the day

func srv_begin() -> void:
	clear()
	_forget.rpc()
	_raid_t = randf_range(70.0, 120.0)
	_bottle_t = randf_range(20.0, 50.0)
	_whale_t = randf_range(60.0, 120.0)
	_storm_t = 45.0


func srv_welcome(pid: int) -> void:
	if not raider.is_empty():
		_raider_up.rpc_id(pid, raider.name, raider.hp, raider.max, raider.pos, raider.yaw)
	if not whale.is_empty():
		_whale_up.rpc_id(pid, whale.from, whale.way, whale.white, whale.age, whale.shot)
	_set_hulls.rpc_id(pid, hulls)
	_set_net.rpc_id(pid, net)
	_set_bottle.rpc_id(pid, bottle)


func srv_tick(delta: float) -> void:
	_srv_balls(delta)
	if not on():
		return
	_srv_raid(delta)
	_srv_water(delta)
	_srv_trawl(delta)
	_srv_bottle(delta)
	_srv_whale(delta)
	_tell_t -= delta
	if _tell_t <= 0.0:
		_tell_t = 0.08
		if not raider.is_empty():
			_move_raider.rpc(raider.pos, raider.yaw, raider.speed)
	_slow_t -= delta
	if _slow_t <= 0.0:
		_slow_t = 0.5
		if not hulls.is_empty():
			_set_hulls.rpc(hulls)
		if not net.is_empty():
			_set_net.rpc(net)


## A ship with somebody aboard, out past the edge of the chart, or -1.
func _crewed_ship() -> int:
	for i in main.boats.size():
		var b: Dictionary = main.boats[i]
		if Ship.is_ship(int(b.type)) and b.seats.count(0) < b.seats.size() and Vector2(b.pos.x, b.pos.z).length() > WILD:
			return i
	return -1


## Anybody at all who's far enough out.
func _far_player() -> Vector3:
	for pid: int in main._srv:
		if main.players.has(pid):
			var at: Vector3 = main.players[pid].global_position
			if Vector2(at.x, at.z).length() > WILD and at.y > -80.0 and at.y < 40.0:
				return at
	return Vector3.INF


# ------------------------------------------------------------------ host: pirates

func _srv_raid(delta: float) -> void:
	var target: int = _crewed_ship()
	if raider.is_empty():
		if target < 0 or not whale.is_empty():
			return
		_raid_t -= delta
		if _raid_t <= 0.0 and not srv_raise(target):
			_raid_t = 6.0
		return
	if target < 0:
		_srv_leave("far")
		return
	var b: Dictionary = main.boats[target]
	var to: Vector3 = b.pos - raider.pos
	to.y = 0.0
	var far: float = to.length()
	if far > 165.0:
		_srv_leave("far")
		return
	# Straight for you from a distance, then round and round with her side to you.
	var goal: Vector3 = to.normalized()
	if far < 36.0:
		var round_it: Vector3 = Vector3(goal.z, 0, -goal.x)
		var ahead: Vector3 = Vector3(-sin(raider.yaw), 0, -cos(raider.yaw))
		if round_it.dot(ahead) < 0.0:
			round_it = -round_it
		goal = (round_it + goal * clampf((far - 27.0) / 9.0, -1.0, 1.0) * 0.8).normalized()
	var want: float = atan2(-goal.x, -goal.z)
	var yaw: float = raider.yaw
	# Keeps off the land. Once she's turning away she goes on turning the same way.
	var nose: Vector3 = raider.pos + Vector3(-sin(yaw), 0, -cos(yaw)) * 24.0
	if main.world.height(nose.x, nose.z) > -2.5:
		want = yaw + _turn
	else:
		_turn = 1.0 if wrapf(want - yaw, -PI, PI) > 0.0 else -1.0
	raider.yaw = wrapf(yaw + clampf(wrapf(want - yaw, -PI, PI), -0.62 * delta, 0.62 * delta), -PI, PI)
	raider.speed = move_toward(float(raider.speed), 9.0 if far > 36.0 else 5.0, 3.0 * delta)
	var next: Vector3 = raider.pos + Vector3(-sin(raider.yaw), 0, -cos(raider.yaw)) * float(raider.speed) * delta
	if far < 13.0:
		next -= to.normalized() * 5.0 * delta
	if main.world.boat_blocked(next, raider.yaw, 1.0, -0.45, true):
		raider.speed = 0.0
		if main.world.boat_blocked(raider.pos, raider.yaw, 1.0, -0.45, true):
			raider.pos += (raider.pos - _shore_near(raider.pos)).normalized() * 3.0 * delta
	else:
		raider.pos = next
	_ram_t -= delta
	if main.level("ram") > 0 and _ram_t <= 0.0 and float(b.speed) > 5.0:
		var tip: Vector3 = main.from_boat(target, Vector3(0, 0, -Ship.LONG * 0.5 - 1.2))
		var p: Vector3 = Transform3D(Basis(Vector3.UP, raider.yaw), raider.pos).affine_inverse() * Vector3(tip.x, 0, tip.z)
		if absf(p.x) < RAIDER_BEAM + 0.8 and absf(p.z) < RAIDER_LONG * 0.5 + 0.8:
			_ram_t = 5.0
			raider.pos += to.normalized() * -3.0
			_landed.rpc(tip, true, true)
			_srv_struck(3)
			return
	_shoot_t -= delta
	if _shoot_t <= 0.0 and far < 50.0:
		_shoot_t = randf_range(7.0, 9.0) if main._srv.size() == 1 else randf_range(4.2, 6.0)
		_srv_their_shot(target, far)


func _shore_near(at: Vector3) -> Vector3:
	var best: Vector3 = at + Vector3(0.1, 0, 0)
	var top: float = -99.0
	for i in 8:
		var q: Vector3 = at + Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0)) * 9.0
		var h: float = main.world.height(q.x, q.z)
		if h > top:
			top = h
			best = q
	return best


## Puts a raider on the horizon. Returns false if there's no open water for one.
func srv_raise(target: int) -> bool:
	var mid: Vector3 = main.boats[target].pos
	for attempt in 24:
		var a: float = randf() * TAU
		var at: Vector3 = Vector3(mid.x + sin(a) * 115.0, 0, mid.z + cos(a) * 115.0)
		var yaw: float = atan2(at.x - mid.x, at.z - mid.z)
		if Vector2(at.x, at.z).length() < WILD or main.world.height(at.x, at.z) > -6.0 or main.world.boat_blocked(at, yaw, 1.0, -0.45, true):
			continue
		# Not from behind an island, where she'd only get stuck.
		var open: bool = true
		for i in range(1, 9):
			var way: Vector3 = at.lerp(mid, i / 10.0)
			open = open and main.world.height(way.x, way.z) < -3.0
		if not open:
			continue
		var out: float = Vector2(mid.x, mid.z).length()
		var hp: int = 5 + 2 * (main._srv.size() - 1) + mini(int(out / 700.0), 5)
		_shoot_t = 7.0
		_raider_up.rpc(RAIDER_NAMES[randi() % RAIDER_NAMES.size()], hp, hp, at, yaw)
		return true
	return false


## how: "far" if she lost you, "rich" if she got what she came for.
func _srv_leave(how: String, coins: int = 0) -> void:
	_raid_t = randf_range(110.0, 190.0)
	_raider_off.rpc(how, coins)


func _srv_their_shot(target: int, far: float) -> void:
	var b: Dictionary = main.boats[target]
	var wait: float = far / THEIR_SPEED
	var going: Vector3 = Vector3(-sin(b.yaw), 0, -cos(b.yaw)) * float(b.speed)
	var to: Vector3 = b.pos + going * wait * randf_range(0.5, 1.1)
	to += Vector3(randf_range(-4.0, 4.0), 0, randf_range(-4.0, 4.0))
	_srv_launch_ball(raider.pos + Vector3(0, 2.8, 0), to, wait, true, 0)


func _srv_launch_ball(from: Vector3, to: Vector3, wait: float, foe: bool, pid: int) -> void:
	_balls.append({"to": to, "left": wait, "foe": foe, "pid": pid})
	_shot.rpc(from, to, wait, foe)


func _srv_balls(delta: float) -> void:
	for i in range(_balls.size() - 1, -1, -1):
		var ball: Dictionary = _balls[i]
		ball.left -= delta
		if ball.left > 0.0:
			continue
		_balls.remove_at(i)
		var hit: bool = false
		if ball.foe:
			for index in main.boats.size():
				if not Ship.is_ship(int(main.boats[index].type)):
					if _flat(main.boats[index].pos, ball.to) < 3.0:
						hit = true
						main.wear.srv_harm(index, 40.0)
						break
				elif Ship.gap(main.on_boat(index, ball.to)) < 0.9:
					hit = true
					main.wear.srv_harm(index, 5.0 if not _srv_knock(index) else 20.0)
					break
		elif not raider.is_empty():
			var p: Vector3 = Transform3D(Basis(Vector3.UP, raider.yaw), raider.pos).affine_inverse() * Vector3(ball.to)
			hit = absf(p.x) < RAIDER_BEAM + 1.6 and absf(p.z) < RAIDER_LONG * 0.5 + 1.2
		_landed.rpc(ball.to, hit, ball.foe)
		if hit and not ball.foe:
			_srv_struck(1 + main.level("guns"))


func _srv_struck(blow: int) -> void:
	raider.hp = maxi(int(raider.hp) - blow, 0)
	_raider_hurt.rpc(raider.hp)
	if int(raider.hp) > 0:
		return
	var pay: int = randi_range(110, 160) + 12 * int(raider.max)
	main.crew.wallet = int(main.crew.wallet) + pay
	main._crew_dirty = true
	_srv_leave("sunk", pay)
	main.voyage.srv_quest("sink", 0, 1)
	if chart().is_empty() and randf() < 0.5:
		_srv_new_chart(main.boats[0].pos)


## Something hit the hull. Iron plating turns some of it away. Returns whether it got through.
func _srv_knock(index: int) -> bool:
	if randf() < 0.2 * main.level("plate"):
		_glanced.rpc(index)
		return false
	srv_hole(index)
	return true


## One more hole below the waterline, if there's anywhere left to put one.
func srv_hole(index: int) -> void:
	if not hulls.has(index):
		hulls[index] = {"holes": {}, "water": 0.0}
	var free: Array[int] = []
	for i in LEAKS.size():
		if not hulls[index].holes.has(i):
			free.append(i)
	if free.is_empty():
		return
	hulls[index].holes[free[randi() % free.size()]] = TAPS
	_set_hulls.rpc(hulls)
	_sprung.rpc(index)


func _srv_water(delta: float) -> void:
	var out: int = _crewed_ship()
	if out >= 0 and main.world.rough > 1.35:
		# A gale finds the weak planks.
		_storm_t -= delta
		if _storm_t <= 0.0:
			_storm_t = randf_range(40.0, 65.0)
			_srv_knock(out)
	for index: int in hulls.keys():
		var row: Dictionary = hulls[index]
		var holes: int = row.holes.size()
		if holes > 0:
			row.water = minf(float(row.water) + (LEAK_RATE * holes - 1.1 * main.level("pump")) * delta, 100.0)
			row.water = maxf(float(row.water), 0.0)
		else:
			row.water = maxf(float(row.water) - (6.0 + 5.0 * main.level("pump")) * delta, 0.0)
			if float(row.water) <= 0.0:
				hulls.erase(index)
				_set_hulls.rpc(hulls)
				continue
		if float(row.water) >= 100.0 and not raider.is_empty():
			# Too low in the water to argue. They help themselves and go.
			var taken: int = mini(int(int(main.crew.wallet) * 0.25), 150)
			main.crew.wallet = int(main.crew.wallet) - taken
			main._crew_dirty = true
			row.holes.clear()
			_set_hulls.rpc(hulls)
			_srv_leave("rich", taken)


## A blow of the hammer. Returns false if there's no leak in reach.
func srv_patch(pid: int, index: int, p: Vector3) -> bool:
	var which: int = near_leak(index, p)
	if which < 0:
		return false
	var holes: Dictionary = hulls[index].holes
	holes[which] = int(holes[which]) - 1
	main._gesture.rpc(pid, "reach")
	if int(holes[which]) <= 0:
		holes.erase(which)
		main.wear.srv_mend(index, 4.0)
		main._note.rpc_id(pid, "Patched! Now the pumps can catch up" if holes.is_empty() else "Patched! %d to go" % holes.size(), "bank")
	else:
		main._note.rpc_id(pid, "", "snap")
	_set_hulls.rpc(hulls)
	return true


# ------------------------------------------------------------------ host: the net

## E at the winch: over the side with it, or back aboard with whatever's in it.
func srv_net(pid: int, index: int) -> void:
	if not on():
		main._note.rpc_id(pid, "The net's too big for a lake. Save it for the deep sea", "tick")
		return
	var at: Vector3 = main.boats[index].pos
	if net.is_empty():
		if main.world.height(at.x, at.z) > -6.0:
			main._note.rpc_id(pid, "Too shallow for the net. Find deeper water", "tick")
			return
		net = {"ship": index, "fill": 0.0}
		_set_net.rpc(net)
		main._note.rpc_id(pid, "The net's down. Sail steadily, and keep off the shallows", "splash")
		return
	if int(net.ship) != index:
		main._note.rpc_id(pid, "The net's out behind the other ship", "tick")
		return
	var fill: float = net.fill
	net = {}
	_set_net.rpc(net)
	_srv_empty(pid, fill)


func _srv_empty(pid: int, fill: float) -> void:
	var count: int = int(fill * (10 + 5 * main.level("trawl")) / 100.0)
	if count <= 0:
		main._note.rpc_id(pid, "Seaweed. Drag it for longer next time", "plop")
		return
	var worth: int = 0
	var over: int = 0
	for i in count:
		var fish: int = main._pick_fish(0.12, 0)
		if fish == Kit.FUSEFISH:
			fish = 1
		var pay: int = Kit.FISH[fish][1]
		if main._srv[pid].items.size() < main.pack.room() and main.pack.srv_add(pid, fish, pay, float(Kit.FISH[fish][9])):
			worth += pay
		else:
			over += pay if main.level("ice") > 0 else maxi(int(pay * 0.5), 1)
		main.voyage.srv_landed(fish)
	main._srv[pid].caught += count
	main.crew.wallet = int(main.crew.wallet) + over
	main._srv_job("count", count)
	main._dirty = true
	main._crew_dirty = true
	_gather.rpc(pid, count, worth, over)
	if fill > 50.0 and randf() < 0.25:
		srv_uncork(pid)


func _srv_trawl(delta: float) -> void:
	if net.is_empty():
		return
	var index: int = net.ship
	if index >= main.boats.size():
		net = {}
		_set_net.rpc(net)
		return
	var b: Dictionary = main.boats[index]
	if main.world.height(b.pos.x, b.pos.z) > -4.0:
		net = {}
		_set_net.rpc(net)
		main._toast.rpc("The net caught on the bottom, and everything got out", 1)
		return
	var pace: float = absf(float(b.speed))
	if int(b.seats[0]) != 0 and pace > NET_BEST.x:
		net.fill = minf(float(net.fill) + (2.7 if pace < NET_BEST.y else 1.0) * delta, 100.0)


# ------------------------------------------------------------------ host: bottles and treasure

func _srv_bottle(delta: float) -> void:
	if bottle != Vector3.INF:
		var near: float = 9999.0
		for pid: int in main._srv:
			if not main.players.has(pid) or main._srv[pid].down > 0.0:
				continue
			var at: Vector3 = main.players[pid].global_position
			near = minf(near, _flat(at, bottle))
			var seat: Array = main.seat_of(pid)
			var in_reach: bool = _flat(at, bottle) < 3.6 and at.y > -4.0
			if not seat.is_empty() and Ship.is_ship(int(main.boats[seat[0]].type)):
				in_reach = Ship.gap(main.on_boat(int(seat[0]), bottle)) < 3.0
			if in_reach:
				bottle = Vector3.INF
				_set_bottle.rpc(bottle)
				srv_uncork(pid)
				return
		if near > 190.0:
			bottle = Vector3.INF
			_set_bottle.rpc(bottle)
		return
	_bottle_t -= delta
	if _bottle_t > 0.0:
		return
	_bottle_t = 5.0
	var who: Vector3 = _far_player()
	if who == Vector3.INF:
		return
	for attempt in 12:
		var a: float = randf() * TAU
		var at: Vector3 = Vector3(who.x + sin(a) * 62.0, 0, who.z + cos(a) * 62.0)
		if main.world.height(at.x, at.z) < -4.0:
			_bottle_t = randf_range(80.0, 140.0)
			bottle = at
			_set_bottle.rpc(bottle)
			return


## Half of them hold a map. The rest hold somebody's thoughts.
func srv_uncork(pid: int) -> void:
	if chart().is_empty() and randf() < 0.65 and _srv_new_chart(main.players[pid].global_position):
		return
	var pay: int = randi_range(12, 30)
	main.crew.wallet = int(main.crew.wallet) + pay
	main._crew_dirty = true
	_read_note.rpc(randi() % NOTES.size(), pay)


## Marks a beach somewhere within a few minutes' sail. Returns false if nothing suits.
func _srv_new_chart(from: Vector3) -> bool:
	var places: Array = []
	for isle: Dictionary in main.world.ocean.isles_near(from, 750.0):
		if _flat(isle.pos, from) > 170.0 and int(isle.kind) != main.world.ocean.VOLCANO:
			places.append(isle)
	places.shuffle()
	for isle: Dictionary in places:
		for attempt in 20:
			var a: float = randf() * TAU
			var r: float = randf_range(5.0, float(isle.size) * 0.95)
			var at: Vector3 = isle.pos + Vector3(sin(a) * r, 0, cos(a) * r)
			at.y = main.world.height(at.x, at.z)
			if at.y < 0.45 or at.y > 3.5 or (isle.lived_in and _flat(at, isle.camp) < 10.0):
				continue
			var pay: int = 120 + int(_flat(at, from) * 0.18) + randi_range(0, 60)
			main.crew.chart = {"name": isle.name, "pos": at, "pay": pay}
			main._crew_dirty = true
			_digs = 0
			_new_chart.rpc(isle.name, int(_flat(at, from)))
			return true
	return false


# ------------------------------------------------------------------ host: E on land

func srv_use(pid: int, at: Vector3) -> bool:
	if not on() or not main.seat_of(pid).is_empty():
		return false
	if near_cross(at):
		_digs += 1
		main._gesture.rpc(pid, "reach")
		_dug.rpc(chart().pos)
		if _digs >= 4:
			var pay: int = chart().pay
			_digs = 0
			main.crew.chart = {}
			main.crew.wallet = int(main.crew.wallet) + pay
			main._srv_job("dig", 1)
			main._flush()
			_struck_gold.rpc(pay)
		return true
	var isle: Dictionary = near_board(at)
	if isle.is_empty():
		return false
	var freight: Dictionary = cargo()
	if freight.is_empty():
		_srv_load(pid, isle)
	elif freight.key == isle.key:
		main.crew.cargo = {}
		main.crew.wallet = int(main.crew.wallet) + int(freight.pay)
		main.crew.loads = int(main.crew.get("loads", 0)) + 1
		main._flush()
		_delivered.rpc(freight.what, isle.name, int(freight.pay), int(main.crew.loads))
		main.voyage.srv_quest("deliver", 0, 1)
	else:
		main._note.rpc_id(pid, "You've still got %s aboard for %s" % [freight.what, freight.name], "tick")
	return true


func _srv_load(pid: int, isle: Dictionary) -> void:
	var places: Array = []
	for reach: float in [900.0, 1600.0]:
		for other: Dictionary in main.world.ocean.isles_near(isle.pos, reach):
			if other.lived_in and other.key != isle.key:
				places.append(other)
		if not places.is_empty():
			break
	if places.is_empty():
		main._note.rpc_id(pid, "Nothing going out today", "tick")
		return
	places.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _flat(a.pos, isle.pos) < _flat(b.pos, isle.pos))
	var to: Dictionary = places[randi() % mini(places.size(), 4)]
	var far: float = _flat(to.pos, isle.pos)
	main.crew.cargo = {"key": to.key, "name": to.name, "pos": to.camp, "what": GOODS[randi() % GOODS.size()], "pay": 45 + int(far * 0.16)}
	main._flush()
	_loaded_up.rpc(main.crew.cargo.what, to.name, int(far), int(main.crew.cargo.pay))


# ------------------------------------------------------------------ host: whales

func _srv_whale(delta: float) -> void:
	if not whale.is_empty():
		return
	_whale_t -= delta
	if _whale_t > 0.0 or not raider.is_empty():
		return
	_whale_t = 5.0
	var who: Vector3 = _far_player()
	if who != Vector3.INF:
		srv_call_whale(who, randf() < 0.12)


func srv_call_whale(who: Vector3, white: bool) -> bool:
	for attempt in 20:
		var a: float = randf() * TAU
		var way: Vector3 = Vector3(sin(a), 0, cos(a))
		# Passes about forty metres off, with you beside the middle of its path.
		var from: Vector3 = Vector3(who.x, 0, who.z) + Vector3(way.z, 0, -way.x) * 40.0 - way * 90.0
		var deep: bool = true
		for i in 14:
			var q: Vector3 = from + way * i * 15.0
			deep = deep and main.world.height(q.x, q.z) < -9.0
		if deep:
			_whale_up.rpc(from, way, white, 0.0, false)
			return true
	return false


## Somebody got it in the frame.
func srv_photo(pid: int) -> void:
	if not on() or whale.is_empty() or bool(whale.shot) or not main.players.has(pid):
		return
	if _flat(whale_spot(whale, float(whale.age))[0], main.players[pid].global_position) > 85.0:
		return
	var pay: int = 220 if whale.white else 60
	main.crew.wallet = int(main.crew.wallet) + pay
	main._crew_dirty = true
	_whale_shot.rpc(pid, pay, whale.white)
	main.voyage.srv_quest("whale", 0, 1)


# ------------------------------------------------------------------ asked by players

@rpc("any_peer", "call_local", "reliable")
func _req_shot(to: Vector3) -> void:
	var pid: int = main._from()
	if not main.hosting() or not main.playing() or not main.rests.has(pid) or not main.players.has(pid) or not to.is_finite():
		return
	var spot: Array = Ship.SPOTS[int(main.rests[pid])]
	var seat: Array = main.seat_of(pid)
	if spot[0] != "gun" or seat.is_empty() or main._clock < float(_loaded.get(pid, 0.0)):
		return
	var aim: Vector3 = main.on_boat(int(seat[0]), to)
	var side: float = signf(spot[1].x)
	var from: Vector3 = main.from_boat(int(seat[0]), spot[1] + Vector3(1.5 * side, 1.0, 0))
	var far: float = _flat(from, to)
	if aim.x * side < 4.0 or far > GUN_FAR + 15.0:
		main._note.rpc_id(pid, "This one only points to %s. Try the other gun" % ("starboard" if side > 0.0 else "port") if aim.x * side < 4.0 else "Out of range", "tick")
		return
	_loaded[pid] = main._clock + reload() - 0.15
	_srv_launch_ball(from, to, maxf(far / BALL_SPEED, 0.15), false, pid)


# ------------------------------------------------------------------ news from the host

@rpc("authority", "call_remote", "reliable")
func _forget() -> void:
	clear()


@rpc("authority", "call_local", "reliable")
func _raider_up(called: String, hp: int, most: int, at: Vector3, yaw: float) -> void:
	raider = {"name": called, "hp": hp, "max": most, "pos": at, "yaw": yaw, "speed": 0.0, "view": at, "view_yaw": yaw}
	if _raider_node != null:
		_raider_node.queue_free()
	_raider_node = _make_raider()
	add_child(_raider_node)
	_raider_node.position = at
	main.sfx.play("horn", 0.6)
	main.hud.announce(called, "Pirates! Get to a cannon, or run for it", 4.5)


@rpc("authority", "call_remote", "unreliable_ordered")
func _move_raider(at: Vector3, yaw: float, speed: float) -> void:
	if not raider.is_empty():
		raider.pos = at
		raider.yaw = yaw
		raider.speed = speed


@rpc("authority", "call_local", "reliable")
func _raider_hurt(hp: int) -> void:
	if not raider.is_empty():
		raider.hp = hp


@rpc("authority", "call_local", "reliable")
func _raider_off(how: String, coins: int) -> void:
	var called: String = raider.get("name", "The raider")
	raider = {}
	var node: Node3D = _raider_node
	_raider_node = null
	if how == "sunk":
		main.sfx.play("win")
		main.hud.announce("%s goes down!" % called, "+%d coins fished out of the wreckage" % coins, 4.5)
		main.trophy("raider")
	elif how == "rich":
		main.sfx.play("hooked", 0.7)
		main.hud.toast("They came aboard and took %d coins" % coins if coins > 0 else "They came aboard, found nothing, and left disappointed", 1)
	else:
		main.hud.toast("%s gives up the chase" % called, 2)
	if node == null:
		return
	var tw: Tween = node.create_tween()
	if how == "sunk":
		main.world.splash(node.position, 3.0)
		tw.tween_property(node, "rotation:z", 0.7, 2.6).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(node, "rotation:x", 0.45, 3.4).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(node, "position:y", -14.0, 5.5).set_ease(Tween.EASE_IN)
	else:
		# Off over the horizon.
		tw.tween_property(node, "position", node.position - node.global_transform.basis.z * 190.0, 13.0).set_ease(Tween.EASE_IN)
	tw.tween_callback(node.queue_free)


@rpc("authority", "call_local", "reliable")
func _shot(from: Vector3, to: Vector3, wait: float, foe: bool) -> void:
	var ball: Node3D = Node3D.new()
	add_child(ball)
	Kit.add(ball, Kit.ball(0.24 if not foe else 0.3), Color(0.08, 0.08, 0.1), Vector3.ZERO)
	var trail: GPUParticles3D = Kit.particles(22, 0.6, Color(0.85, 0.85, 0.88, 0.5), 0.4, Vector3(0.05, 0.05, 0.05), Vector2(0.0, 0.2), Vector3.ZERO, 0.0)
	ball.add_child(trail)
	ball.position = from
	_flying.append({"node": ball, "from": from, "to": to, "age": 0.0, "wait": wait, "high": 0.6 + _flat(from, to) * (0.05 if not foe else 0.14)})
	main.world.dust(from + (to - from).normalized() * 0.8, 26)
	main.sfx.play("boom", 1.25 if not foe else 0.9)


@rpc("authority", "call_local", "reliable")
func _landed(at: Vector3, hit: bool, foe: bool) -> void:
	if not hit:
		main.world.splash(at, 2.2)
		main.sfx.play("splash", 0.8)
		return
	main.sfx.play("snap", 0.55)
	main.sfx.play("boom", 1.6)
	var bits: GPUParticles3D = Kit.particles(30, 1.1, Color(0.5, 0.34, 0.2), 0.28, Vector3(0.4, 0.3, 0.4), Vector2(3.0, 7.0), Vector3(0, -12.0, 0), 0.0)
	bits.one_shot = true
	bits.explosiveness = 0.95
	add_child(bits)
	bits.position = at + Vector3(0, 1.6, 0)
	bits.emitting = true
	get_tree().create_timer(1.8).timeout.connect(bits.queue_free)
	var me: Node3D = main.my_player()
	if foe and me != null and me.on_ship:
		me.shake = 0.7


@rpc("authority", "call_local", "reliable")
func _sprung(index: int) -> void:
	var me: Node3D = main.my_player()
	if me == null or not me.on_ship:
		return
	var seat: Array = main.seat_of(me.id)
	if not seat.is_empty() and int(seat[0]) == index:
		main.sfx.play("snap", 0.7)
		main.hud.toast("We've sprung a leak! Get below and tap E on it", 1)


@rpc("authority", "call_local", "reliable")
func _glanced(index: int) -> void:
	var me: Node3D = main.my_player()
	if me == null or not me.on_ship:
		return
	var seat: Array = main.seat_of(me.id)
	if not seat.is_empty() and int(seat[0]) == index:
		main.sfx.play("snap", 1.7)
		main.hud.toast("It bounced off the plating!", 2)


@rpc("authority", "call_local", "reliable")
func _set_hulls(data: Dictionary) -> void:
	hulls = data


@rpc("authority", "call_local", "reliable")
func _set_net(row: Dictionary) -> void:
	net = row


@rpc("authority", "call_local", "reliable")
func _gather(pid: int, count: int, worth: int, over: int) -> void:
	main.sfx.play("catch")
	main.hud.toast("%s hauled in %d fish%s%s" % ["You" if main.is_me(pid) else main.who(pid), count, "  +%d in the bag" % worth if worth > 0 else "", "  +%d coins for the rest" % over if over > 0 else ""], 2)


@rpc("authority", "call_local", "reliable")
func _set_bottle(at: Vector3) -> void:
	bottle = at
	if at != Vector3.INF:
		main.hud.toast("Something's glinting in the water nearby", 0)


@rpc("authority", "call_local", "reliable")
func _read_note(which: int, pay: int) -> void:
	main.voyage.speech = ["A message in a bottle", NOTES[which], 8.0]
	main.sfx.play("free")
	main.hud.toast("There were %d coins in it as well" % pay, 0)


@rpc("authority", "call_local", "reliable")
func _new_chart(called: String, far: int) -> void:
	main.sfx.play("win")
	main.hud.announce("A treasure map!", "X marks a spot on %s, %d metres away" % [called, far], 5.0)


@rpc("authority", "call_local", "reliable")
func _dug(at: Vector3) -> void:
	main.sfx.play("snap", 0.8)
	main.world.dust(at, 22)


@rpc("authority", "call_local", "reliable")
func _struck_gold(pay: int) -> void:
	main.sfx.play("win")
	main.hud.announce("Treasure!", "+%d coins, and only some of them are chocolate" % pay, 4.5)
	main.trophy("treasure")


@rpc("authority", "call_local", "reliable")
func _loaded_up(what: String, called: String, far: int, pay: int) -> void:
	main.sfx.play("buy")
	main.hud.announce("Cargo aboard", "Take the %s to %s, %d metres away, for %d coins" % [what, called, far, pay] if not what.begins_with("a ") and not what.begins_with("one ") else "Take %s to %s, %d metres away, for %d coins" % [what, called, far, pay], 5.0)


@rpc("authority", "call_local", "reliable")
func _delivered(what: String, called: String, pay: int, loads: int) -> void:
	main.sfx.play("win")
	main.hud.announce("Delivered!", "%s has its %s  +%d coins" % [called, what.trim_prefix("a ").trim_prefix("one "), pay], 4.5)
	if loads >= 5:
		main.trophy("post")


@rpc("authority", "call_local", "reliable")
func _whale_up(from: Vector3, way: Vector3, white: bool, age: float, taken: bool) -> void:
	whale = {"from": from, "way": way, "white": white, "age": age, "shot": taken}
	if _whale_node != null:
		_whale_node.queue_free()
	_whale_node = _make_whale(white)
	add_child(_whale_node)
	_whale_node.position = from - Vector3(0, 12.0, 0)
	main.sfx.play("horn", 0.32)
	main.hud.toast("Something huge is coming up for air", 0)


@rpc("authority", "call_local", "reliable")
func _whale_shot(pid: int, pay: int, white: bool) -> void:
	if not whale.is_empty():
		whale.shot = true
	main.sfx.play("win")
	main.hud.toast("%s photographed %s  +%d coins from Dr. Fathom" % ["You" if main.is_me(pid) else main.who(pid), "THE WHITE WHALE" if white else "a whale", pay], 2)
	if white:
		main.trophy("white")


# ------------------------------------------------------------------ drawing it all

func _process(delta: float) -> void:
	if main.phase == "menu" or main.phase == "lobby":
		if not raider.is_empty() or not whale.is_empty() or not hulls.is_empty() or _cross != null or _net_node != null or _bottle_node != null:
			clear()
		return
	if main.frozen():
		return
	gun_t = maxf(gun_t - delta, 0.0)
	_fit_ships()
	_wake_t -= delta
	_draw_balls(delta)
	_draw_holds()
	if main.world.reef == null:
		return
	if not raider.is_empty() and _raider_node != null:
		_draw_raider(delta)
	if not whale.is_empty():
		_draw_whale(delta)
	_draw_bottle()
	_draw_net()
	_draw_cross()
	if _wake_t <= 0.0:
		_wake_t = 0.2


## Puts whatever the crew has bought onto their ships, whenever either of them changes.
func _fit_ships() -> void:
	var have: Dictionary = {}
	var all: bool = true
	for row: Array in Kit.SHIPYARD[4]:
		if row[0] != "up":
			continue
		have[row[1]] = main.level(row[1])
		all = all and main.maxed(row[1])
	var now: String = str(have)
	for i in mini(main.boats.size(), main.world._boats.size()):
		if not Ship.is_ship(int(main.boats[i].type)):
			continue
		var boat: Node3D = main.world._boats[i]
		if boat.get_meta("fitted", "") == now:
			continue
		boat.set_meta("fitted", now)
		var old: Node = boat.get_node_or_null("Fittings")
		if old != null:
			boat.remove_child(old)
			old.queue_free()
		boat.add_child(Ship.fittings(have))
		if all:
			main.trophy("fitted")


func _draw_balls(delta: float) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		var ball: Dictionary = _flying[i]
		ball.age += delta
		var k: float = ball.age / ball.wait
		if k >= 1.0:
			ball.node.queue_free()
			_flying.remove_at(i)
			continue
		ball.node.position = ball.from.lerp(ball.to, k) + Vector3(0, 4.0 * ball.high * k * (1.0 - k), 0)


func _draw_raider(delta: float) -> void:
	var k: float = clampf(delta * 8.0, 0.0, 1.0)
	raider.view = raider.view.lerp(raider.pos, k)
	raider.view_yaw = lerp_angle(raider.view_yaw, raider.yaw, k)
	var at: Vector3 = raider.view
	var ahead: Vector3 = Vector3(-sin(raider.view_yaw), 0, -cos(raider.view_yaw))
	var bow: float = main.world.level_at(at.x + ahead.x * 7.0, at.z + ahead.z * 7.0)
	var stern: float = main.world.level_at(at.x - ahead.x * 7.0, at.z - ahead.z * 7.0)
	_raider_node.position = Vector3(at.x, (bow + stern) * 0.5, at.z)
	_raider_node.rotation = Vector3(atan2(bow - stern, 14.0), raider.view_yaw, sin(Time.get_ticks_msec() * 0.0008) * 0.05)
	var smoke: GPUParticles3D = _raider_node.get_node("Smoke")
	smoke.emitting = int(raider.hp) * 2 <= int(raider.max)
	if _wake_t <= 0.0 and float(raider.speed) > 2.0:
		main.world.ripple(at - ahead * 8.5, 3.6)


func _draw_whale(delta: float) -> void:
	var before: Vector3 = _whale_node.position
	whale.age = float(whale.age) + delta
	if float(whale.age) > WHALE_TIME:
		whale = {}
		_whale_node.queue_free()
		_whale_node = null
		_whale_t = randf_range(130.0, 230.0)
		return
	var row: Array = whale_spot(whale, float(whale.age))
	_whale_node.position = row[0]
	_whale_node.rotation = row[1]
	var spout: GPUParticles3D = _whale_node.get_node("Spout")
	spout.emitting = fmod(float(whale.age) * 0.55 - PI * 0.35, TAU) < 0.9 and float(whale.age) > 4.0
	# Something that size makes a hole in the sea.
	if before.y > 0.6 and row[0].y <= 0.6:
		main.world.splash(row[0], 5.0)
		main.sfx.play("splash", 0.45)
	elif before.y < 0.0 and row[0].y >= 0.0:
		main.world.splash(row[0], 3.2)


func _draw_bottle() -> void:
	if bottle == Vector3.INF:
		if _bottle_node != null:
			_bottle_node.queue_free()
			_bottle_node = null
		return
	if _bottle_node == null:
		_bottle_node = Node3D.new()
		add_child(_bottle_node)
		var glass: Node3D = Node3D.new()
		_bottle_node.add_child(glass)
		glass.rotation.x = 0.9
		Kit.add(glass, Kit.lathe([Vector2(0.02, 0), Vector2(0.22, 0.02), Vector2(0.22, 0.55), Vector2(0.08, 0.75), Vector2(0.08, 1.0)], 14), Color(0.35, 0.75, 0.55), Vector3(0, -0.3, 0), 0.4)
		Kit.add(glass, Kit.tube(0.09, 0.08, 0.14), Color(0.72, 0.52, 0.34), Vector3(0, 0.75, 0))
		Kit.no_shadow(Kit.add(_bottle_node, Kit.tube(0.05, 0.05, 7.0), Color(1.0, 0.9, 0.55, 0.45), Vector3(0, 3.8, 0), 2.0))
	var time: float = Time.get_ticks_msec() * 0.001
	_bottle_node.position = Vector3(bottle.x, main.world.level_at(bottle.x, bottle.z) + 0.1, bottle.z)
	_bottle_node.rotation = Vector3(0, time * 0.4, sin(time * 1.7) * 0.2)


## Two ropes over the stern, and a row of floats that shows where the mouth of the net is.
func _draw_net() -> void:
	if net.is_empty() or int(net.ship) >= main.boats.size():
		if _net_node != null:
			_net_node.queue_free()
			_net_node = null
		return
	if _net_node == null:
		_net_node = Node3D.new()
		add_child(_net_node)
		for i in 9:
			Kit.add(_net_node, Kit.ball(0.27), [Color(0.95, 0.45, 0.2), Color(0.95, 0.92, 0.85)][i % 2], Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			Kit.add(_net_node, Kit.tube(0.03, 0.03, 1.0), Color(0.78, 0.68, 0.5), Vector3.ZERO)
	var frame: Transform3D = main.world.boat_frame(int(net.ship))
	var ends: Array[Vector3] = []
	for i in 9:
		var k: float = i / 8.0 * 2.0 - 1.0
		var at: Vector3 = frame * Vector3(k * 4.2, 0, 20.0 + (1.0 - k * k) * 5.0)
		at.y = main.world.level_at(at.x, at.z) + 0.08
		_net_node.get_child(i).position = at
		if i == 0 or i == 8:
			ends.append(at)
	for i in 2:
		var from: Vector3 = frame * Vector3([-1.7, 1.7][i], Ship.DECK + 0.7, 9.8)
		var rope: MeshInstance3D = _net_node.get_child(9 + i)
		var along: Vector3 = ends[i] - from
		rope.transform = Transform3D(Basis(Quaternion(Vector3.UP, along.normalized())) * Basis.from_scale(Vector3(1, along.length(), 1)), (from + ends[i]) * 0.5)


func _draw_cross() -> void:
	var spot: Vector3 = chart().get("pos", Vector3.INF) if main.deep_sea() else Vector3.INF
	if spot == _cross_at:
		return
	_cross_at = spot
	if _cross != null:
		_cross.queue_free()
		_cross = null
	if spot == Vector3.INF:
		return
	_cross = Node3D.new()
	add_child(_cross)
	_cross.position = spot
	for turn: float in [-0.78, 0.78]:
		Kit.add(_cross, Kit.box(Vector3(2.0, 0.07, 0.34)), Color(0.85, 0.16, 0.14), Vector3(0, 0.12, 0), 0.5).rotation.y = turn
	Kit.no_shadow(Kit.add(_cross, Kit.tube(0.06, 0.06, 14.0), Color(1.0, 0.82, 0.35, 0.4), Vector3(0, 7.0, 0), 2.0))


## Water in the hold, and a jet from every hole.
func _draw_holds() -> void:
	for index: int in _holds.keys():
		if not hulls.has(index) or index >= main.boats.size():
			_holds[index].node.queue_free()
			_holds.erase(index)
	for index: int in hulls:
		if index >= main.boats.size():
			continue
		if not _holds.has(index):
			var made: Node3D = Node3D.new()
			add_child(made)
			var sheet: MeshInstance3D = MeshInstance3D.new()
			sheet.material_override = Kit.material(Color(0.12, 0.38, 0.5, 0.72), 0.05, 0.08)
			made.add_child(sheet)
			_holds[index] = {"node": made, "sheet": sheet, "level": -1, "jets": {}}
		var row: Dictionary = _holds[index]
		row.node.global_transform = main.world.boat_frame(index)
		var level: int = ceili(float(hulls[index].water) / 4.0)
		if level != int(row.level):
			row.level = level
			row.sheet.visible = level > 0
			row.sheet.mesh = _pool(Ship.HOLD + 0.02 + level * 0.034) if level > 0 else null
		for which: int in row.jets.keys():
			if not hulls[index].holes.has(which):
				row.jets[which].queue_free()
				row.jets.erase(which)
		for which: int in hulls[index].holes:
			if not row.jets.has(which):
				row.jets[which] = _make_jet(which)
				row.node.add_child(row.jets[which])


## The surface of the water in the hold when it stands at one height.
static func _pool(y: float) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in 21:
		var z: float = lerpf(-6.7, 8.5, i / 20.0)
		var wide: float = Ship.half_at(z, y) - 0.08
		st.add_vertex(Vector3(-wide, y, z))
		st.add_vertex(Vector3(wide, y, z))
	for i in 20:
		for corner: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + corner)
	return st.commit()


func _make_jet(which: int) -> Node3D:
	var at: Vector3 = leak_at(which)
	var side: float = -signf(at.x)
	var jet: Node3D = Node3D.new()
	jet.position = at
	var hole: MeshInstance3D = Kit.add(jet, Kit.ball(0.2), Color(0.03, 0.05, 0.08), Vector3.ZERO)
	hole.scale = Vector3(0.25, 1.0, 1.3)
	for i in 3:
		Kit.add(jet, Kit.box(Vector3(0.05, 0.1, 0.55)), Color(0.4, 0.27, 0.17), Vector3(0.03 * side, -0.2 + i * 0.2, 0)).rotation.x = 0.5 - i * 0.55
	var spray: GPUParticles3D = Kit.particles(46, 0.7, Color(0.8, 0.94, 1.0, 0.85), 0.13, Vector3(0.02, 0.08, 0.08), Vector2(0.1, 0.5), Vector3(3.6 * side, -5.0, 0), 0.0)
	spray.local_coords = true
	jet.add_child(spray)
	return jet


# ------------------------------------------------------------------ models

## Captain Oinkbeard has a lot of cousins.
func _make_raider() -> Node3D:
	var ship: Node3D = Node3D.new()
	var made: Node3D = Node3D.new()
	var tar: Color = Color(0.13, 0.11, 0.13)
	var wood: Color = Color(0.36, 0.22, 0.15)
	var red: Color = Color(0.62, 0.12, 0.12)
	var pink: Color = Color(1.0, 0.56, 0.66)
	var brass: Color = Color(0.9, 0.68, 0.3)
	made.add_child(Kit.hull(RAIDER_BEAM, RAIDER_LONG, 1.0, 3.0, tar))
	made.add_child(Kit.deck(RAIDER_BEAM, RAIDER_LONG, 1.0, 3.0, 2.2, wood))
	Kit.add(made, Kit.rail(RAIDER_BEAM, RAIDER_LONG, 1.0, 3.0, 0.13), red, Vector3.ZERO)
	# A high stern with a lit window either side of nothing much.
	Kit.add(made, Kit.box(Vector3(4.0, 1.7, 3.0)), tar.lightened(0.06), Vector3(0, 3.0, 6.6))
	Kit.add(made, Kit.box(Vector3(4.3, 0.16, 3.3)), red, Vector3(0, 3.9, 6.6))
	for x: float in [-1.2, 0.0, 1.2]:
		Kit.add(made, Kit.box(Vector3(0.7, 0.7, 0.08)), Color(1.0, 0.62, 0.25), Vector3(x, 3.1, 8.13), 2.4)
	for side: float in [-1.0, 1.0]:
		for z: float in [-3.0, -0.4, 2.2]:
			var gun: MeshInstance3D = Kit.add(made, Kit.tube(0.15, 0.22, 1.7), Color(0.2, 0.2, 0.23), Vector3(2.5 * side, 2.55, z))
			gun.rotation.z = PI * 0.5 * -side
	# Two masts of black sail, with a snout on the big one.
	for mast: Array in [[-3.4, 9.6, 1.0], [2.2, 8.4, 0.82]]:
		Kit.add(made, Kit.tube(0.11, 0.18, mast[1]), wood, Vector3(0, 2.0 + mast[1] * 0.5, mast[0]))
		for row: Array in [[0.42, 3.0, 2.7], [0.76, 2.2, 2.0]]:
			var y: float = 2.0 + float(mast[1]) * float(row[0])
			var wide: float = row[1] * mast[2]
			Kit.add(made, Kit.tube(0.06, 0.06, wide * 2.1), wood, Vector3(0, y + row[2] * 0.5, mast[0])).rotation.z = PI * 0.5
			# Bellied out with wind.
			for i in 5:
				var k: float = (i - 2) / 2.0
				Kit.add(made, Kit.box(Vector3(wide * 2.0, row[2] * 0.21, 0.05)), Color(0.1, 0.09, 0.11).lightened(0.03 * float(i % 2)), Vector3(0, y + k * row[2] * 0.4, mast[0] - 0.12 - (1.0 - k * k) * 0.5)).rotation.x = k * 0.42
	var snout: Vector3 = Vector3(0, 6.1, -4.12)
	Kit.add(made, Kit.ball(0.95), pink, snout).scale = Vector3(1.15, 1.0, 0.16)
	Kit.add(made, Kit.ball(0.42), pink.darkened(0.18), snout - Vector3(0, 0.15, 0.12)).scale = Vector3(1.2, 0.85, 0.25)
	for side: float in [-1.0, 1.0]:
		Kit.add(made, Kit.ball(0.1), Color(0.3, 0.08, 0.14), snout + Vector3(0.18 * side, -0.15, -0.24)).scale.z = 0.4
		Kit.add(made, Kit.ball(0.12), Color(0.05, 0.04, 0.05), snout + Vector3(0.42 * side, 0.35, -0.13)).scale.z = 0.4
		var bone: MeshInstance3D = Kit.add(made, Kit.tube(0.09, 0.09, 3.0), Color(0.93, 0.9, 0.82), snout + Vector3(0, -1.05, 0.05))
		bone.rotation.z = PI * 0.5 + 0.35 * side
	Kit.fin(made, [Vector3(0, 11.6, -3.4), Vector3(0, 11.2, -1.4), Vector3(0, 10.7, -3.4)], red)
	# The crew. They don't do much, but they do it proudly.
	for spot: Vector3 in [Vector3(0, 3.98, 6.2), Vector3(-1.1, 2.2, -0.6), Vector3(1.2, 2.2, 1.0), Vector3(0.4, 2.2, -5.6)]:
		Kit.add(made, Kit.ball(0.42), pink, spot + Vector3(0, 0.5, 0)).scale = Vector3(1.0, 1.05, 1.1)
		Kit.add(made, Kit.ball(0.3), pink, spot + Vector3(0, 1.12, -0.08))
		Kit.add(made, Kit.tube(0.12, 0.13, 0.14), pink.darkened(0.15), spot + Vector3(0, 1.1, -0.4)).rotation.x = PI * 0.5
		Kit.add(made, Kit.box(Vector3(0.85, 0.08, 0.36)), tar, spot + Vector3(0, 1.36, -0.05))
		Kit.add(made, Kit.ball(0.27), tar, spot + Vector3(0, 1.42, 0)).scale.y = 0.9
	Kit.add(made, Kit.ball(0.2), Color(1.0, 0.35, 0.2), Vector3(0, 4.6, 8.0), 4.0)
	Kit.add(made, Kit.tube(0.05, 0.07, 3.4), wood, Vector3(0, 4.2, -9.3)).rotation.x = -1.15
	Kit.add(made, Kit.ball(0.16), brass, Vector3(0, 4.9, -10.8))
	Kit.add_mat(ship, Kit.bake(made), null, Vector3.ZERO)
	made.free()
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.4, 0.22)
	lamp.light_energy = 2.2
	lamp.omni_range = 13.0
	ship.add_child(lamp)
	lamp.position = Vector3(0, 5.2, 4.0)
	var smoke: GPUParticles3D = Kit.particles(30, 2.4, Color(0.16, 0.15, 0.17, 0.6), 1.6, Vector3(0.6, 0.1, 1.4), Vector2(1.0, 2.2), Vector3(0.4, 0.8, 0.2), 0.0)
	smoke.name = "Smoke"
	smoke.emitting = false
	ship.add_child(smoke)
	smoke.position = Vector3(0, 2.6, 0.4)
	return ship


func _make_whale(white: bool) -> Node3D:
	var whole: Node3D = Node3D.new()
	var back: Color = Color(0.93, 0.95, 0.98) if white else Color(0.2, 0.31, 0.44)
	var under_side: Color = Color(0.8, 0.86, 0.92) if white else Color(0.62, 0.72, 0.8)
	var made: Node3D = Node3D.new()
	var skin: StandardMaterial3D = Kit.material(Color.WHITE, 0.0, 0.35)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	Kit.add_mat(made, Kit.fish_body([0.5, 1.15, 1.6, 1.85, 1.95, 1.9, 1.65, 1.25, 0.8, 0.42, 0.22], 15.0, 1.05, back, back, 1.0, 0.0), skin, Vector3.ZERO)
	var belly: MeshInstance3D = Kit.add(made, Kit.ball(1.7), under_side, Vector3(0, -0.55, -2.6))
	belly.scale = Vector3(0.95, 0.85, 2.6)
	# Grooves under the chin.
	for i in 5:
		Kit.add(made, Kit.box(Vector3(0.05, 0.1, 5.0)), under_side.darkened(0.25), Vector3(-0.8 + i * 0.4, -1.93 + absf(i - 2.0) * 0.12, -2.8))
	for side: float in [-1.0, 1.0]:
		Kit.fin(made, [Vector3(0.1 * side, 0.1, 6.4), Vector3(3.0 * side, 0.3, 8.6), Vector3(1.6 * side, 0.2, 8.3), Vector3(0, 0.15, 7.6)], back.darkened(0.1))
		Kit.fin(made, [Vector3(1.5 * side, -0.7, -2.8), Vector3(4.2 * side, -1.5, -0.2), Vector3(3.6 * side, -1.4, 0.3), Vector3(1.6 * side, -0.8, -1.2)], back.darkened(0.12))
		Kit.add(made, Kit.ball(0.17), Color(0.03, 0.03, 0.05), Vector3(1.72 * side, -0.25, -4.4))
		Kit.add(made, Kit.ball(0.06), Color(1, 1, 1), Vector3(1.86 * side, -0.18, -4.47), 0.6)
	Kit.fin(made, [Vector3(0, 1.45, 2.6), Vector3(0, 2.15, 4.0), Vector3(0, 1.1, 4.2)], back.darkened(0.12))
	# Barnacles, and a harpoon that never slowed the white one down.
	for i in 12:
		Kit.add(made, Kit.ball(0.1 + 0.03 * float(i % 3)), Color(0.85, 0.84, 0.76), Vector3(sin(i * 2.1) * 0.9, 1.45 + cos(i * 2.1) * 0.12, -5.2 + float(i % 4) * 0.35))
	if white:
		Kit.add(made, Kit.tube(0.04, 0.04, 2.0), Color(0.35, 0.25, 0.18), Vector3(0.7, 2.4, 0.4)).rotation.z = -0.5
	Kit.add_mat(whole, Kit.bake(made), null, Vector3.ZERO)
	made.free()
	var spout: GPUParticles3D = Kit.particles(60, 1.3, Color(0.92, 0.98, 1.0, 0.7), 0.5, Vector3(0.12, 0.05, 0.12), Vector2(6.0, 9.0), Vector3(0, -8.0, 0), 0.0)
	spout.name = "Spout"
	spout.emitting = false
	whole.add_child(spout)
	spout.position = Vector3(0, 1.9, -4.0)
	return whole
