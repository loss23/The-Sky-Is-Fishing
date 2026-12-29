extends Node
## Taking a fish out of your bag and throwing it into the red cooler.
## Names starting with srv run on the host, which decides where everything lands.

const Kit := preload("res://scripts/kit.gd")

const NEAR: float = 2.6  # the gold ring: no dropping fish in from the edge
const NEAREST: float = 1.5  # the shortest throw
const FARTHEST: float = 14.0
const HELP_AT: float = 11.0  # how close you are when the game mentions it
const DROPPED: int = 8  # the kind of thing on the ground that is somebody's missed fish

var main: Node3D
var hand: int = 0  # which fish this player is holding, or 0
var hands: Dictionary = {}  # id -> the kind of fish that player is holding, or -1

var _gone: Dictionary = {}  # fish already thrown, until the host says so too
var _fed: int = 0  # what this player has put in today
# Host only
var _flying: Array[Dictionary] = []


# ------------------------------------------------------------------ this player's hand

## The loose fish in your bag, best first. Tied ones stay tied.
func choices() -> Array:
	var out: Array = main.pack.items.filter(func(item: Array) -> bool: return not item[4] and not _gone.has(int(item[0])))
	out.sort_custom(func(a: Array, b: Array) -> bool: return int(a[2]) > int(b[2]) if int(a[2]) != int(b[2]) else int(a[0]) < int(b[0]))
	return out


## Where in that list the held fish is, or -1.
func place(list: Array) -> int:
	for i in list.size():
		if int(list[i][0]) == hand:
			return i
	return -1


func in_reach(pos: Vector3) -> bool:
	return Vector2(pos.x, pos.z).length() < HELP_AT and pos.y > -0.35 and pos.y < 12.0


func too_close(pos: Vector3) -> bool:
	return Vector2(pos.x, pos.z).length() < NEAR


## Would a fish coming down here land inside?
func goes_in(spot: Vector3) -> bool:
	return absf(spot.x) < 1.25 and absf(spot.z) < 0.95


## Takes a fish out. Without an id it's the best one you have.
func take_out(item_id: int = 0) -> void:
	var me: Node3D = main.my_player()
	if me == null or not _able(me):
		return
	var list: Array = choices()
	if list.is_empty():
		main.hud.toast("No loose fish to throw" if not main.pack.items.is_empty() else "Your bag is empty", 0)
		return
	if me.act != "idle":
		main.hud.toast("Your hands are full. Reel in first", 0)
		return
	_hold(item_id if item_id != 0 else int(list[0][0]))
	main.sfx.play("plop")


func put_away() -> void:
	if hand != 0:
		_hold(0)
		main.sfx.play("plop", 0.8)


## The next fish along, in either direction.
func swap(way: int) -> void:
	var list: Array = choices()
	if list.is_empty():
		return
	_hold(int(list[posmod(maxi(place(list), 0) + way, list.size())][0]))
	main.sfx.play("tick", 0.9)


## Lets go of it. The next fish is in your hand before that one lands.
func let_fly(spot: Vector3) -> void:
	if hand == 0:
		return
	var thrown: int = hand
	var at: int = place(choices())
	_ask_throw.rpc_id(1, thrown, spot)
	_gone[thrown] = 1.5
	var rest: Array = choices()
	_hold(int(rest[clampi(at, 0, rest.size() - 1)][0]) if not rest.is_empty() else 0)


func _able(me: Node3D) -> bool:
	return main.playing() and not me.fainted and not me.swimming() and main.bait_held_by(me.id).is_empty()


func _hold(item_id: int) -> void:
	if hand == item_id:
		return
	hand = item_id
	_ask_hold.rpc_id(1, item_id)


func _physics_process(delta: float) -> void:
	if main.phase == "menu":
		hand = 0
		hands.clear()
		_gone.clear()
		_flying.clear()
		return
	if main.frozen() or main.cut != "":
		return
	for id: int in _gone.keys():
		_gone[id] = float(_gone[id]) - delta
		if float(_gone[id]) <= 0.0:
			_gone.erase(id)
	var me: Node3D = main.my_player()
	if hand == 0 or me == null:
		return
	# Gulls, sharks and fuses can empty a hand too.
	if not _able(me) or place(choices()) < 0:
		if me.act == "heave":
			me.act = "idle"
		_hold(0)


func new_day() -> void:
	_fed = 0


# ------------------------------------------------------------------ host

func _sender() -> int:
	var pid: int = multiplayer.get_remote_sender_id()
	return pid if pid != 0 else multiplayer.get_unique_id()


func _find(pid: int, item_id: int) -> Array:
	for item: Array in main._srv[pid].items:
		if int(item[0]) == item_id:
			return item
	return []


@rpc("any_peer", "call_local", "reliable")
func _ask_hold(item_id: int) -> void:
	var pid: int = _sender()
	if not main.hosting() or not main._srv.has(pid):
		return
	var item: Array = _find(pid, item_id)
	_set_hand.rpc(pid, int(item[1]) if not item.is_empty() else -1)


@rpc("any_peer", "call_local", "reliable")
func _ask_throw(item_id: int, spot: Vector3) -> void:
	var pid: int = _sender()
	if not main.hosting() or not main._srv.has(pid) or not main.players.has(pid) or not spot.is_finite():
		return
	var p: Dictionary = main._srv[pid]
	var from: Vector3 = main.players[pid].global_position
	var far: float = Vector2(spot.x - from.x, spot.z - from.z).length()
	if not main.playing() or p.down > 0.0 or p.fs != "idle" or main._held_bait(pid) != 0 or far > FARTHEST + 3.0:
		return
	var item: Array = _find(pid, item_id)
	if item.is_empty() or item[4]:
		return
	var hit: bool = goes_in(spot) and Vector2(from.x, from.z).length() > NEAR - 0.5
	spot.y = main.world.floor_at(Vector3(spot.x, from.y, spot.z))
	if hit:
		spot = Vector3(clampf(spot.x, -0.7, 0.7), 1.55, clampf(spot.z, -0.35, 0.35))
	var seconds: float = 0.4 + far * 0.045
	main.pack.srv_pull(pid, item_id)
	_flying.append({"pid": pid, "item": item, "spot": spot, "hit": hit, "at": main._clock + seconds})
	_flies.rpc(pid, int(item[1]), from + Vector3(0, 1.7, 0), spot, seconds, hit)


## Lands whatever is due. When the day is ending, everything lands at once.
func srv_tick(everything: bool = false) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		var f: Dictionary = _flying[i]
		if not everything and main._clock < float(f.at):
			continue
		_flying.remove_at(i)
		var item: Array = f.item
		if f.hit:
			main._srv_bank(int(f.pid), int(item[2]), int(item[1]))
		elif main.world.is_water(f.spot):
			if main._srv.has(f.pid):
				main._note.rpc_id(f.pid, "%s swims off, laughing" % Kit.item_name(int(item[1])), "splash")
		else:
			main.loot[main._next_loot] = [DROPPED, f.spot, int(item[1]), int(item[2]), float(item[3])]
			main._next_loot += 1
			main._set_loot.rpc(main.loot)


func srv_clear() -> void:
	_flying.clear()


## Picking a missed fish back up.
func srv_pick_up(pid: int, piece: Array) -> void:
	var kind: int = piece[2]
	if not main.pack.srv_add(pid, kind, int(piece[3]), float(piece[4])):
		return
	var p: Dictionary = main._srv[pid]
	if kind == Kit.FUSEFISH and p.fuse <= 0.0 and main.playing():
		# It has had time to think about it.
		p.fuse = main._clock + 20.0
		main._tell(pid, "fuse", 20)
	main._note.rpc_id(pid, "Got it back", "catch")


func srv_welcome(pid: int) -> void:
	for other: int in hands:
		if int(hands[other]) >= 0:
			_set_hand.rpc_id(pid, other, int(hands[other]))


# ------------------------------------------------------------------ news from the host

@rpc("authority", "call_local", "reliable")
func _set_hand(pid: int, kind: int) -> void:
	hands[pid] = kind


@rpc("authority", "call_local", "reliable")
func _flies(pid: int, kind: int, from: Vector3, spot: Vector3, seconds: float, hit: bool) -> void:
	if main.players.has(pid):
		main.players[pid].act_out("heave")
	main.sfx.play("cast", 1.2)
	var fish: Node3D = Kit.hand_model(kind)
	main.world.add_child(fish)
	fish.position = from
	var tw: Tween = fish.create_tween()
	tw.tween_method(_arc.bind(fish, from, spot, 1.2 + from.distance_to(spot) * 0.16), 0.0, 1.0, seconds)
	tw.tween_callback(_thump.bind(spot, hit))
	tw.tween_callback(fish.queue_free)


## Up, over, and end over end.
func _arc(k: float, fish: Node3D, from: Vector3, to: Vector3, rise: float) -> void:
	fish.position = from.lerp(to, k) + Vector3(0, sin(k * PI) * rise, 0)
	fish.rotation = Vector3(k * TAU * 1.5, atan2(from.x - to.x, from.z - to.z), 0)


func _thump(spot: Vector3, hit: bool) -> void:
	if hit:
		main.world.clap_lid()
	elif main.world.is_water(spot):
		main.world.splash(spot, 1.2)
		main.sfx.play("splash", 1.1)
	else:
		main.world.dust(spot, 8)
		main.sfx.play("plop", 0.7)


## Called on every screen when a fish goes in.
func fed(pid: int, amount: int, kind: int) -> void:
	if not main.is_me(pid):
		return
	_fed += amount
	main.sfx.play("bank")
	main.hud.toast(("%s goes in   +%d coins" if main.free_play() else "%s goes in   +%d") % [Kit.item_name(kind), amount], 2)
	if _fed >= 150:
		main.trophy("haul")
