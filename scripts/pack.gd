extends Node
## What everyone is carrying: each fish by itself, plus food and first aid.
## The host keeps the real lists. Every player gets a copy of their own.
## A fish is [id, kind, worth, kg, kept]. Kept fish are tied on: nothing sells, banks or steals them.

const Kit := preload("res://scripts/kit.gd")
const ROOM: int = 16
const MORE_ROOM: int = 8
const MAX_KEPT: int = 3
const MAX_EACH: int = 5
const SUPPLIES: Array[String] = ["chowder", "grilled", "kit"]

signal changed

var main: Node3D
var items: Array = []  # this player's own fish
var stuff: Dictionary = {}  # this player's own supplies

var _next: int = 1


func room() -> int:
	return ROOM + MORE_ROOM * main.level("basket")


func held(what: String) -> int:
	return int(stuff.get(what, 0))


## What the Fish Market would pay for one fish.
func price_of(item: Array) -> int:
	var pay: int = int(round(int(item[2]) * float(main.crew.rate)))
	return pay + int(item[2]) if int(item[1]) == int(main.crew.wanted) else pay


## Everything that isn't kept, sold right now.
func sale_value() -> int:
	var sum: int = 0
	for item: Array in items:
		if not item[4]:
			sum += price_of(item)
	return sum


# ------------------------------------------------------------------ host: putting in and taking out

func fresh_stuff() -> Dictionary:
	return {"chowder": 0, "grilled": 0, "kit": 0}


## Recounts a bag after any change, and marks it to be sent.
func _tally(pid: int) -> void:
	var p: Dictionary = main._srv[pid]
	p.bag = 0
	p.loose = 0
	p.wanted = 0
	var fizzing: bool = false
	for item: Array in p.items:
		p.bag += int(item[2])
		if not item[4]:
			p.loose += int(item[2])
		if int(item[1]) == int(main.crew.get("wanted", -1)):
			p.wanted += int(item[2])
		if int(item[1]) == Kit.FUSEFISH:
			fizzing = true
	p.bag_n = p.items.size()
	p.fresh = true
	main._dirty = true
	if p.fuse > 0.0 and not fizzing:
		# Whatever was about to go off has left the bag.
		p.fuse = 0.0
		main._tell(pid, "fuse", 0)


## Adds one thing. A full bag makes room by letting its cheapest fish go, if the new one is better.
func srv_add(pid: int, kind: int, worth: int, kg: float) -> bool:
	var p: Dictionary = main._srv[pid]
	if p.items.size() >= room():
		var least: Array = []
		for item: Array in p.items:
			if not item[4] and (least.is_empty() or int(item[2]) < int(least[2])):
				least = item
		if least.is_empty() or int(least[2]) >= worth:
			main._note.rpc_id(pid, "Your bag is full. %s goes back" % Kit.item_name(kind), "splash")
			return false
		p.items.erase(least)
		main._note.rpc_id(pid, "Your bag is full. %s makes room" % Kit.item_name(int(least[1])), "splash")
	p.items.append([_next, kind, worth, kg, false])
	_next += 1
	_tally(pid)
	return true


func _find(pid: int, item_id: int) -> Array:
	for item: Array in main._srv[pid].items:
		if int(item[0]) == item_id:
			return item
	return []


## Takes out one fish and says what it was worth. Without an id it takes the cheapest, leaving kept ones for last.
func srv_pull(pid: int, item_id: int = 0) -> int:
	var p: Dictionary = main._srv[pid]
	var pick: Array = _find(pid, item_id) if item_id != 0 else []
	if item_id == 0:
		for item: Array in p.items:
			if int(item[1]) >= Kit.CRAB + 1:
				continue  # nobody eats a sky prize
			if pick.is_empty() or (pick[4] and not item[4]) or (pick[4] == item[4] and int(item[2]) < int(pick[2])):
				pick = item
	if pick.is_empty():
		return 0
	p.items.erase(pick)
	_tally(pid)
	return maxi(int(pick[2]), 1)


## Somebody or something takes part of the bag. Returns what it was worth.
func srv_lose(pid: int, share: float) -> int:
	var p: Dictionary = main._srv[pid]
	var loose: Array = p.items.filter(func(item: Array) -> bool: return not item[4])
	loose.shuffle()
	var target: float = float(p.loose) * share
	var lost: int = 0
	for item: Array in loose:
		if lost >= target:
			break
		# Doesn't take a prize catch when a small one would nearly do.
		if lost > 0 and lost + int(item[2]) > target * 1.6:
			continue
		lost += int(item[2])
		p.items.erase(item)
	_tally(pid)
	return lost


## Empties the bag, except for what's kept. Returns what it was worth.
func srv_empty(pid: int) -> int:
	var p: Dictionary = main._srv[pid]
	var sum: int = p.loose
	p.items = p.items.filter(func(item: Array) -> bool: return item[4])
	_tally(pid)
	return sum


func srv_clear(pid: int) -> void:
	main._srv[pid].items = []
	_tally(pid)


## The market's price for everything loose, and off it goes.
func srv_sell_all(pid: int) -> int:
	var sum: int = 0
	for item: Array in main._srv[pid].items:
		if not item[4]:
			sum += price_of(item)
	srv_empty(pid)
	return sum


## Returns false if there's no room for another.
func srv_supply(pid: int, what: String) -> bool:
	var p: Dictionary = main._srv[pid]
	if int(p.stuff[what]) >= MAX_EACH:
		main._note.rpc_id(pid, "You're already carrying %d of those" % MAX_EACH, "tick")
		return false
	p.stuff[what] = int(p.stuff[what]) + 1
	p.fresh = true
	main._dirty = true
	return true


## After loading a run or rejoining: new ids, and bags from older versions get a stand-in fish.
func srv_restored(pid: int) -> void:
	var p: Dictionary = main._srv[pid]
	var old: Array = p.items
	if old.is_empty() and int(p.bag) > 0:
		old = [[0, Kit.LEFTOVERS, int(p.bag), 1.0, false]]
	p.items = []
	for item: Array in old:
		var copy: Array = item.duplicate()
		copy[0] = _next
		_next += 1
		p.items.append(copy)
	var kept_stuff: Dictionary = fresh_stuff()
	kept_stuff.merge(p.stuff, true)
	p.stuff = kept_stuff
	_tally(pid)


func srv_send() -> void:
	for pid: int in main._srv:
		var p: Dictionary = main._srv[pid]
		if p.fresh:
			p.fresh = false
			_set_items.rpc_id(pid, p.items, p.stuff)


# ------------------------------------------------------------------ host: buttons in the backpack

## Everything here is checked again, because a client can ask for anything.
func srv_request(pid: int, what: String, value: int) -> void:
	if not main.players.has(pid) or main._held_bait(pid) != 0:
		return
	if what.begins_with("wear_"):
		_srv_wear(pid, what.trim_prefix("wear_"), value)
		return
	if what == "supply":
		_srv_use(pid, value)
		return
	var item: Array = _find(pid, value)
	if item.is_empty():
		return
	var p: Dictionary = main._srv[pid]
	var at: Vector3 = main.players[pid].global_position
	match what:
		"keep":
			var kept: int = p.items.filter(func(one: Array) -> bool: return one[4]).size()
			if not item[4] and kept >= MAX_KEPT:
				main._note.rpc_id(pid, "You can only tie on %d at a time" % MAX_KEPT, "tick")
				return
			item[4] = not item[4]
			_tally(pid)
			main._note.rpc_id(pid, "", "tick")
		"cook_one":
			if int(item[1]) <= Kit.CRAB:
				main._srv_cook(pid, value)
		"grill":
			if not main.playing() or not main.cozy(at) or int(item[1]) > Kit.CRAB:
				return
			if srv_supply(pid, "grilled"):
				srv_pull(pid, value)
				main._srv_job("cook", 1)
				main._gesture.rpc(pid, "reach")
				main._note.rpc_id(pid, "Grilled and packed for later", "fire")
		"sell_one":
			var ware: int = main.near_ware(at)
			if ware < 0 or main.world.wares[ware].kind != "sell":
				return
			var pay: int = price_of(item)
			srv_pull(pid, value)
			main.crew.wallet = int(main.crew.wallet) + pay
			main._crew_dirty = true
			if main.playing():
				main._srv_job("sell", pay, true)
			main._note.rpc_id(pid, "Sold!  +%d coins" % pay, "bank")
			main._gesture.rpc(pid, "buy")
		"toss":
			srv_pull(pid, value)
			main._gesture.rpc(pid, "reach")
			main._note.rpc_id(pid, "%s goes free" % Kit.item_name(int(item[1])), "splash")
		"give":
			var friend: int = near_friend(pid)
			if friend == 0:
				return
			if main._srv[friend].items.size() >= room():
				main._note.rpc_id(pid, "Their bag is full", "tick")
				return
			srv_pull(pid, value)
			srv_add(friend, int(item[1]), int(item[2]), float(item[3]))
			if int(item[1]) == Kit.FUSEFISH and main._srv[friend].fuse <= 0.0 and main.playing():
				# The fuse goes with it.
				main._srv[friend].fuse = main._clock + 30.0
				main._tell(friend, "fuse", 30)
			main._gesture.rpc(pid, "reach")
			main._note.rpc_id(pid, "You gave %s to %s" % [Kit.item_name(int(item[1])), main.who(friend)], "catch")
			main._note.rpc_id(friend, "%s gave you %s" % [main.who(pid), Kit.item_name(int(item[1]))], "catch")


## The nearest crewmate close enough to hand something to, or 0.
func near_friend(pid: int) -> int:
	var best: int = 0
	var least: float = 5.0
	for other: int in main.players:
		if other == pid or not main.players.has(pid) or main.vital(other, 3) > 0.0:
			continue
		var far: float = main.players[other].global_position.distance_to(main.players[pid].global_position)
		if far < least:
			least = far
			best = other
	return best


func _srv_wear(pid: int, kind: String, id: int) -> void:
	if not ["rod", "lure", "hat", "pet", "tool"].has(kind) or not main.owns(kind, id):
		return
	if main._srv[pid].fs != "idle":
		main._note.rpc_id(pid, "Reel in first", "tick")
		return
	main._srv[pid][kind] = id
	main._srv[pid].fresh = true
	main._dirty = true
	main._note.rpc_id(pid, "", "buy")


## 0 chowder, 1 grilled fish, 2 first aid, 3 crab pot, 4 driftwood, 5 boss lure
func _srv_use(pid: int, which: int) -> void:
	var p: Dictionary = main._srv[pid]
	if which == 3:
		main._srv_drop_pot(pid)
		return
	if which == 5:
		main._srv_call(pid)
		return
	if which == 4:
		if main.playing() and int(p.wood) > 0 and main.near_fire(main.players[pid].global_position):
			p.wood -= 1
			main.fire = minf(main.fire + main.WOOD_BURN, 100.0)
			main._srv_job("fuel", 1)
			main._send_vitals()
			main._gesture.rpc(pid, "reach")
			main._note.rpc_id(pid, "The fire roars up", "fire")
		return
	if which < 0 or which >= SUPPLIES.size() or not (main.playing() or main.phase == "shop" or main.phase == "dream"):
		return
	var what: String = SUPPLIES[which]
	if int(p.stuff[what]) < 1:
		main._note.rpc_id(pid, ["No chowder. The Outfitter sells it", "No grilled fish. Make some at a campfire", "No first aid. The Outfitter sells it"][which], "tick")
		return
	if (which == 0 and p.food > 95.0 and p.warm > 95.0) or (which == 1 and p.food > 95.0) or (which == 2 and p.hp > 95.0):
		main._note.rpc_id(pid, "You don't need that right now", "tick")
		return
	p.stuff[what] = int(p.stuff[what]) - 1
	p.fresh = true
	main._dirty = true
	match which:
		0:
			p.food = minf(p.food + 50.0, 100.0)
			p.warm = minf(p.warm + 35.0, 100.0)
		1:
			p.food = minf(p.food + 45.0, 100.0)
			p.hp = minf(p.hp + 10.0, 100.0)
		2:
			p.hp = minf(p.hp + 50.0, 100.0)
	main._send_vitals()
	main._gesture.rpc(pid, "eat" if which < 2 else "reach")
	main._note.rpc_id(pid, ["Hot chowder. That's better", "Still warm. Mostly", "Patched up"][which], "bank")


# ------------------------------------------------------------------ news from the host

@rpc("authority", "call_local", "reliable")
func _set_items(list: Array, supplies: Dictionary) -> void:
	# Copies, so the host's own screen never shares a list with the real thing.
	items = list.duplicate(true)
	stuff = supplies.duplicate()
	changed.emit()
