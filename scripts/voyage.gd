extends Node
## The Deep Sea Adventure: diving, harpooning, quests and the people who hand them out.
## The game owns the day, the boats and the stores. This only wakes up on the deep sea map.
## Names starting with srv run on the host.

const Kit := preload("res://scripts/kit.gd")
const Reef := preload("res://scripts/reef.gd")
const PREY: int = 38
const SPEAR_REST: float = 0.9
const VENT_REACH: float = 3.6

var main: Node3D
var speech: Array = ["", "", 0.0]  # who, what, seconds left
var deepest: float = 0.0  # how far down this player has been today

var _prey: Dictionary = {}  # host: id -> [fish, home, radius, seed, speed, hits left]
var _next: int = 1
var _more_t: float = 5.0
var _ready_at: Dictionary = {}  # player -> when their harpoon is loaded again
var _sting_t: Dictionary = {}
var _hint_t: float = 0.0


func on() -> bool:
	return main.deep_sea()


## A clock every screen shares, because the day's clock is already kept in step.
func sea_time() -> float:
	return float(main.crew.day) * main.DAY_TIME + main.DAY_TIME - main.time_left


func limit() -> int:
	return Kit.SUIT_DEPTH[mini(main.level("suit"), Kit.SUIT_DEPTH.size() - 1)]


func reach() -> float:
	return 9.0 + 4.0 * main.level("spear")


func _process(delta: float) -> void:
	if not on() or main.world.reef == null:
		return
	speech[2] = maxf(float(speech[2]) - delta, 0.0)
	main.world.reef.talking = speech[0] if float(speech[2]) > 1.5 else ""
	var viewer: Camera3D = get_viewport().get_camera_3d()
	if viewer != null and not main.frozen():
		main.world.reef.tick(delta, sea_time(), viewer.global_position)
	var me: Node3D = main.my_player()
	if me == null:
		return
	var wet: bool = main.world.under
	main.sfx.set_under(wet)
	if me.under():
		deepest = maxf(deepest, -me.global_position.y)
		if deepest > 40.0 and main.phase == "day":
			main.trophy("abyss")


# ------------------------------------------------------------------ small questions

func near_folk(pos: Vector3) -> int:
	if not on() or pos.y < -1.0:
		return -1
	for i in main.world.reef.folk.size():
		var at: Vector3 = main.world.reef.folk[i]
		if Vector2(at.x - pos.x, at.z - pos.z).length() < 2.7:
			return i
	return -1


func near_vent(pos: Vector3) -> bool:
	for at: Vector3 in main.world.reef.vents:
		if Vector2(at.x - pos.x, at.z - pos.z).length() < VENT_REACH and pos.y - at.y < 7.0:
			return true
	return false


func open_to(index: int) -> bool:
	for need: int in Kit.QUESTS[index][9]:
		if not main.crew.finished.has(need):
			return false
	return true


func is_done(index: int) -> bool:
	return main.crew.quests.has(index) and int(main.crew.quests[index]) >= int(Kit.QUESTS[index][6])


## 0 nothing to say, 1 has a quest, 2 ready to be thanked.
func mark_of(who: int) -> int:
	var best: int = 0
	for i in Kit.QUESTS.size():
		if int(Kit.QUESTS[i][0]) != who or main.crew.finished.has(i):
			continue
		if is_done(i):
			return 2
		if not main.crew.quests.has(i) and open_to(i):
			best = 1
	return best


func folk_name(who: int) -> String:
	return Kit.FOLK[who][0]


## Where a relic lies.
func relic_spot(which: int) -> Vector3:
	var at: Vector3 = main.world.reef.sites[["ship", "bell", "town"][which]]
	var off: Vector3 = [Vector3(6.5, 0, 4.0), Vector3(-6.5, 0, 3.0), Vector3(0, 0, 0)][which]
	var spot: Vector3 = at + off
	# The stone fish sits on top of the steps.
	spot.y = at.y + 1.9 if which == 2 else main.world.height(spot.x, spot.z)
	return spot


# ------------------------------------------------------------------ host: the day

func srv_begin() -> void:
	if not on():
		return
	deepest = 0.0
	_prey.clear()
	_ready_at.clear()
	_sting_t.clear()
	for i in PREY:
		_srv_hatch()
	_all_prey.rpc(_prey)


func srv_welcome(pid: int) -> void:
	if on():
		_all_prey.rpc_id(pid, _prey)


## Puts one more fish somewhere it would live. Most stay near places worth visiting.
func _srv_hatch() -> int:
	var total: float = 0.0
	for row: Array in Kit.DIVE:
		total += float(row[3])
	var roll: float = randf() * total
	var pick: Array = Kit.DIVE[0]
	for row: Array in Kit.DIVE:
		roll -= float(row[3])
		if roll <= 0.0:
			pick = row
			break
	var sites: Array = main.world.reef.sites.values()
	for attempt in 40:
		var mid: Vector3 = Vector3.ZERO
		var far: float = 170.0
		if attempt < 28 and randf() < 0.8:
			mid = sites[randi() % sites.size()]
			far = 26.0
		var a: float = randf() * TAU
		var r: float = sqrt(randf()) * far
		var x: float = mid.x + sin(a) * r
		var z: float = mid.z + cos(a) * r
		var ground: float = main.world.height(x, z)
		var wide: float = randf_range(3.0, 6.5)
		# Clear water all the way round its circle.
		for k in 4:
			ground = maxf(ground, main.world.height(x + cos(k * PI * 0.5) * wide, z + sin(k * PI * 0.5) * wide))
		var low: float = minf(-ground - 2.0, float(pick[2]))
		if low < float(pick[1]) or Vector2(x, z).length() > 178.0:
			continue
		var home: Vector3 = Vector3(x, -randf_range(float(pick[1]), low), z)
		var pace: float = 0.35 if int(pick[0]) == Kit.JELLY else randf_range(0.8, 2.0)
		_prey[_next] = [int(pick[0]), home, wide, randf() * TAU, pace * (1.0 if randf() < 0.5 else -1.0), int(pick[4])]
		_next += 1
		return _next - 1
	return 0


func srv_tick(delta: float) -> void:
	if not on():
		return
	_more_t -= delta
	if _more_t <= 0.0:
		_more_t = 6.0
		if _prey.size() < PREY:
			var id: int = _srv_hatch()
			if id != 0:
				_new_prey.rpc(id, _prey[id])
	_srv_stings(delta)


## Air, pressure and depth for one diver. Returns what it does to their health each second.
func srv_breathe(pid: int, p: Dictionary, at: Vector3, delta: float) -> float:
	if not on():
		return 0.0
	if at.y > -1.6:
		p.air = minf(p.air + 45.0 * delta, 100.0)
		return 0.0
	srv_quest("depth", 0, int(-at.y), true)
	if near_vent(at):
		p.air = minf(p.air + 30.0 * delta, 100.0)
	else:
		p.air = maxf(p.air - 100.0 / float(Kit.TANK_AIR[mini(main.level("tank"), Kit.TANK_AIR.size() - 1)]) * delta, 0.0)
	var harm: float = 0.0
	if p.air <= 0.0:
		harm -= 13.0
	if -at.y > float(limit()) + 1.0:
		harm -= 7.0
	return harm


func _srv_stings(delta: float) -> void:
	for pid: int in main._srv:
		_sting_t[pid] = float(_sting_t.get(pid, 0.0)) - delta
		if float(_sting_t[pid]) > 0.0 or not main.players.has(pid) or main._srv[pid].down > 0.0:
			continue
		var at: Vector3 = main.players[pid].global_position + Vector3(0, 0.9, 0)
		if at.y > -2.0:
			continue
		for id: int in _prey:
			if int(_prey[id][0]) == Kit.JELLY and Reef.swim_spot(_prey[id], sea_time()).distance_to(at) < 1.7:
				_sting_t[pid] = 2.0
				main._srv_hurt(pid, 10.0)
				_stung.rpc_id(pid)
				break


# ------------------------------------------------------------------ host: the harpoon

func srv_spear(pid: int, id: int) -> void:
	if not on() or main.phase != "day" or not main.players.has(pid) or main._clock < float(_ready_at.get(pid, 0.0)):
		return
	var p: Dictionary = main._srv[pid]
	var at: Vector3 = main.players[pid].global_position
	if at.y > -1.0 or p.fs != "idle" or main._held_bait(pid) != 0:
		return
	_ready_at[pid] = main._clock + SPEAR_REST - 0.15
	if id == -1:
		if main._shark_on and main._shark_pos().distance_to(at) < reach() + 6.0:
			main._shark_rest = 30.0
			_shark_shot.rpc(pid, main._shark_pos())
		return
	if not _prey.has(id):
		return
	var row: Array = _prey[id]
	var spot: Vector3 = Reef.swim_spot(row, sea_time())
	if spot.distance_to(at) > reach() + 5.0:
		return
	row[5] = int(row[5]) - 1
	_speared.rpc(pid, id, int(row[5]))
	if int(row[5]) > 0:
		return
	_prey.erase(id)
	# From here it's landed like any other fish.
	p.fish = int(row[0])
	p.fs = "fight"
	p.at = main._clock - 1.0
	p.spot = spot
	p.bubbly = false
	main._srv_result(pid, true)


# ------------------------------------------------------------------ host: E, loot and quests

## Underwater, E only picks things up. On land it talks to whoever is there. Returns true if it did something.
func srv_use(pid: int, at: Vector3) -> bool:
	if not on():
		return false
	if at.y < -1.6:
		if main.dream.srv_touch(pid, at):
			return true
		var lid: int = main.near_loot(at)
		if lid != 0:
			main._srv_take(pid, lid)
		return true
	var who: int = near_folk(at)
	if who < 0 or not main.seat_of(pid).is_empty():
		return false
	srv_talk(pid, who)
	return true


## Oysters and chests on the sea floor, plus any relics somebody is looking for.
func srv_stock(pile: Dictionary) -> void:
	if not on():
		return
	for i in 18 + 3 * main._srv.size():
		var chest: bool = i % 6 == 0
		for attempt in 20:
			var sites: Array = main.world.reef.sites.values()
			var mid: Vector3 = sites[randi() % sites.size()] if randf() < 0.75 else Vector3.ZERO
			var far: float = 22.0 if mid != Vector3.ZERO else 160.0
			var a: float = randf() * TAU
			var r: float = sqrt(randf()) * far
			var x: float = mid.x + sin(a) * r
			var z: float = mid.z + cos(a) * r
			var y: float = main.world.height(x, z)
			if y > (-10.0 if chest else -4.0) or Vector2(x, z).length() > 176.0:
				continue
			pile[main._next_loot] = [6 if chest else 5, Vector3(x, y, z)]
			main._next_loot += 1
			break
	_srv_lay_relics(pile)


func _srv_lay_relics(pile: Dictionary) -> bool:
	var added: bool = false
	for i: int in main.crew.quests:
		var row: Array = Kit.QUESTS[i]
		if row[4] != "find" or is_done(i):
			continue
		var there: bool = false
		for lid: int in pile:
			if int(pile[lid][0]) == 7 and int(pile[lid][2]) == int(row[5]):
				there = true
		if not there:
			pile[main._next_loot] = [7, relic_spot(int(row[5])), int(row[5])]
			main._next_loot += 1
			added = true
	return added


## What a piece from the sea floor turns out to be.
func srv_found(pid: int, piece: Array) -> void:
	match int(piece[0]):
		5:
			var pearl: int = randi_range(16, 34)
			if randf() < 0.08:
				pearl = 120
			main.crew.wallet = int(main.crew.wallet) + pearl
			main._note.rpc_id(pid, "%s  +%d coins" % ["A BLACK PEARL!" if pearl == 120 else "A pearl!", pearl], "win" if pearl == 120 else "buy")
		6:
			var pay: int = randi_range(55, 110)
			main.crew.wallet = int(main.crew.wallet) + pay
			main._note.rpc_id(pid, "Sunken treasure!  +%d coins" % pay, "win")
		7:
			main._toast.rpc("%s found!" % Kit.RELICS[int(piece[2])], 2)
			srv_quest("find", int(piece[2]), 1)
	main._crew_dirty = true


## Every fish landed counts toward whoever asked for it.
func srv_landed(fish: int) -> void:
	if not on():
		return
	srv_quest("catch", fish, 1)
	srv_quest("any", 0, 1)
	if fish >= Kit.FIRST_DEEP and not main.crew.kinds.has(fish):
		main.crew.kinds.append(fish)
		main._crew_dirty = true
	srv_quest("kinds", 0, main.crew.kinds.size(), true)


func srv_quest(kind: String, target: int, amount: int, best: bool = false) -> void:
	for i: int in main.crew.quests:
		var row: Array = Kit.QUESTS[i]
		if row[4] != kind or int(row[5]) != target or is_done(i):
			continue
		var had: int = main.crew.quests[i]
		var now: int = mini(maxi(had, amount) if best else had + amount, int(row[6]))
		if now == had:
			continue
		main.crew.quests[i] = now
		main._crew_dirty = true
		if now < int(row[6]):
			continue
		if i == 2:
			# The last one is its own reward, right where you are.
			_srv_finish(i)
			main._flush()
			main._play_cut.rpc("first_light")
		else:
			_quest_ready.rpc(i)
		return


func srv_talk(pid: int, who: int) -> void:
	for i in Kit.QUESTS.size():
		var row: Array = Kit.QUESTS[i]
		if int(row[0]) != who or main.crew.finished.has(i):
			continue
		if is_done(i):
			_srv_finish(i)
			_say.rpc_id(pid, who, row[3])
			return
		if main.crew.quests.has(i):
			_say.rpc_id(pid, who, row[2])
			return
		if not open_to(i):
			continue
		main.crew.quests[i] = mini(main.crew.kinds.size(), int(row[6])) if row[4] == "kinds" else 0
		main._crew_dirty = true
		if _srv_lay_relics(main.loot):
			main._set_loot.rpc(main.loot)
		_say.rpc_id(pid, who, row[2])
		_quest_new.rpc(i)
		return
	_say.rpc_id(pid, who, Kit.FOLK[who][4])


func _srv_finish(index: int) -> void:
	var row: Array = Kit.QUESTS[index]
	main.crew.quests.erase(index)
	main.crew.finished.append(index)
	main.crew.wallet = int(main.crew.wallet) + int(row[7])
	var gift: String = row[8]
	if gift != "" and not main.maxed(gift):
		main.crew.up[gift] = main.level(gift) + 1
	main._crew_dirty = true
	_quest_done.rpc(index, main.crew.finished.size() >= Kit.QUESTS.size())


# ------------------------------------------------------------------ news from the host

@rpc("authority", "call_local", "reliable")
func _all_prey(data: Dictionary) -> void:
	if main.world.reef != null:
		main.world.reef.set_prey(data)


@rpc("authority", "call_local", "reliable")
func _new_prey(id: int, row: Array) -> void:
	if main.world.reef != null:
		main.world.reef.add_prey(id, row)


@rpc("authority", "call_local", "reliable")
func _speared(pid: int, id: int, left: int) -> void:
	var reef: Node3D = main.world.reef
	if reef == null:
		return
	var to: Vector3 = reef.spot_of(id)
	if main.players.has(pid):
		main.players[pid].act_out("shot")
		reef.shoot(main.players[pid].global_position + Vector3(0, 1.1, 0), to, true)
	if left > 0:
		reef.flinch(id)
		main.sfx.play("hooked", 1.5)
	else:
		reef.drop_prey(id)


@rpc("authority", "call_local", "reliable")
func _shark_shot(pid: int, at: Vector3) -> void:
	if main.world.reef != null and main.players.has(pid):
		main.world.reef.shoot(main.players[pid].global_position + Vector3(0, 1.1, 0), at, true)
	main.sfx.play("chomp", 1.4)
	main.hud.toast("%s scared the shark off" % ("You" if main.is_me(pid) else main.who(pid)), 2)


@rpc("authority", "call_local", "reliable")
func _stung() -> void:
	main.sfx.play("snap", 1.6)
	main.my_player().shake = 0.4
	main.my_player().act_out("hurt")
	main.hud.toast("Stung! Keep clear of the jellies, or harpoon them", 1)


@rpc("authority", "call_local", "reliable")
func _say(who: int, words: String) -> void:
	speech = [folk_name(who), words, 5.0 + words.length() * 0.05]
	main.sfx.play("quack", [1.3, 0.6, 1.8, 0.9][who])


@rpc("authority", "call_local", "reliable")
func _quest_new(index: int) -> void:
	main.hud.toast("New quest: %s" % Kit.QUESTS[index][1], 0)


@rpc("authority", "call_local", "reliable")
func _quest_ready(index: int) -> void:
	main.sfx.play("free")
	main.hud.toast("%s: done! Go and tell %s" % [Kit.QUESTS[index][1], folk_name(int(Kit.QUESTS[index][0]))], 2)


@rpc("authority", "call_local", "reliable")
func _quest_done(index: int, all: bool) -> void:
	var row: Array = Kit.QUESTS[index]
	main.sfx.play("win")
	var gift: String = row[8]
	main.hud.announce("Quest complete", "%s   +%d coins%s" % [row[1], int(row[7]), "" if gift == "" else "  and %s" % Kit.UPGRADES[gift][0]], 5.0)
	if all:
		main.trophy("beacon")
