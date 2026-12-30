extends Node3D
## The run, the rules and the networking. One player (or the host) decides catches, baits and money.
## srv_* and _srv_* run on the host only. ask() is a player's request to the host.

const Kit := preload("res://scripts/kit.gd")
const World := preload("res://scripts/world.gd")
const Player := preload("res://scripts/player.gd")
const Hud := preload("res://scripts/hud.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Intro := preload("res://scripts/intro.gd")
const Pack := preload("res://scripts/pack.gd")
const Cooler := preload("res://scripts/cooler.gd")
const Looks := preload("res://scripts/looks.gd")
const Tools := preload("res://scripts/tools.gd")
const Radio := preload("res://scripts/radio.gd")
const Dream := preload("res://scripts/dream.gd")
const Ship := preload("res://scripts/ship.gd")
const Weather := preload("res://scripts/weather.gd")
const Wilds := preload("res://scripts/wilds.gd")
const Wear := preload("res://scripts/wear.gd")
const Voice := preload("res://scripts/voice.gd")
const Voyage := preload("res://scripts/voyage.gd")
const Cutscene := preload("res://scripts/cutscene.gd")

const PORT: int = 7777
const MAX_PLAYERS: int = 4
const LAST_DAY: int = 5
const DAY_TIME: float = 300.0
const BOSS_TIME: float = 240.0
const VAULT_TIME: float = 150.0
const BEAK_STUCK: float = 9.0  # seconds the heron's beak stays in the ground
const JACKPOT: int = 1000000
const PIG_COINS: int = 2500
## How much slower hunger, cold and the campfire run, to suit the longer days.
const CALM: float = 0.62
const HANG_Y: float = 2.5
const EATEN_Y: float = 27.0
const RESCUE_PAY: int = 15
const SAVE_SOLO: String = "user://save_solo.dat"
const SAVE_CREW: String = "user://save_crew.dat"
const SAVE_DEEP_SOLO: String = "user://save_deep_solo.dat"
const SAVE_DEEP_CREW: String = "user://save_deep_crew.dat"
## What is remembered about each angler between sessions
const KEPT: Array[String] = ["score", "rescues", "caught", "rod", "lure", "hat", "pet", "tool", "food", "hp", "bag", "bag_n", "wanted", "pots", "items", "stuff"]
const MAX_POTS: int = 4
const GULL_TIME: float = 3.8
const MAX_WOOD: int = 3
const WOOD_BURN: float = 30.0
const RESCUE_TIME: float = 25.0
const HUNGER: float = 0.38
const FIRE_REACH: float = 4.5

## Bait phases
const DROP: int = 0
const HANG: int = 1
const FREE: int = 2
const WARN: int = 3
const SET: int = 4
const LEAVE: int = 5

const COLORS: Array[Color] = [Color(1.0, 0.76, 0.2), Color(0.95, 0.4, 0.32), Color(0.22, 0.62, 0.78), Color(0.6, 0.46, 0.85)]

var world: Node3D
var hud: CanvasLayer
var sfx: Node
var players: Dictionary = {}  # id -> player node
var roster: Dictionary = {}  # id -> [name, colour, banked, bag points, bag count, rescues, fish caught]
var crew: Dictionary = {}  # shared by everyone: day, quota, banked, wallet, lanterns, up, boss, boss_max, ready, note
var views: Dictionary = {}  # bait id -> what this screen shows: node, goal, phase, holder, value, mash
var phase: String = "menu"  # menu, lobby, day, shop, boss, won, lost
var time_left: float = 0.0
var paused: bool = false
var solo: bool = false
var local_ip: String = ""
var vitals: Dictionary = {}  # id -> [food, warmth, health, seconds left passed out, driftwood carried]
var fire: float = 70.0  # 0 to 100
var wood: Dictionary = {}  # driftwood id -> position
var boats: Array[Dictionary] = []  # seats, pos, yaw, speed, view, view_yaw
var loot: Dictionary = {}  # id -> [0 crate / 1 berries, position]
var map_choice: int = 0
var difficulty: int = 1  # chosen on the menu; the host's choice counts
var prefs: Dictionary = {"sound": 1.0, "music": 1.0, "voice": 1.0, "mouse": 1.0, "shake": true, "full": false, "detail": 2, "sharp": 1.0, "fps": false, "scenes": true, "intro": true, "first": false, "look": []}
var journal: Dictionary = {}  # fish name -> [times caught, heaviest kg]

var _my_name: String = "Angler"
var _srv: Dictionary = {}
var _baits: Dictionary = {}
var _marks: Array[Dictionary] = []
var _next_bait: int = 1
var _bait_t: float = 8.0
var _mark_t: float = 6.0
var _spot: Vector3 = Vector3.ZERO
var _spot_on: bool = false
var _spot_t: float = 0.0
var _gull_t: float = 0.0
var _wild_place: String = ""
var _shark_mid: Vector3 = Vector3.ZERO  # what it circles: home, or the crew once they leave
var _shark_ring: float = 33.0
var _shark_at: Vector2 = Vector2(0.0, 33.0)  # angle, distance from the island
var _shark_rest: float = 0.0
var _shark_down: float = 0.0
var _shark_on: bool = false
var _kinds: Dictionary = {}
var _next_wood: int = 1
var _next_loot: int = 1
var _visited: Dictionary = {}
var _luck_until: float = 0.0
var _offerings: int = 0
var _slam_t: float = 0.0
var _stab_t: float = 5.0
var beak_at: Vector3 = Vector3.ZERO
var beak_wait: float = 0.0  # until the beak lands
var beak_left: float = 0.0  # until it pulls free
var heron_show: bool = false  # a scene wants the heron
var _touch_t: float = 0.0
var _was_up: bool = false
var _known: Dictionary = {}  # lower-case name -> what KEPT remembers
var _crab_t: float = 40.0
var _places: Dictionary = {}
var pots: Dictionary = {}  # id -> [position, crabs inside]
var surprise: Dictionary = {}  # what this screen shows: kind, left, value
var using_pad: bool = false
var cut: String = ""  # the scene playing now
var director: Node3D
var pack: Node  # what everyone is carrying
var dream: Node  # nothing to see here
var cooler: Node  # throwing fish into the big red box
var tools: Node  # what everyone holds in the other hand
var weather: Node  # what the sky and the sea are doing
var rests: Dictionary = {}  # player -> the spot on a ship they're sitting or lying on
var gramophone: bool = false
var _sleep_t: float = 0.0
var _cheer_t: float = 0.0
var voice: Node  # spoken lines
var voyage: Node  # diving and quests on the deep sea map
var wilds: Node3D  # pirates, whales, cargo and whatever else is out there
var wear: Node  # how battered the boats are
var radio: Node  # whose radio is on, and what's playing
var burnt_at: int = -99999  # when the lava last got this player
var sky_home: bool = false  # beaten, but back above the clouds
var deep_show: bool = false  # a scene wants the Undertow above water
var _cut_age: float = 0.0
var _cut_votes: Dictionary = {}
var _cut_asked: bool = false
var _pot_t: Dictionary = {}
var _pot_owner: Dictionary = {}
var _next_pot: int = 1
var _event_kind: String = ""
var _event_last: String = ""
var _event_t: float = 60.0
var _event_left: float = 0.0
var _event_value: float = 0.0
var _event_loot: Array[int] = []
var _scrap_day: int = 0
var _held_time: float = 0.0
var _left_shop: int = -1000  # so the E that leaves a counter doesn't step right back up
var _pig_t: float = 0.0
var _pig_leap: bool = false
var _vault_out: float = 0.0  # counts down to going home once the fight is over
var _area: int = 0
var _boat_send_t: float = 0.0
var _wake_t: float = 0.0
var _wood_t: float = 0.0
var _vital_t: float = 0.0
var _clock: float = 0.0
var _sync_t: float = 0.0
var _second_t: float = 0.0
var _dirty: bool = false
var _crew_dirty: bool = false
var _menu_cam: Camera3D


func _ready() -> void:
	_make_inputs()
	_load_journal()
	build_world(0)
	sfx = Sfx.new()
	add_child(sfx)
	voice = Voice.new()
	voice.main = self
	add_child(voice)
	dream = Dream.new()
	dream.name = "Dream"
	dream.main = self
	add_child(dream)
	cooler = Cooler.new()
	cooler.name = "Cooler"
	cooler.main = self
	add_child(cooler)
	tools = Tools.new()
	tools.name = "Tools"
	tools.main = self
	add_child(tools)
	pack = Pack.new()
	pack.name = "Pack"
	pack.main = self
	add_child(pack)
	hud = Hud.new()
	director = Cutscene.new()
	director.main = self
	add_child(director)
	weather = Weather.new()
	weather.name = "Weather"
	weather.main = self
	add_child(weather)
	voyage = Voyage.new()
	voyage.name = "Voyage"
	voyage.main = self
	add_child(voyage)
	wilds = Wilds.new()
	wilds.name = "Wilds"
	wilds.main = self
	add_child(wilds)
	wear = Wear.new()
	wear.name = "Wear"
	wear.main = self
	add_child(wear)
	radio = Radio.new()
	radio.name = "Radio"
	radio.main = self
	add_child(radio)
	_load_prefs()
	hud.main = self
	add_child(hud)
	apply_prefs()
	_menu_cam = Camera3D.new()
	_menu_cam.far = 420.0
	_menu_cam.fov = 60.0
	add_child(_menu_cam)
	_menu_cam.make_current()
	if prefs.intro:
		var intro: Node3D = Intro.new()
		intro.main = self
		intro.finished.connect(_after_intro)
		add_child(intro)
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed.bind("Couldn't reach that host. Check the address and port 7777."))
	multiplayer.server_disconnected.connect(_on_failed.bind("The host closed the game."))


func _after_intro() -> void:
	_menu_cam.make_current()
	# Shows the menu again, so it springs open now and not behind the intro.
	hud.replay_menu()


func build_world(index: int, sea: int = 0) -> void:
	if world != null:
		remove_child(world)
		world.queue_free()
	world = World.new()
	world.map_index = index
	world.sea = sea
	add_child(world)
	world.set_quality(clampi(int(prefs.detail), 0, 2))
	if weather != null:
		weather.again()
	_show_boats()


func _show_boats() -> void:
	var types: Array = []
	for b in boats:
		types.append(b.type)
	world.set_boats(types)


func choose_map(index: int) -> void:
	# The world itself is built when a game starts.
	map_choice = index % Kit.DEEP_MAP


func choose_deep(yes: bool) -> void:
	map_choice = Kit.DEEP_MAP if yes else 0


func _make_inputs() -> void:
	var keys: Dictionary = {
		"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "grab": [KEY_E], "throw": [KEY_F], "cook": [KEY_R], "dive": [KEY_C, KEY_CTRL], "tool": [KEY_Q],
	}
	for action: String in keys:
		InputMap.add_action(action)
		for code: int in keys[action]:
			var ev: InputEventKey = InputEventKey.new()
			ev.physical_keycode = code as Key
			InputMap.action_add_event(action, ev)
	var buttons: Dictionary = {"cast": MOUSE_BUTTON_LEFT, "cancel": MOUSE_BUTTON_RIGHT}
	for action: String in buttons:
		InputMap.add_action(action)
		var mb: InputEventMouseButton = InputEventMouseButton.new()
		mb.button_index = buttons[action]
		InputMap.action_add_event(action, mb)
	var pad: Dictionary = {"jump": JOY_BUTTON_A, "cancel": JOY_BUTTON_B, "grab": JOY_BUTTON_X, "throw": JOY_BUTTON_Y, "cook": JOY_BUTTON_LEFT_SHOULDER, "dive": JOY_BUTTON_LEFT_SHOULDER, "tool": JOY_BUTTON_RIGHT_STICK}
	for action: String in pad:
		var jb: InputEventJoypadButton = InputEventJoypadButton.new()
		jb.device = -1
		jb.button_index = pad[action]
		InputMap.action_add_event(action, jb)
	var sticks: Dictionary = {
		"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "forward": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0],
		"cast": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "sprint": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	}
	for action: String in sticks:
		var jm: InputEventJoypadMotion = InputEventJoypadMotion.new()
		jm.device = -1
		jm.axis = sticks[action][0]
		jm.axis_value = sticks[action][1]
		InputMap.action_add_event(action, jm)


# ------------------------------------------------------------------ starting and leaving

func start_solo(player_name: String) -> void:
	_my_name = player_name
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_open_lobby(true)
	srv_start_run()


func start_host(player_name: String) -> void:
	_my_name = player_name
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_PLAYERS - 1) != OK:
		hud.show_menu("Couldn't open port 7777. Is another copy already hosting?")
		return
	multiplayer.multiplayer_peer = peer
	local_ip = _find_ip()
	_open_lobby(false)


func start_join(player_name: String, address: String) -> void:
	_my_name = player_name
	solo = false
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		hud.show_menu("That address doesn't look right.")
		return
	multiplayer.multiplayer_peer = peer
	hud.show_menu("Connecting to %s ..." % address)


## Picks up the most recent run at the market it was saved in.
func continue_run(player_name: String) -> void:
	var save: Dictionary = latest_save()
	if save.is_empty():
		return
	_my_name = player_name
	if save.solo:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	else:
		var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
		if peer.create_server(PORT, MAX_PLAYERS - 1) != OK:
			hud.show_menu("Couldn't open port 7777. Is another copy already hosting?")
			return
		multiplayer.multiplayer_peer = peer
		local_ip = _find_ip()
	solo = save.solo
	phase = "lobby"
	map_choice = clampi(int(save.crew.map), 0, Kit.MAPS.size() - 1)
	difficulty = clampi(int(save.crew.diff), 0, Kit.LEVELS.size() - 1)
	_reset_crew()
	# Anything a newer version added keeps its starting value.
	crew.merge(save.crew.duplicate(true), true)
	crew.ready = 0
	_known = save.people.duplicate(true)
	_scrap_day = int(save.get("scrap_day", 0))
	_srv_add(1, _my_name, prefs.look)
	# The host gets their own things back even under a new name.
	_restore(1, str(save.host))
	_flush()
	_srv_launch()
	_send_vitals()
	_set_phase.rpc("shop", 0.0)


func _open_lobby(alone: bool) -> void:
	solo = alone
	_known.clear()
	phase = "lobby"
	_srv_add(1, _my_name, prefs.look)
	_reset_crew()
	_flush()
	_srv_launch()
	_set_phase.rpc("lobby", 0.0)


func leave(message: String = "") -> void:
	gramophone = false
	rests.clear()
	wilds.clear()
	_finish_cut()
	if hosting() and free_play() and playing() and _srv.has(1):
		_srv_save()
	sfx.set_under(false)
	phase = "menu"
	paused = false
	solo = false
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for pid: int in players:
		players[pid].queue_free()
	players.clear()
	roster.clear()
	crew.clear()
	vitals.clear()
	wood = {}
	loot = {}
	boats.clear()
	map_choice = world.map_index
	sfx.set_motor(0.0)
	world.set_boats([])
	world.set_loot(loot)
	fire = 70.0
	world.set_wood(wood)
	world.set_fire(0.7)
	_srv.clear()
	_known.clear()
	pots = {}
	_pot_t.clear()
	_pot_owner.clear()
	surprise = {}
	_event_kind = ""
	_event_loot.clear()
	world.set_pots(pots)
	_baits.clear()
	_marks.clear()
	for bid: int in views:
		views[bid].node.queue_free()
	views.clear()
	world.set_hotspot(Vector3.ZERO, false)
	world.set_shark(Vector3.ZERO, false)
	world.set_look(0)
	world.angler.diving = false
	world.set_vault(false)
	sfx.set_mood("calm")
	director.troupe.strike(false)
	world.set_lamp(true)
	_menu_cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_menu(message)


func _find_ip() -> String:
	for ip: String in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10."):
			return ip
		if ip.begins_with("172."):
			var second: int = int(ip.split(".")[1])
			if second >= 16 and second <= 31:
				return ip
	return "this computer's IP address"


func _on_connected() -> void:
	_register.rpc_id(1, _my_name, prefs.look)


func _on_failed(message: String) -> void:
	# Deferred: the connection can't be replaced while it is still reporting the failure.
	leave.call_deferred(message)


func _on_peer_left(pid: int) -> void:
	if not hosting() or not _srv.has(pid):
		return
	var gone: String = _srv[pid].name
	var bid: int = _held_bait(pid)
	if bid != 0:
		_drop_tethers(bid, false)
		_baits.erase(bid)
	_drop_helpers(pid)
	_remember(pid)
	_srv_unseat(pid)
	_srv.erase(pid)
	_dirty = true
	_crew_dirty = true
	_toast.rpc("%s left" % gone, 0)
	if phase == "shop":
		_check_ready()


# ------------------------------------------------------------------ small questions

func hosting() -> bool:
	return phase != "menu" and multiplayer.is_server()


func playing() -> bool:
	return phase == "day" or phase == "boss"


## Pausing only stops the lake when nobody else is on it.
func frozen() -> bool:
	return paused and solo


func controls_on() -> bool:
	return cut == "" and (playing() or phase == "lobby" or phase == "shop" or phase == "vault" or phase == "dream") and not paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func my_player() -> Node3D:
	return players.get(multiplayer.get_unique_id())


func stats_of(pid: int) -> Array:
	return roster.get(pid, [])


## 0 food, 1 warmth, 2 health, 3 seconds left passed out, 4 driftwood carried, 5 air
func vital(pid: int, index: int) -> float:
	var row: Array = vitals.get(pid, [])
	if row.size() > index:
		return float(row[index])
	return 100.0 if index < 3 or index == 5 else 0.0


func near_fire(pos: Vector3) -> bool:
	return pos.distance_to(world.fire_pos()) < FIRE_REACH


## Close enough to something burning to get warm or cook.
func cozy(pos: Vector3) -> bool:
	if (near_fire(pos) and fire > 0.0) or world.near_brazier(pos):
		return true
	return by_stove(pos)


## Below deck next to a ship's stove, which never goes out.
func by_stove(pos: Vector3) -> bool:
	if pos.y > 9.0 or pos.y < -3.0:
		return false
	for i in boats.size():
		if Ship.is_ship(int(boats[i].type)) and Ship.by_stove(on_boat(i, pos)):
			return true
	return false


## A place in the world, seen from aboard a boat.
func on_boat(index: int, pos: Vector3) -> Vector3:
	return world.boat_frame(index).affine_inverse() * pos


func from_boat(index: int, pos: Vector3) -> Vector3:
	return world.boat_frame(index) * pos


func near_pot(pos: Vector3) -> int:
	for id: int in pots:
		var at: Vector3 = pots[id][0]
		if Vector2(at.x - pos.x, at.z - pos.z).length() < 4.4 and pos.y < 20.0:
			return id
	return 0


func near_loot(pos: Vector3) -> int:
	for lid: int in loot:
		var at: Vector3 = loot[lid][1]
		if at.distance_to(pos) < (3.2 if pos.y < -3.0 else 2.1):
			return lid
	return 0


## [boat, seat] for a player, or an empty list.
func seat_of(pid: int) -> Array:
	for i in boats.size():
		var seat: int = boats[i].seats.find(pid)
		if seat >= 0:
			return [i, seat]
	return []


## A boat with room within reach, or -1.
func rod_of(pid: int) -> Array:
	var row: Array = roster.get(pid, [])
	return Kit.RODS[int(row[7]) if row.size() > 7 else 0]


func pet_of(pid: int) -> int:
	var row: Array = roster.get(pid, [])
	return int(row[11]) if row.size() > 11 else 0


func lure_of(pid: int) -> Array:
	var row: Array = roster.get(pid, [])
	return Kit.LURES[int(row[8]) if row.size() > 8 else 0]


## The store whose counter you're standing at, or -1.
func near_store(pos: Vector3, reach: float = 2.5) -> int:
	if not (playing() or phase == "shop") or pos.y < -0.35 or pos.y > 4.0:
		return -1
	if not wilds.near_yard(pos, reach).is_empty():
		return Kit.YARD
	var best: int = -1
	var least: float = reach
	for i in world.stores.size():
		var far: float = Vector2(world.stores[i].x - pos.x, world.stores[i].z - pos.z).length()
		if far < least:
			least = far
			best = i
	return best


## The same, unless E has something more pressing to do here.
func store_here(me: Node3D) -> int:
	if me.seated or me.fainted or not bait_held_by(me.id).is_empty() or near_fallen(me.id) != 0 or (playing() and (bait_near(me.global_position) or near_pot(me.global_position) != 0)):
		return -1
	if deep_sea() and playing() and voyage.near_folk(me.global_position) >= 0:
		return -1
	return near_store(me.global_position)


## E: step up to a counter if there is one, or ask the host what's here.
func press_use() -> void:
	var me: Node3D = my_player()
	if me == null:
		return
	var which: int = -1 if paused or cut != "" else store_here(me)
	if which < 0:
		ask("use", 0)
	elif Time.get_ticks_msec() - _left_shop > 250:
		if me.act != "idle":
			hud.toast("Your hands are full. Reel in first", 0)
			return
		cooler.put_away()
		hud.close_journal()
		hud.open_shop(which)
		sfx.play("bite", 0.8)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Close enough to the Fish Market to sell.
func at_market(pos: Vector3) -> bool:
	return near_store(pos, 4.0) == 0


## What the crew pays for a ware, and whether it's still for sale.
func ware_price(kind: String, id: Variant, pid: int = 0) -> int:
	match kind:
		"mend":
			return wear.bill(pid)
		"rod":
			return int(Kit.RODS[id][2])
		"lure":
			return int(Kit.LURES[id][2])
		"boat":
			return int(Kit.BOATS[id][2])
		"hat":
			return int(Kit.HATS[id][2])
		"pet":
			return int(Kit.PETS[id][2])
		"tool":
			return int(Kit.TOOLS[id][2])
		"up":
			return price(str(id))
		"meal":
			return Kit.MEAL_PRICE
		"kit":
			return Kit.KIT_PRICE
		"logs":
			return Kit.LOGS_PRICE
		"pot":
			return Kit.POT_PRICE
		"call":
			return int(Kit.CALLS[int(id) - 1][2])
	return 0


func owns(kind: String, id: Variant) -> bool:
	match kind:
		"rod":
			return crew.rods.has(id)
		"lure":
			return crew.lures.has(id)
		"boat":
			return crew.fleet.has(id)
		"hat":
			return crew.hats.has(id)
		"pet":
			return crew.pets.has(id)
		"tool":
			return int(id) == 0 or crew.tools.has(id)
		"up":
			return maxed(str(id))
	return false


## Everything the shop screen says about one thing: its name, price tag, button, and whether you can press it.
func ware_info(kind: String, id: Variant, pid: int) -> Dictionary:
	var cost: int = ware_price(kind, id, pid)
	var rich: bool = int(crew.wallet) >= cost
	var out: Dictionary = {"name": "", "about": "", "tag": Kit.commas(cost), "can": rich, "mark": "", "pips": []}
	out.verb = "Buy for %s" % Kit.commas(cost) if rich else "You need %s more" % Kit.commas(cost - int(crew.wallet))
	var stats: Array = stats_of(pid)
	match kind:
		"rod", "lure", "hat", "pet", "tool":
			var row: Array = {"rod": Kit.RODS, "lure": Kit.LURES, "hat": Kit.HATS, "pet": Kit.PETS, "tool": Kit.TOOLS}[kind][id]
			var column: int = {"rod": 7, "lure": 8, "hat": 10, "pet": 11, "tool": 13}[kind]
			out.name = row[0]
			out.about = row[1] if kind != "tool" else "%s.\n%s." % [row[1], row[3]]
			if owns(kind, id):
				var on: bool = stats.size() > column and int(stats[column]) == int(id)
				out.can = true
				out.mark = "ON" if on else "OWNED"
				out.tag = "in use" if on else "yours"
				out.verb = {"rod": ["Use this rod", "Put it away"], "lure": ["Use this lure", "Put it away"], "hat": ["Put it on", "Take it off"], "pet": ["Bring it along", "Leave it here"], "tool": ["Carry it", "Put it away"]}[kind][1 if on else 0]
		"boat":
			var boat: Array = Kit.BOATS[id]
			out.name = boat[0]
			out.about = "%s.\nSeats %d." % [boat[1], int(boat[5])]
			if owns(kind, id):
				out.can = false
				out.mark = "OWNED"
				out.tag = "yours"
				out.verb = "Tied up at the docks"
		"up":
			var up: Array = Kit.UPGRADES[id]
			out.name = up[0]
			out.about = "%s.\nLevel %d of %d, for the whole crew." % [up[1], level(id), int(up[3])]
			out.pips = [level(id), int(up[3])]
			if maxed(id):
				out.can = false
				out.mark = "MAX"
				out.tag = "done"
				out.verb = "Fully upgraded"
			elif players.has(pid) and wilds.too_near(str(id), players[pid].global_position):
				out.can = false
				out.mark = "FAR YARDS"
				out.about = "%s.\nLevel %d of %d. The last level takes a yard over %s m from home." % [up[1], level(id), int(up[3]), Kit.commas(int(Kit.YARD_FAR))]
				out.verb = "Not fitted at this yard"
		"call":
			var lure: Array = Kit.CALLS[int(id) - 1]
			out.name = lure[0]
			out.about = "%s." % lure[1]
			if not free_play():
				out.can = false
				out.mark = "LOCKED"
				out.name = "Locked drawer"
				out.about = "Something in here is humming."
				out.tag = "?"
				out.verb = "Opens after week 3"
			elif int(crew.call) > 0:
				out.can = false
				out.mark = "OWNED" if int(crew.call) == int(id) else ""
				out.verb = "You have it. B throws it" if int(crew.call) == int(id) else "One boss lure at a time"
		"mend":
			out.name = "Repairs"
			out.about = "Mends every boat within %d m of the yard.\nBoats lying still near home get mended for free." % int(wear.YARD_REACH)
			if cost <= 0:
				out.can = false
				out.tag = "none due"
				out.verb = "Nothing to mend"
		"meal", "kit":
			var have: int = pack.held("chowder" if kind == "meal" else "kit")
			out.name = "Hot Chowder" if kind == "meal" else "First Aid Kit"
			out.about = ("Fills you up and warms you through. Press 5 to eat one.\nYou have %d." if kind == "meal" else "Gives back half your health. Press 7 to use one.\nYou have %d.") % have
			if have >= pack.MAX_EACH:
				out.can = false
				out.verb = "You can't carry any more"
		"logs":
			out.name = "Firewood"
			out.about = "Two logs for the campfire.\nYou're carrying %d of %d." % [int(vital(pid, 4)), MAX_WOOD]
			if int(vital(pid, 4)) >= MAX_WOOD:
				out.can = false
				out.verb = "Your arms are full"
		"pot":
			out.name = "Crab Pot"
			out.about = "Press G near water to drop it, then come back for the crabs.\nYou're carrying %d." % (int(stats[12]) if stats.size() > 12 else 0)
	return out


func near_boat(pos: Vector3) -> int:
	if pos.y < -2.5:
		return -1
	for i in boats.size():
		var at: Vector3 = boats[i].pos
		if not boats[i].seats.has(0):
			continue
		if Ship.is_ship(int(boats[i].type)):
			if pos.y < 6.0 and Ship.gap(on_boat(i, pos)) < 3.0:
				return i
		elif Vector2(at.x - pos.x, at.z - pos.z).length() < 3.8:
			return i
	return -1


## Runs on the driver's own machine, then goes out to everyone.
func drive(index: int, delta: float, gas: float, turn: float) -> void:
	var b: Dictionary = boats[index]
	var kind: Array = Kit.BOATS[int(b.type)]
	var top: float = float(kind[3]) * (1.0 + 0.2 * level("motor")) * wear.pace(index)
	if not Ship.is_ship(int(b.type)):
		# Big seas are hard work in something small.
		top *= 1.0 - 0.35 * clampf(world.rough - 0.4, 0.0, 1.0)
	else:
		top *= wilds.drag(index) * (1.0 + 0.12 * level("sails"))
	var big: float = kind[6]
	var climb: float = kind[8]
	var ship: bool = Ship.is_ship(int(b.type))
	var aim: float = gas * top if gas >= 0.0 else gas * top * 0.4
	b.speed = move_toward(b.speed, aim, (top * 0.65 if absf(gas) > 0.05 else 3.5) * delta)
	var bite: float = clampf(absf(b.speed) / 4.0, 0.0, 1.0) * signf(b.speed)
	var yaw: float = wrapf(b.yaw - turn * float(kind[4]) * bite * delta, -PI, PI)
	if not world.boat_blocked(b.pos, yaw, big, climb, ship):
		b.yaw = yaw
	var next: Vector3 = b.pos + Vector3(0, 0, -1).rotated(Vector3.UP, b.yaw) * b.speed * delta
	if undertow_up() and phase == "boss" and crew.rage:
		# The whirlpool drags at anything nearby.
		var drag: Vector3 = undertow_spot() - next
		drag.y = 0.0
		if drag.length() < 34.0:
			next += drag.normalized() * 3.2 * delta
	if world.boat_blocked(next, b.yaw, big, climb, ship):
		if absf(b.speed) > 2.5:
			sfx.play("snap", 0.6)
			my_player().shake = 0.35
			wear.crashed(index, b.speed)
		b.speed *= -0.3
	else:
		b.pos = next
	b.view = b.pos
	b.view_yaw = b.yaw
	_boat_send_t -= delta
	if _boat_send_t <= 0.0:
		_boat_send_t = 0.05
		if multiplayer.get_peers().size() > 0:
			_move_boat.rpc(index, b.pos, b.yaw, b.speed)


func _float_boats(delta: float) -> void:
	var mine: Array = seat_of(multiplayer.get_unique_id())
	_wake_t -= delta
	var wake: bool = _wake_t <= 0.0
	if wake:
		_wake_t = 0.16
	var hum: float = 0.0
	for i in boats.size():
		var b: Dictionary = boats[i]
		var i_drive: bool = not mine.is_empty() and int(mine[0]) == i and int(mine[1]) == 0
		if not i_drive:
			b.view = b.view.lerp(b.pos, clampf(delta * 10.0, 0.0, 1.0))
			b.view_yaw = lerp_angle(b.view_yaw, b.yaw, clampf(delta * 10.0, 0.0, 1.0))
			if int(b.seats[0]) == 0:
				b.speed = move_toward(b.speed, 0.0, 6.0 * delta)
		var hover: bool = int(b.type) == 4
		world.place_boat(i, b.view, b.view_yaw, b.speed, hover)
		var rush: float = absf(b.speed) / 11.0
		if wake and rush > 0.25 and world.height(b.view.x, b.view.z) < 0.0:
			var stern: float = 10.4 if Ship.is_ship(int(b.type)) else 2.2
			world.ripple(b.view + Vector3(0, 0, stern).rotated(Vector3.UP, b.view_yaw), (1.2 + rush * 1.6) * (2.4 if stern > 5.0 else 1.0))
		if not mine.is_empty() and int(mine[0]) == i:
			hum = 0.25 + rush
	sfx.set_motor(hum)


## Shows a place's name as you arrive.
func _watch_area() -> void:
	var me: Node3D = my_player()
	if me == null or not (playing() or phase == "lobby"):
		return
	if world.deep:
		_watch_wild(me.global_position)
	var here: int = world.area_at(me.global_position)
	if here == _area:
		return
	_area = here
	if here > 0:
		if int(_places.get("map", -1)) != world.map_index:
			_places = {"map": world.map_index}
		_places[here] = true
		if _places.size() > world.isles.size():
			trophy("places")
		var hints: Array = ["Salvage crates and driftwood", "Berries to eat, and a warm brazier", "The rarest fish swim here", "Soak to get warm and heal", "Offer a fish for a blessing", "Dig where X marks the spot"]
		hud.announce(world.isles[here - 1].name, hints[int(world.isles[here - 1].kind) - 1], 3.0)


## The same for the islands past the edge of the chart.
func _watch_wild(at: Vector3) -> void:
	var isle: Dictionary = world.ocean.isle_at(at)
	var called: String = isle.get("name", "")
	if called == _wild_place:
		return
	_wild_place = called
	if called != "" and crew.charted.has(isle.key):
		hud.announce(called, world.ocean.HINTS[int(isle.kind)], 3.0)


func near_wood(pos: Vector3) -> int:
	for wid: int in wood:
		var at: Vector3 = wood[wid]
		if at.distance_to(pos) < 2.0:
			return wid
	return 0


## A passed-out friend within reach, or 0.
func near_fallen(pid: int) -> int:
	if not players.has(pid):
		return 0
	for other: int in players:
		if other != pid and vital(other, 3) > 0.0 and players[other].global_position.distance_to(players[pid].global_position) < 2.8:
			return other
	return 0


func color_at(index: int) -> Color:
	return COLORS[index % COLORS.size()]


## The colour that stands for a player on the map and in lists: whatever their coat is.
func tint_of(row: Array) -> Color:
	if row.size() < 15:
		return color_at(0)
	var tint: Color = Looks.coat_of(row[14], color_at(int(row[1])))
	# Dark coats would vanish against the dark panels.
	return tint.lerp(Color.WHITE, clampf(0.55 - tint.get_luminance(), 0.0, 0.4))


## Saves a new look on this computer, and shows it to the crew if there is one.
func set_look(look: Array) -> void:
	set_pref("look", Looks.clean(look))
	if phase != "menu":
		_ask_look.rpc_id(1, prefs.look)


func level(key: String) -> int:
	if crew.is_empty():
		return 0
	var up: Dictionary = crew.up
	return int(up.get(key, 0))


## Which of the five kinds of day this is. Endless runs go round again.
func kind_of_day() -> int:
	if free_play():
		# Four kinds of weather, plus whatever a boss lure brings.
		return LAST_DAY if phase == "boss" else posmod(int(crew.day) - LAST_DAY * 3 - 1 + (LAST_DAY * 3 if deep_sea() else 0), LAST_DAY - 1) + 1
	return (int(crew.day) - 1) % LAST_DAY + 1


func lap() -> int:
	return 0 if deep_sea() else mini((int(crew.day) - 1) / LAST_DAY, 3)


## Three weeks, three bosses, and after that the lake is yours. The deep sea never had quotas.
func free_play() -> bool:
	return not crew.is_empty() and (int(crew.day) > LAST_DAY * 3 or deep_sea())


func deep_sea() -> bool:
	return not crew.is_empty() and int(crew.map) == Kit.DEEP_MAP


## Whose week it is: 0 the Big One, 1 the Undertow, 2 the Night Heron.
## In free play it's -1 for nobody, unless a boss lure has called one in.
func foe() -> int:
	if crew.is_empty():
		return 0
	if free_play():
		return int(crew.foe) if phase == "boss" else -1
	return mini(lap(), 2)


func undertow_week() -> bool:
	return foe() == 1


## [name, hint] for today.
func day_row() -> Array:
	if free_play():
		return [boss_name(), "You asked for this."] if phase == "boss" else Kit.FREE_DAYS[kind_of_day() - 1]
	return [Kit.DAYS, Kit.WEEK_TWO, Kit.WEEK_THREE][foe()][kind_of_day() - 1]


func boss_name() -> String:
	if phase == "dream":
		return "Cthulhu"
	if phase == "vault":
		return "Captain Oinkbeard"
	return ["The Big One", "The Undertow", "The Night Heron"][maxi(foe(), 0)]


## The Undertow comes and goes by the clock, so every screen agrees without extra messages.
func _undertow_turn() -> int:
	var whole: float = BOSS_TIME if phase == "boss" else DAY_TIME
	return int((whole - time_left) / (32.0 if phase == "boss" else 80.0))


func undertow_up() -> bool:
	if not undertow_week() or not playing():
		return false
	if phase == "boss":
		var age: float = fmod(BOSS_TIME - time_left, 32.0)
		return int(crew.boss) > 0 and age > 1.5 and age < 26.0
	return _visiting()


## On ordinary days the week's boss drops by for part of every 80 seconds, unless it's been beaten back.
func _visiting() -> bool:
	var age2: float = fmod(DAY_TIME - time_left, 80.0)
	return kind_of_day() < LAST_DAY and age2 > 32.0 and age2 < 68.0 and _undertow_turn() != int(crew.sunk)


func undertow_spot() -> Vector3:
	var a: float = _undertow_turn() * 2.4 + int(crew.day) * 1.3
	return Vector3(sin(a) * 43.0, 0, cos(a) * 43.0)


func heron_up() -> bool:
	if foe() != 2 or not playing():
		return false
	return int(crew.boss) > 0 if phase == "boss" else _visiting()


func beak_stuck() -> bool:
	return heron_up() and beak_wait <= 0.0 and beak_left > 0.0


## Everyone counts the strike down on their own clock, starting from the same warning.
func _tick_beak(delta: float) -> void:
	if beak_wait > 0.0:
		beak_wait -= delta
		return
	for pid: int in players:
		if foe() == 2 and players[pid].line_mode == Player.LINE_BOSS:
			# It can't pull free with a line on it.
			beak_left = maxf(beak_left, 1.0)
			return
	beak_left = maxf(beak_left - delta, 0.0)


func start_beak(at: Vector3, seconds: float) -> void:
	beak_at = at
	beak_wait = seconds
	beak_left = BEAK_STUCK


func boss_in_reach(pos: Vector3) -> bool:
	if phase == "vault":
		return int(crew.pig) > 0
	if undertow_week():
		return undertow_up() and Vector2(pos.x - undertow_spot().x, pos.z - undertow_spot().z).length() < 46.0
	if foe() == 2:
		return beak_stuck() and Vector2(pos.x - beak_at.x, pos.z - beak_at.z).length() < 42.0
	return phase == "boss"


## The point on the boss that a line goes to.
func boss_anchor() -> Vector3:
	if phase == "vault":
		return world.piggy.hold_point()
	if foe() == 2:
		return world.heron.hold_point()
	return world.undertow.hold_point() if undertow_week() else world.angler.global_position + Vector3(0, -2.0, 0)


func level_row() -> Array:
	return Kit.LEVELS[int(crew.diff) if not crew.is_empty() else difficulty]


## The shark and the gulls stay away on the first day, unless it's a nightmare or a second lap.
func wild() -> bool:
	return int(crew.day) >= 2 or int(crew.diff) == 2


func price(key: String) -> int:
	var row: Array = Kit.UPGRADES[key]
	return int(row[2]) * (level(key) + 1)


func maxed(key: String) -> bool:
	var row: Array = Kit.UPGRADES[key]
	return level(key) >= int(row[3])


func set_paused(on: bool) -> void:
	if phase == "won" or phase == "lost" or phase == "menu":
		return
	paused = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	hud.show_pause(on)


## Notices which device is in use, and gives a controller something to select in menus.
func _input(event: InputEvent) -> void:
	# Tab would only move between buttons if the menus saw it first.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB and phase != "menu" and cut == "":
		_command("bag")
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed:
		using_pad = true
		if hud.pad_focus():
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false


## Things a key or a controller button can ask for.
func _command(what: String, value: int = 0) -> void:
	match what:
		"pause":
			if hud.bag_open():
				toggle_bag(false)
			elif hud.journal_open():
				hud.close_journal()
			else:
				set_paused(not paused)
			return
		"journal":
			hud.toggle_journal()
			return
	if paused:
		return
	match what:
		"go":
			if phase == "shop":
				ask("ready", 0)
			elif hosting():
				if phase == "lobby":
					srv_start_run()
				elif phase == "day" and not free_play() and int(crew.banked) >= int(crew.quota):
					_srv_finish_day()
		"bag":
			toggle_bag(not hud.bag_open())
		"supply":
			if controls_on() or hud.bag_open():
				ask("supply", value)
		"pot":
			ask("pot", 0)
		"call":
			ask("call", 0)
		"ping":
			if controls_on() and my_player() != null:
				_ping.rpc(my_player().look_spot())
		"emote":
			if controls_on():
				_emote.rpc(value)
		"next_tool":
			if controls_on():
				_next_tool(value)
		"view":
			set_pref("first", not bool(prefs.first))
			hud.toast("First person" if prefs.first else "Third person", 0)
		"photo":
			wilds.take_picture()
			take_photo()


## Swaps what's in your free hand for the next thing the crew owns.
func _next_tool(way: int) -> void:
	if crew.is_empty() or not (playing() or phase == "shop"):
		return
	if cooler.hand != 0:
		# With a fish out, the same buttons choose which fish.
		cooler.swap(way)
		return
	var mine: Array = crew.tools.duplicate()
	if mine.is_empty():
		hud.toast("No tools yet. The Tool Shed sells them", 0)
		return
	mine.sort()
	var at: int = mine.find(tools.held_by(multiplayer.get_unique_id()))
	if at < 0:
		at = -1 if way > 0 else 0
	ask("wear_tool", int(mine[posmod(at + way, mine.size())]))


## The lake carries on while you rummage, so the mouse is all that changes hands.
func toggle_bag(open: bool) -> void:
	var me: Node3D = my_player()
	if open:
		if me == null or not (playing() or phase == "shop") or paused or me.fainted or cut != "" or not bait_held_by(me.id).is_empty():
			return
		if me.act != "idle":
			hud.toast("Your hands are full. Reel in first", 0)
			return
		hud.close_journal()
		hud.open_bag()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif hud.bag_open():
		_left_shop = Time.get_ticks_msec()
		hud.close_bag()
		if not paused and phase != "won" and phase != "lost":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## From the backpack: this one, please.
func take_fish(item_id: int) -> void:
	toggle_bag(false)
	cooler.take_out(item_id)


## Saves a picture without the display in the way.
func take_photo() -> void:
	hud.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var shot: Image = get_viewport().get_texture().get_image()
	hud.visible = true
	var folder: String = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	folder = "user://photos" if folder == "" else folder.path_join("The Sky Is Fishing")
	DirAccess.make_dir_recursive_absolute(folder)
	var stamp: String = Time.get_datetime_string_from_system().replace(":", "-").replace("T", " ")
	var saved: int = shot.save_png(folder.path_join("Photo %s.png" % stamp))
	sfx.play("tick", 0.7)
	hud.flash()
	hud.toast("Photo saved in %s" % ProjectSettings.globalize_path(folder) if saved == OK else "That photo couldn't be saved", 0)


func _unhandled_input(event: InputEvent) -> void:
	if phase == "menu":
		return
	if cut != "":
		var press: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]
		press = press or (event is InputEventMouseButton and event.pressed)
		press = press or (event is InputEventJoypadButton and event.pressed)
		# The click that started the game shouldn't also skip its opening.
		if press and _cut_age > 0.7:
			skip_cut()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				_command("pause")
			KEY_E:
				if hud.bag_open():
					toggle_bag(false)
			KEY_J:
				_command("journal")
			KEY_ENTER, KEY_KP_ENTER:
				_command("go")
			KEY_G:
				_command("pot")
			KEY_B:
				_command("call")
			KEY_I:
				_command("bag")
			KEY_5, KEY_6, KEY_7:
				_command("supply", int(event.keycode) - KEY_5)
			KEY_T:
				_command("ping")
			KEY_V:
				_command("view")
			KEY_Z:
				_command("next_tool", 1)
			KEY_P:
				_command("photo")
			KEY_1, KEY_2, KEY_3, KEY_4:
				_command("emote", int(event.keycode) - KEY_0)
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_B:
				if hud.bag_open():
					toggle_bag(false)
			JOY_BUTTON_START:
				_command("pause")
			JOY_BUTTON_BACK:
				_command("journal")
			JOY_BUTTON_LEFT_STICK:
				_command("bag")
			JOY_BUTTON_DPAD_UP:
				_command("call" if free_play() and phase == "day" else "go")
			JOY_BUTTON_RIGHT_SHOULDER:
				_command("pot")
			JOY_BUTTON_DPAD_LEFT:
				_command("ping")
			JOY_BUTTON_DPAD_RIGHT:
				_command("emote", 1)
			JOY_BUTTON_DPAD_DOWN:
				_command("emote", 2)
	elif event is InputEventMouseButton and event.pressed and not paused and not hud.bag_open():
		if controls_on() and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			# Without any tools the wheel keeps quiet.
			if not crew.tools.is_empty() or cooler.hand != 0:
				_command("next_tool", 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			return
		if (playing() or phase == "lobby" or phase == "shop" or phase == "vault" or phase == "dream") and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ------------------------------------------------------------------ scenes

## Which scene belongs to this moment, or an empty string. A second try at a day goes straight in.
func _scene_for(from: String, new_phase: String, seconds: float) -> String:
	if crew.is_empty():
		return ""
	var fresh: bool = int(crew.tries) == 0
	match new_phase:
		"day":
			if from == "vault":
				return "page" if crew.pig_done else ""
			if from == "boss":
				return ""
			if from == "dream":
				return "slept" if dream.won else ""
			var day: int = crew.day
			if deep_sea():
				return "voyage" if day == 1 and seconds > DAY_TIME - 1.0 else ""
			if fresh and seconds > DAY_TIME - 1.0:
				if day == 1:
					return "intro"
				if day == LAST_DAY + 1:
					return "wakes"
				if day == LAST_DAY * 2 + 1:
					return "arrives"
				if day == LAST_DAY * 3 + 1:
					return "free"
				if day < LAST_DAY * 3:
					return "tale_%d" % day
		"boss":
			if fresh and seconds > BOSS_TIME - 1.0:
				return ["sky_comes", "deep_comes", "heron_comes"][maxi(foe(), 0)]
		"won":
			return ["sky_falls", "deep_falls", "heron_falls"][maxi(foe(), 0)]
		"lost":
			return "lost"
		"dream":
			if seconds > dream.TIME - 1.0:
				return "dream"
		"vault":
			if seconds > VAULT_TIME - 1.0:
				return "vault"
	return ""


## Nell lives by the lighthouse once the first week is won.
func nell_is_back() -> bool:
	return not crew.is_empty() and phase != "menu" and phase != "lobby" and phase != "vault" and phase != "dream" and (lap() > 0 or deep_sea())


## Dark from the start of a run until Nell lights it on day 10.
func lamp_lit() -> bool:
	if crew.is_empty() or phase == "menu" or phase == "lobby":
		return true
	if deep_sea():
		return true
	var last: int = LAST_DAY * 2
	return int(crew.day) > last or (int(crew.day) == last and (phase == "boss" or phase == "won"))


## How many chapters of the story this crew has seen.
func chapters() -> int:
	if crew.is_empty() or phase == "lobby":
		return 0
	var day: int = crew.day
	if free_play() or (day == LAST_DAY * 3 and phase == "won"):
		return Kit.STORY.size()
	if day == LAST_DAY * 2 and phase == "won":
		return day + 1
	# Weeks 2 and 3 have an extra page between them.
	var page: int = 1 if day > LAST_DAY * 2 else 0
	# At the market the next day hasn't happened yet.
	return day + page - (1 if phase == "shop" and int(crew.tries) == 0 else 0)


func _start_cut(scene: String) -> void:
	cut = scene
	_cut_age = 0.0
	_cut_votes.clear()
	_cut_asked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.start_cut()
	director.start(scene)
	if not director.playing:
		_finish_cut()


## In co-op the scene ends early once everyone has asked to skip it.
func skip_cut() -> void:
	if cut == "" or _cut_asked:
		return
	_cut_asked = true
	ask("skip", 0)


func skip_asked() -> bool:
	return _cut_asked


func _run_cut(delta: float) -> void:
	_cut_age += delta
	_tick_beak(delta)
	if not prefs.scenes:
		skip_cut()
	if hosting():
		var waiting: bool = false
		for pid: int in _srv:
			if not _cut_votes.has(pid):
				waiting = true
		if not waiting or _cut_age >= director.total:
			_end_cut.rpc()
	elif _cut_age > director.total + 1.5:
		# The host has moved on without us.
		_finish_cut()


func _finish_cut() -> void:
	if cut == "":
		return
	cut = ""
	deep_show = false
	heron_show = false
	beak_wait = 0.0
	beak_left = 0.0
	world.undertow.peek = false
	director.stop()
	hud.end_cut()
	world.set_lamp(lamp_lit())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if phase == "won" or phase == "lost" else Input.MOUSE_MODE_CAPTURED
	var me: Node3D = my_player()
	if me != null and me.cam != null:
		me.cam.make_current()


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	var t9: int = Time.get_ticks_usec()
	_process_x(delta)
	if Time.get_ticks_usec() - t9 > 6000:
		print('TICKS game.gd _process ', Time.get_ticks_usec() - t9, ' at ', Engine.get_process_frames())

func _process_x(delta: float) -> void:
	var focus: Vector3 = Vector3.ZERO
	for bid: int in views:
		var v: Dictionary = views[bid]
		var node: Node3D = v.node
		node.position = node.position.lerp(v.goal, clampf(delta * 12.0, 0.0, 1.0))
		node.get_child(0).rotation.y += delta * 1.5
		focus = node.position
	_steer_angler(focus)
	world.hungry = false
	for pid: int in players:
		if int(cooler.hands.get(pid, -1)) >= 0 and cooler.in_reach(players[pid].global_position):
			world.hungry = true
	if not frozen():
		_float_boats(delta)
		_watch_area()
	var viewer: Camera3D = get_viewport().get_camera_3d()
	if not crew.is_empty() and (phase == "day" or phase == "boss"):
		world.keep_time(float(int(crew.day) % 40) * DAY_TIME + DAY_TIME - time_left)
	var self_node: Node3D = my_player()
	world.sheltered = self_node != null and self_node.afoot and Ship.indoors(self_node.deck_pos)
	sfx.set_shanty(gramophone and self_node != null and self_node.on_ship)
	world.tick(0.0 if frozen() else delta, viewer.global_position if viewer != null else Vector3.ZERO)
	if phase == "menu":
		var t: float = Time.get_ticks_msec() * 0.00006
		_menu_cam.position = Vector3(sin(t) * 31.0, 6.0, cos(t) * 31.0)
		_menu_cam.look_at(Vector3(0, 8.5, 0))
		world.set_progress(0.6)
	elif phase == "day":
		# Free days go up and then down, so the sun never jumps from one to the next.
		var gone: float = 1.0 - time_left / DAY_TIME
		world.set_progress(1.0 - gone if free_play() and int(crew.day) % 2 == 1 else gone)
	elif phase == "boss":
		world.set_progress(1.0 - time_left / BOSS_TIME)


func _steer_angler(focus: Vector3) -> void:
	if phase == "vault":
		var prey: Node3D = my_player()
		for pid: int in players:
			if players[pid].line_mode == Player.LINE_BOSS:
				prey = players[pid]
		if prey != null:
			world.piggy.face_toward = prey.global_position
	var beast: Node3D = world.angler
	var deep_one: Node3D = world.undertow
	deep_one.up = undertow_up() or deep_show
	deep_one.furious = phase == "boss" and bool(crew.rage)
	if deep_one.up:
		deep_one.spot = undertow_spot()
	if deep_one.up != _was_up:
		_was_up = deep_one.up
		if _was_up:
			sfx.play("roar", 0.6)
			world.splash(undertow_spot(), 5.0)
			if phase == "day" and cut == "":
				hud.toast("The Undertow has surfaced! Hook it for coins, or keep clear", 1)
	_steer_heron()
	if cut != "" and director.steers:
		beast.diving = false
		beast.gape = 0.3
		beast.goal = director.beast_goal
	elif phase == "won" and foe() == 0 and not sky_home:
		beast.diving = true
		# Falls outward, so it always lands in the lake.
		var outward: Vector3 = Vector3(beast.position.x, 0, beast.position.z)
		outward = outward.normalized() if outward.length() > 0.5 else Vector3(0, 0, 1)
		beast.goal = outward * 44.0 + Vector3(0, -16, 0)
	elif phase == "boss" and foe() == 0:
		var a: float = time_left * 0.11
		var hp: float = float(crew.boss) / maxf(float(crew.boss_max), 1.0)
		beast.goal = Vector3(sin(a) * 17.0, 12.5 + hp * 6.5, cos(a) * 17.0)
		beast.gape = 0.9 if crew.rage else 0.55
	elif cut == "intro":
		beast.diving = false
		beast.goal = Vector3(0, 25.0, 32.0)
		beast.gape = 0.6
	else:
		beast.diving = false
		beast.goal = Vector3(focus.x * 0.6, 33.0, focus.z * 0.6 + 4.0)
		beast.gape = 0.6 if focus.y > 8.0 else 0.2


func _steer_heron() -> void:
	var bird: Node3D = world.heron
	var was: bool = bird.here
	bird.here = heron_up() or heron_show
	bird.furious = phase == "boss" and bool(crew.rage)
	bird.poised = bird.here and beak_wait > 0.0
	bird.down = bird.here and beak_wait < 0.2 and beak_left > 0.0
	bird.aim = beak_at
	if bird.poised or bird.down:
		# Close enough to reach, but never on top of the island.
		var out: Vector3 = Vector3(beak_at.x, 0, beak_at.z)
		var far: float = out.length()
		out = out / far if far > 0.5 else Vector3(0, 0, 1)
		bird.stand = out * maxf(far + 13.0, 20.0)
	elif cut != "":
		bird.stand = Vector3(5, 0, 38)
	else:
		var a: float = time_left * 0.05 + (0.0 if crew.is_empty() else float(crew.day))
		bird.stand = Vector3(sin(a) * 35.0, 0, cos(a) * 35.0)
	if bird.here and not was and phase == "day" and cut == "":
		sfx.play("gull", 0.45)
		hud.toast("The Night Heron is here! Dodge the beak, then hook it while it's stuck", 1)


func _physics_process(delta: float) -> void:
	var t9: int = Time.get_ticks_usec()
	_physics_process_x(delta)
	if Time.get_ticks_usec() - t9 > 6000:
		print('TICKS game.gd _physics_process ', Time.get_ticks_usec() - t9, ' at ', Engine.get_process_frames())

func _physics_process_x(delta: float) -> void:
	if frozen():
		return
	if cut != "":
		# The day, the bosses and the weather's temper all wait for the scene.
		_run_cut(delta)
		return
	_clock += delta
	_tick_beak(delta)
	if phase == "day" and not surprise.is_empty():
		surprise.left = maxf(float(surprise.left) - delta, 0.0)
	if playing():
		if time_left > 30.0 and time_left - delta <= 30.0 and not (free_play() and phase == "day"):
			sfx.play("horn")
			if phase == "day":
				hud.toast("30 seconds left. Time to bring your catch home", 1)
		time_left = maxf(time_left - delta, 0.0)
	if phase == "vault" or phase == "dream":
		time_left = maxf(time_left - delta, 0.0)
	if not hosting():
		return
	_srv_fishing()
	if phase == "vault":
		_srv_vault(delta)
	if phase == "dream":
		dream.srv_tick(delta)
	if playing():
		cooler.srv_tick()
		_srv_baits(delta)
		_srv_marks(delta)
		_srv_hotspot(delta)
		_srv_gulls(delta)
		_srv_wood(delta)
		_srv_shark(delta)
		_srv_undertow(delta)
		_srv_heron(delta)
		voyage.srv_tick(delta)
		weather.srv_tick(delta)
		wilds.srv_tick(delta)
		wear.srv_tick(delta)
		_srv_rest(delta)
		_srv_crabs(delta)
		_srv_pots(delta)
		_srv_events(delta)
		_second_t -= delta
		if _second_t <= 0.0:
			_second_t = 1.0
			_set_time.rpc(time_left)
		if not _srv_survive(delta):
			return
		if time_left <= 0.0:
			_srv_finish_day()
	_sync_t -= delta
	if _sync_t <= 0.0:
		_sync_t = 0.06
		_send_baits()
		_set_shark.rpc(_shark_pos(), _shark_on)
		if _dirty or _crew_dirty:
			_flush()
	_vital_t -= delta
	if _vital_t <= 0.0:
		_vital_t = 0.2
		_send_vitals()


# ------------------------------------------------------------------ host: the run

func _srv_add(pid: int, player_name: String, look: Array) -> void:
	var used: Array = []
	for other: int in _srv:
		used.append(_srv[other].color)
	var color: int = 0
	while color in used:
		color += 1
	_srv[pid] = {
		"name": player_name, "color": color, "look": Looks.clean(look), "score": 0, "bag": 0, "bag_n": 0, "rescues": 0, "caught": 0, "items": [], "loose": 0, "stuff": pack.fresh_stuff(), "fresh": true,
		"fs": "idle", "fish": 0, "big": 1.0, "at": 0.0, "rare": 0.0, "spot": Vector3.ZERO,
		"tether": 0, "target": 0, "line_off": 0.0, "throw_at": 0.0, "fuse": 0.0, "ready": false, "gull": false, "bubbly": false,
		"rod": 0, "lure": 0, "wanted": 0, "hat": 0, "pet": 0, "tool": 0, "pots": 0,
		"food": 100.0, "warm": 100.0, "hp": 100.0, "down": 0.0, "wood": 0, "help": 0, "air": 100.0,
	}
	_dirty = true
	_restore(pid, player_name)


func _remember(pid: int) -> void:
	var row: Dictionary = {}
	for key: String in KEPT:
		row[key] = _srv[pid][key]
	_known[str(_srv[pid].name).to_lower()] = row


## Hands someone their things back if this run has seen their name before.
func _restore(pid: int, old_name: String) -> void:
	var key: String = old_name.to_lower()
	if not _known.has(key):
		return
	var row: Dictionary = _known[key]
	_known.erase(key)
	for field: String in KEPT:
		if row.has(field):
			_srv[pid][field] = row[field]
	pack.srv_restored(pid)
	_dirty = true


# ------------------------------------------------------------------ host: saving

func _srv_save() -> void:
	var book: Dictionary = _known.duplicate(true)
	for pid: int in _srv:
		var row: Dictionary = {}
		for key: String in KEPT:
			row[key] = _srv[pid][key]
		book[str(_srv[pid].name).to_lower()] = row
	var shared: Dictionary = crew.duplicate(true)
	if phase == "won":
		# Carrying on later starts at the next week's market.
		shared.day = int(shared.day) + 1
		shared.tries = 0
		shared.lanterns = mini(int(shared.lanterns) + 1, int(level_row()[3]))
		shared.note = "Welcome back. No more quotas from here on." if int(shared.day) > LAST_DAY * 3 else "Welcome back. A new week starts today."
	var data: Dictionary = {
		"solo": solo, "crew": shared, "people": book, "host": str(_srv[1].name),
		"scrap_day": _scrap_day, "saved_at": int(Time.get_unix_time_from_system()),
	}
	var file: FileAccess = FileAccess.open(_save_path(), FileAccess.WRITE)
	if file != null:
		file.store_var(data)


## The story and the deep sea keep separate saves, so one never overwrites the other.
func _save_path() -> String:
	if deep_sea():
		return SAVE_DEEP_SOLO if solo else SAVE_DEEP_CREW
	return SAVE_SOLO if solo else SAVE_CREW


func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 8:
		return {}
	var data: Variant = file.get_var()
	if data is Dictionary and data.has("crew") and data.has("people") and data.has("solo") and data.has("host") and data.crew is Dictionary and data.crew.has("day") and data.crew.has("map") and data.crew.has("diff"):
		return data
	return {}


## The newer of the solo and co-op saves for whichever game is picked on the menu, or an empty dictionary.
func latest_save() -> Dictionary:
	var below: bool = map_choice == Kit.DEEP_MAP
	var a: Dictionary = _read_save(SAVE_DEEP_SOLO if below else SAVE_SOLO)
	var b: Dictionary = _read_save(SAVE_DEEP_CREW if below else SAVE_CREW)
	return a if int(a.get("saved_at", -1)) >= int(b.get("saved_at", -1)) else b


func _forget_save() -> void:
	var path: String = _save_path()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _reset_crew() -> void:
	# Every deep sea run gets an ocean of its own, and keeps it.
	var sea: int = int(crew.get("sea", 0))
	if map_choice != Kit.DEEP_MAP:
		sea = 0
	elif sea == 0:
		sea = randi_range(1, 999999)
	crew = {
		"sea": sea, "charted": [], "farthest": 0, "cargo": {}, "chart": {}, "loads": 0, "wear": {},
		"day": 1, "quota": 0, "banked": 0, "wallet": 0, "lanterns": int(Kit.LEVELS[difficulty][3]), "diff": difficulty, "map": map_choice, "rage": false, "weak": 0, "sunk": -1, "scraps": 3 if _my_name.to_lower() == "oink" else 0, "pig": 0, "pig_max": 0, "pig_done": false, "tries": 0, "jobs": [], "boss": 0, "boss_max": 0, "foe": -1, "call": 0, "quests": {}, "finished": [], "kinds": [], "stones": [false, false, false], "slept": false,
		"ready": 0, "note": "", "up": {}, "rods": [0], "lures": [0], "hats": [0], "pets": [0], "tools": [], "fleet": [0] if solo else [0, 0], "wanted": 2, "rate": 1.0,
	}
	if map_choice == Kit.DEEP_MAP:
		# Nell lends the crew her trawler and a little spending money.
		crew.wallet = 120
		crew.fleet = [3] if solo else [3, 0]
		if _my_name.to_lower() == "fhtagn":
			# For anyone who already knows the way.
			crew.stones = [true, true, true]
			crew.wallet = 5000
	_crew_dirty = true


func srv_start_run() -> void:
	_reset_crew()
	_known.clear()
	_scrap_day = 0
	tools.srv_new_run()
	for pid: int in _srv:
		_srv[pid].score = 0
		_srv[pid].rescues = 0
		_srv[pid].caught = 0
		_srv[pid].rod = 0
		_srv[pid].lure = 0
		_srv[pid].hat = 0
		_srv[pid].pet = 0
		_srv[pid].tool = 0
		_srv[pid].pots = 0
		_srv[pid].stuff = pack.fresh_stuff()
		_srv[pid].fresh = true
		_srv[pid].food = 100.0
		_srv[pid].hp = 100.0
	_srv_begin_day()


func _srv_begin_day() -> void:
	_srv_clear_lake()
	var day: int = kind_of_day()
	var row: Array = Kit.DAYS[day - 1]
	crew.sunk = -1
	crew.foe = -1
	_slam_t = 3.0
	_stab_t = 6.0
	_touch_t = 0.0
	crew.banked = 0
	crew.note = ""
	crew.quota = int(int(row[2]) * (1.0 + 0.75 * (_srv.size() - 1)) * float(level_row()[1]) * (1.0 + 0.7 * lap()))
	if free_play():
		crew.quota = 0
	crew.rage = false
	_srv_set_market()
	_kinds.clear()
	_srv_pick_jobs()
	_srv_launch()
	_srv_make_camp()
	_visited.clear()
	tools.srv_new_day()
	_event_t = randf_range(50.0, 100.0)
	_luck_until = 0.0
	_offerings = 0
	_gull_t = randf_range(30.0, 45.0)
	_shark_at = Vector2(randf() * TAU, 33.0)
	_shark_rest = 30.0
	_shark_on = wild() and day != LAST_DAY
	_bait_t = 18.0
	_mark_t = 14.0
	_spot_t = 10.0
	if day == LAST_DAY:
		crew.boss_max = _boss_size(mini(lap(), 2)) - int(crew.weak)
		crew.boss = crew.boss_max
	_flush()
	_set_phase.rpc("boss" if day == LAST_DAY else "day", BOSS_TIME if day == LAST_DAY else DAY_TIME)
	voyage.srv_begin()
	crew.wear = {}
	weather.srv_new_day()
	wilds.srv_begin()


func _srv_clear_lake(keep_bags: bool = false) -> void:
	cooler.srv_clear()
	_baits.clear()
	_marks.clear()
	_srv_end_event()
	_srv_haul_pots()
	_shark_on = false
	_send_baits()
	for pid: int in _srv:
		srv_cancel(pid)
		if not keep_bags:
			pack.srv_clear(pid)
		_srv[pid].fuse = 0.0
		_srv[pid].ready = false
		_srv[pid].gull = false
	if _spot_on:
		_spot_on = false
		_set_hotspot.rpc(Vector3.ZERO, false)
	_dirty = true


## How many times a boss has to be hooked.
func _boss_size(which: int) -> int:
	return 4 + 2 * _srv.size() + (2 if int(crew.diff) == 2 else 0) + int([0, 4, 2][which])


func _srv_finish_day() -> void:
	# A fish in the air when the horn goes still counts.
	cooler.srv_tick(true)
	if free_play():
		if phase == "boss":
			_srv_end_call(int(crew.boss) <= 0)
		else:
			_srv_roll_day()
		return
	var day: int = kind_of_day()
	var passed: bool = int(crew.banked) >= int(crew.quota) if day < LAST_DAY else int(crew.boss) <= 0
	_srv_clear_lake(true)
	crew.ready = 0
	for pid: int in _srv:
		_srv[pid].down = 0.0
		_srv[pid].hp = maxf(_srv[pid].hp, 20.0)
	if passed and day == LAST_DAY:
		crew.weak = 0
		_flush()
		_set_phase.rpc("won", 0.0)
		return
	if passed:
		crew.day = int(crew.day) + 1
		crew.tries = 0
		crew.note = "Quota met! The crew banked %d." % int(crew.banked)
	else:
		crew.lanterns = int(crew.lanterns) - 1
		crew.tries = int(crew.tries) + 1
		if int(crew.lanterns) <= 0:
			_flush()
			_set_phase.rpc("lost", 0.0)
			return
		crew.note = "Not enough fish. A lantern goes out, and you try that day again." if day < LAST_DAY else "It got away. A lantern goes out, but it will be back."
	_srv_launch()
	_send_vitals()
	_flush()
	_set_phase.rpc("shop", 0.0)


## After a finale: on to the next week, or to free play once all three bosses are beaten.
func srv_endless() -> void:
	if phase != "won":
		return
	crew.day = int(crew.day) + 1
	crew.tries = 0
	# Winning a week relights a lantern.
	crew.lanterns = mini(int(crew.lanterns) + 1, int(level_row()[3]))
	crew.weak = 0
	crew.note = "No more quotas. Fish, explore, and stay as long as you like." if free_play() else ["", "Week 2. Something under the lake is awake, and quotas are higher.", "Week 3. Something saw the light, and quotas are higher."][lap()]
	_srv_launch()
	_flush()
	_set_phase.rpc("shop", 0.0)


# ------------------------------------------------------------------ host: free play

## One day runs into the next. Nobody gets moved, and nothing is taken away.
func _srv_roll_day() -> void:
	crew.day = int(crew.day) + 1
	crew.tries = 0
	_srv_set_market()
	_kinds.clear()
	_srv_pick_jobs()
	_visited.clear()
	tools.srv_new_day()
	_offerings = 0
	_srv_stock_isles()
	time_left = DAY_TIME
	_flush()
	_new_day.rpc(int(crew.day))
	weather.srv_new_day()
	_srv_save()


## Throws the crew's boss lure. The day waits, just as it does for the vault.
func _srv_call(pid: int) -> void:
	if not free_play() or phase != "day":
		return
	if int(crew.call) <= 0:
		_note.rpc_id(pid, "You need a boss lure. Lures & Bait sells them", "tick")
		return
	_held_time = clampf(time_left, 20.0, DAY_TIME - 2.0)
	crew.foe = int(crew.call) - 1
	crew.call = 0
	crew.rage = false
	crew.boss_max = _boss_size(int(crew.foe))
	crew.boss = crew.boss_max
	_baits.clear()
	_marks.clear()
	_send_baits()
	_srv_end_event()
	for each: int in _srv:
		srv_cancel(each)
		_srv_unseat(each)
		var p: Dictionary = _srv[each]
		p.gull = false
		p.down = 0.0
		p.hp = 100.0
	_srv_launch()
	_mark_t = 8.0
	_stab_t = 6.0
	_flush()
	_send_vitals()
	_set_phase.rpc("boss", BOSS_TIME)


## Win or lose, it's back to the same day. Nobody loses a lantern over a friendly match.
func _srv_end_call(won: bool) -> void:
	var which: int = crew.foe
	var pay: int = int(Kit.CALLS[which][2]) * 2 if won else 0
	_marks.clear()
	for pid: int in _srv:
		srv_cancel(pid)
		_srv[pid].down = 0.0
		_srv[pid].hp = maxf(_srv[pid].hp, 60.0)
	crew.rage = false
	crew.wallet = int(crew.wallet) + pay
	_flush()
	_send_vitals()
	_set_phase.rpc("day", _held_time)
	_call_over.rpc(which, won, pay)
	_srv_save()


## Passing out far from home shouldn't strand anyone, so empty boats come back too.
func _srv_fetch_boats(pid: int) -> void:
	for other: int in _srv:
		if not seat_of(other).is_empty():
			return
		if other != pid and players.has(other) and players[other].global_position.length() > 30.0:
			return
	_srv_launch()


# ------------------------------------------------------------------ host: bounties

func _srv_pick_jobs() -> void:
	crew.jobs = []
	if kind_of_day() == LAST_DAY:
		return
	var pool: Array = []
	for key: String in Kit.JOBS:
		if int(Kit.JOBS[key][3]) <= kind_of_day():
			pool.append(key)
	pool.shuffle()
	for key: String in pool.slice(0, 2):
		var row: Array = Kit.JOBS[key]
		var need: int = row[1]
		if row[4]:
			need = ceili(need * (1.0 + 0.5 * (_srv.size() - 1)))
		crew.jobs.append([key, 0, need, int(row[2]) + 10 * lap()])


## Moves a bounty along. best = true keeps the highest value instead of adding up.
func _srv_job(key: String, amount: int, best: bool = false) -> void:
	for job: Array in crew.jobs:
		if job[0] != key or int(job[1]) >= int(job[2]):
			continue
		job[1] = maxi(int(job[1]), amount) if best else int(job[1]) + amount
		_crew_dirty = true
		if int(job[1]) >= int(job[2]):
			crew.wallet = int(crew.wallet) + int(job[3])
			_job_done.rpc(str(Kit.JOBS[key][0]) % int(job[2]), int(job[3]))


# ------------------------------------------------------------------ host: gulls and the shark

func _srv_gulls(delta: float) -> void:
	_gull_t -= delta
	if _gull_t > 0.0 or not wild():
		return
	_gull_t = 3.0
	var loaded: Array = []
	for pid: int in _srv:
		if players.has(pid) and int(_srv[pid].bag_n) >= 3 and _held_bait(pid) == 0 and not _srv[pid].gull and _srv[pid].down <= 0.0:
			loaded.append(pid)
	if loaded.is_empty():
		return
	_gull_t = randf_range(34.0, 52.0) * float(level_row()[2])
	var victim: int = loaded[randi() % loaded.size()]
	_srv[victim].gull = true
	_gull.rpc(victim, GULL_TIME)


func _srv_gull_result(pid: int, dodged: bool) -> void:
	var p: Dictionary = _srv[pid]
	if not p.gull:
		return
	p.gull = false
	var lost: int = 0
	if dodged:
		_srv_job("gulls", 1)
	else:
		lost = pack.srv_lose(pid, 0.3)
		_dirty = true
	_gull_over.rpc(pid, lost)


func _shark_pos() -> Vector3:
	return _shark_mid + Vector3(sin(_shark_at.x) * _shark_at.y, _shark_down, cos(_shark_at.x) * _shark_at.y)


## Out in the endless sea the shark comes along, a little way behind.
func _srv_shark_follow() -> void:
	if not deep_sea():
		_shark_mid = Vector3.ZERO
		_shark_ring = 33.0
		return
	var here: Vector3 = _shark_pos()
	var lead: int = 0
	for pid: int in _srv:
		if not players.has(pid):
			continue
		var at: Vector3 = players[pid].global_position
		if Vector2(at.x - here.x, at.z - here.z).length() < 140.0:
			return
		lead = pid
	if lead == 0:
		return
	var goal: Vector3 = players[lead].global_position
	var isle: Dictionary = world.ocean.isle_at(goal)
	_shark_mid = Vector3(goal.x, 0, goal.z) if isle.is_empty() else isle.pos
	_shark_ring = 33.0 if isle.is_empty() else float(isle.size) + 16.0
	if Vector2(goal.x, goal.z).length() < 120.0:
		_shark_mid = Vector3.ZERO
		_shark_ring = 33.0
	_shark_at = Vector2(randf() * TAU, _shark_ring + 40.0)
	_shark_down = 0.0
	_shark_rest = maxf(_shark_rest, 12.0)


## Goes for swimmers first, then for the nearest fish on a line. Otherwise it circles.
func _srv_shark(delta: float) -> void:
	if not _shark_on:
		return
	_shark_rest -= delta
	_srv_shark_follow()
	var here: Vector3 = _shark_pos()
	var prey: int = 0
	var goal: Vector3 = Vector3.ZERO
	var closest: float = 999.0
	var swimmer: bool = false
	if _shark_rest <= 0.0:
		for pid: int in _srv:
			if not players.has(pid) or _held_bait(pid) != 0 or _srv[pid].down > 0.0:
				continue
			var at: Vector3 = players[pid].global_position
			var wet: bool = at.y < -0.35 and at.y > (-34.0 if deep_sea() else -3.0)
			if not seat_of(pid).is_empty():
				wet = false
			if not wet and (_srv[pid].fs != "fight" or lure_of(pid)[6] or _aboard(pid) == 1):
				continue
			var spot: Vector3 = at if wet else _srv[pid].spot
			if not deep_sea():
				spot.y = 0.0
			if here.distance_to(spot) > (45.0 if deep_sea() else 75.0):
				continue
			var d: float = here.distance_to(spot) - (100.0 if wet else 0.0)
			if d < closest:
				closest = d
				prey = pid
				goal = spot
				swimmer = wet
	var speed: float = 2.6
	var turn: float = speed * delta / _shark_at.y
	var far: float = _shark_ring
	if prey != 0:
		speed = ((3.4 if deep_sea() else 4.0) if swimmer else 2.4) + 0.4 * lap()
		var gap: float = wrapf(atan2(goal.x - _shark_mid.x, goal.z - _shark_mid.z) - _shark_at.x, -PI, PI)
		var most: float = speed * delta / _shark_at.y
		turn = clampf(gap, -most, most)
		far = Vector2(goal.x - _shark_mid.x, goal.z - _shark_mid.z).length()
	_shark_at.x = wrapf(_shark_at.x + turn, -PI, PI)
	_shark_at.y = clampf(move_toward(_shark_at.y, far, speed * delta), 17.0 if _shark_mid == Vector3.ZERO else 4.0, minf(world.brink - 6.0, 220.0))
	# In the deep sea it follows divers down.
	_shark_down = move_toward(_shark_down, minf(goal.y, 0.0) if swimmer and deep_sea() else 0.0, 2.4 * delta)
	if prey == 0 or _shark_pos().distance_to(goal) > 1.5:
		return
	_shark_rest = 24.0 * float(level_row()[2])
	var lost: int = 0
	if swimmer:
		var p: Dictionary = _srv[prey]
		lost = pack.srv_lose(prey, 0.3)
		_dirty = true
		_srv_hurt(prey, 30.0)
		_yank.rpc_id(prey, -Vector3(goal.x - _shark_mid.x, 0, goal.z - _shark_mid.z).normalized() * 11.0 + Vector3(0, 10, 0))
	else:
		wear.srv_harm_under(prey, 16.0)
	srv_cancel(prey)
	_chomped.rpc(prey, swimmer, lost)


# ------------------------------------------------------------------ host: boats and salvage

## Boats back at the dock, everyone ashore. One for a solo angler, two for a crew.
func _srv_launch() -> void:
	var data: Array = []
	for i in crew.fleet.size():
		data.append(_berth(i, int(crew.fleet[i])))
	_launch.rpc(data)


## Where each boat ties up: both sides of all four docks.
func _berth(slot: int, type: int) -> Array:
	var ship: bool = Ship.is_ship(type)
	# Ships lie off the end of the east dock, or the west one, where the water is deep enough.
	var angle: float = [0.0, PI * 0.5, PI, PI * 1.5][(slot / 2) % 4] if not ship else [PI * 0.5, PI * 1.5][(slot / 2) % 2]
	var side: float = 3.7 if slot % 2 == 0 else -3.7
	if ship:
		side = 4.9 if slot % 2 == 0 else -4.9
	var seats: Array = []
	seats.resize(int(Kit.BOATS[type][5]))
	seats.fill(0)
	return [Vector3(side, 0, 32.5 if ship else 19.5).rotated(Vector3.UP, angle), wrapf(angle + PI, -PI, PI), type, seats]


## The kind of boat someone is sitting in, or -1.
func _aboard(pid: int) -> int:
	var seat: Array = seat_of(pid)
	return int(boats[seat[0]].type) if not seat.is_empty() else -1


## An empty boat left far from home is back at its mooring by the time anyone looks for it.
func srv_tow(index: int) -> void:
	var data: Array = _fleet_now()
	data[index] = _berth(index, int(boats[index].type))
	_launch.rpc(data)
	_toast.rpc("%s drifted back to the dock" % Kit.BOATS[int(boats[index].type)][0], 0)


func _fleet_now() -> Array:
	var data: Array = []
	for b in boats:
		data.append([b.pos, b.yaw, b.type, b.seats.duplicate()])
	return data


# ------------------------------------------------------------------ host: stores

## Each day the market wants a different fish and pays a different rate.
func _srv_set_market() -> void:
	var pool: Array = [1, 2, 3, 4, 5, 6, 7]
	pool.append([15, 16, 17, 26][world.map_index])
	crew.wanted = pool[randi() % pool.size()]
	crew.rate = snappedf(randf_range(0.85, 1.3), 0.05)


## value is the store times 100, plus the place on its shelf. Checked here, since a client can send anything.
func _srv_shop(pid: int, value: int) -> void:
	if not players.has(pid) or value < 0 or near_store(players[pid].global_position, 4.0) != value / 100:
		return
	var goods: Array = Kit.store_row(value / 100)[4]
	if value % 100 >= goods.size() or goods[value % 100][0] == "sell":
		return
	var p: Dictionary = _srv[pid]
	var kind: String = goods[value % 100][0]
	var id: Variant = goods[value % 100][1]
	if ["rod", "lure", "hat", "pet", "tool"].has(kind) and owns(kind, id):
		# E again goes back to the plain one.
		p[kind] = 0 if int(p[kind]) == int(id) else int(id)
		_dirty = true
		_note.rpc_id(pid, "", "tick")
		return
	if owns(kind, id):
		_note.rpc_id(pid, "Already yours", "tick")
		return
	if kind == "up" and wilds.too_near(str(id), players[pid].global_position):
		_note.rpc_id(pid, "Only the far yards fit the last level", "tick")
		return
	if kind == "call":
		if not free_play():
			_note.rpc_id(pid, "Boss lures are for after week 3", "tick")
			return
		if int(crew.call) > 0:
			_note.rpc_id(pid, "One boss lure at a time. B throws it", "tick")
			return
	var cost: int = ware_price(kind, id, pid)
	if kind == "mend" and cost <= 0:
		_note.rpc_id(pid, "There's nothing to mend", "tick")
		return
	if int(crew.wallet) < cost:
		_note.rpc_id(pid, "Not enough coins. Sell some fish at the Fish Market", "tick")
		return
	var title: String = ""
	match kind:
		"rod":
			crew.rods.append(int(id))
			p.rod = int(id)
			title = Kit.RODS[id][0]
		"lure":
			crew.lures.append(int(id))
			p.lure = int(id)
			title = Kit.LURES[id][0]
		"hat":
			crew.hats.append(int(id))
			p.hat = int(id)
			title = Kit.HATS[id][0]
		"pet":
			crew.pets.append(int(id))
			p.pet = int(id)
			title = Kit.PETS[id][0]
		"tool":
			crew.tools.append(int(id))
			p.tool = int(id)
			title = Kit.TOOLS[id][0]
		"boat":
			crew.fleet.append(int(id))
			var data: Array = _fleet_now()
			data.append(_berth(crew.fleet.size() - 1, int(id)))
			_launch.rpc(data)
			title = Kit.BOATS[id][0]
		"call":
			crew.call = int(id)
			title = Kit.CALLS[int(id) - 1][0]
		"up":
			crew.up[id] = level(str(id)) + 1
			title = Kit.UPGRADES[id][0]
		"meal":
			if not pack.srv_supply(pid, "chowder"):
				return
		"kit":
			if not pack.srv_supply(pid, "kit"):
				return
		"pot":
			if int(p.pots) + _pot_owner.values().count(pid) >= MAX_POTS:
				_note.rpc_id(pid, "Four pots is plenty for one angler", "tick")
				return
			p.pots += 1
		"mend":
			wear.srv_mend_all(pid)
		"logs":
			if int(p.wood) >= MAX_WOOD:
				_note.rpc_id(pid, "Your arms are full", "tick")
				return
			p.wood = mini(int(p.wood) + 2, MAX_WOOD)
			_send_vitals()
	crew.wallet = int(crew.wallet) - cost
	_dirty = true
	_crew_dirty = true
	if title == "":
		_note.rpc_id(pid, "Thanks for stopping by", "buy")
	else:
		_bought.rpc(pid, title)


func _srv_sell(pid: int) -> void:
	var p: Dictionary = _srv[pid]
	if int(p.loose) <= 0:
		_note.rpc_id(pid, "Your bag is empty" if p.items.is_empty() else "You've tied on everything you have", "tick")
		return
	var pay: int = pack.srv_sell_all(pid)
	crew.wallet = int(crew.wallet) + pay
	if playing():
		_srv_job("sell", pay, true)
	_dirty = true
	_crew_dirty = true
	_note.rpc_id(pid, "Sold!  +%d coins" % pay, "bank")
	_gesture.rpc(pid, "buy")


# ------------------------------------------------------------------ host: crab pots

## Drops a pot in the nearest water.
func _srv_drop_pot(pid: int) -> void:
	var p: Dictionary = _srv[pid]
	if phase != "day" or not players.has(pid) or _held_bait(pid) != 0:
		return
	if int(p.pots) < 1:
		_note.rpc_id(pid, "No crab pots. The Outfitter sells them", "tick")
		return
	var at: Vector3 = players[pid].global_position
	for reach: float in [2.2, 3.2]:
		for i in 16:
			var q: Vector3 = Vector3(at.x + sin(TAU * i / 16.0) * reach, 0, at.z + cos(TAU * i / 16.0) * reach)
			if not world.is_water(q) or near_pot(q) != 0:
				continue
			p.pots -= 1
			pots[_next_pot] = [q, 0]
			_pot_owner[_next_pot] = pid
			_pot_t[_next_pot] = randf_range(24.0, 38.0)
			_next_pot += 1
			_dirty = true
			_set_pots.rpc(pots)
			_note.rpc_id(pid, "Pot's down. Give it time", "splash")
			return
	_note.rpc_id(pid, "Too far from open water, or too close to another pot", "tick")


## Deep water fills pots faster.
func _srv_pots(delta: float) -> void:
	var changed: bool = false
	for id: int in pots:
		_pot_t[id] -= delta
		if _pot_t[id] <= 0.0:
			_pot_t[id] = randf_range(24.0, 38.0) * (0.55 if world.area_kind(pots[id][0]) == 3 else 1.0)
			if int(pots[id][1]) < 5:
				pots[id][1] = int(pots[id][1]) + 1
				changed = true
	if changed:
		_set_pots.rpc(pots)


## E takes the crabs. On an empty pot it takes the pot.
func _srv_empty_pot(pid: int, id: int) -> void:
	var p: Dictionary = _srv[pid]
	var count: int = pots[id][1]
	if count == 0:
		pots.erase(id)
		_pot_t.erase(id)
		_pot_owner.erase(id)
		p.pots += 1
		_note.rpc_id(pid, "Pot back aboard", "plop")
	else:
		var worth: int = 0
		for i in count:
			var one: int = randi_range(5, 9)
			if pack.srv_add(pid, Kit.CRAB, one, 0.3):
				worth += one
		pots[id][1] = 0
		_note.rpc_id(pid, "%d crab%s!  +%d in your bag" % [count, "" if count == 1 else "s", worth], "catch")
		if count >= 5:
			_earn.rpc_id(pid, "pots")
	_dirty = true
	_set_pots.rpc(pots)


## At the end of the day every pot goes back to whoever dropped it.
func _srv_haul_pots() -> void:
	if pots.is_empty():
		return
	for id: int in _pot_owner:
		if _srv.has(_pot_owner[id]):
			_srv[_pot_owner[id]].pots += 1
	pots = {}
	_pot_t.clear()
	_pot_owner.clear()
	_set_pots.rpc(pots)


# ------------------------------------------------------------------ host: surprises

func _srv_events(delta: float) -> void:
	if phase != "day":
		return
	if _event_kind != "":
		_event_left -= delta
		if _event_left <= 0.0:
			_srv_end_event()
		return
	_event_t -= delta
	if _event_t > 0.0 or time_left < 50.0:
		return
	_event_t = randf_range(80.0, 120.0)
	var choices: Array = Kit.EVENTS.keys()
	choices.erase(_event_last)
	_event_kind = choices[randi() % choices.size()]
	_event_last = _event_kind
	_event_left = Kit.EVENTS[_event_kind][2]
	_event_value = snappedf(randf_range(2.6, 4.6), 0.1) if _event_kind == "contest" else 0.0
	if _event_kind == "stars" or _event_kind == "fishrain":
		_srv_scatter()
	_event.rpc(_event_kind, _event_left, _event_value)


## Drops stars or fish around the home island and its docks.
func _srv_scatter() -> void:
	for i in 7 + 2 * _srv.size():
		var a: float = randf() * TAU
		var r: float = randf_range(3.4, 6.6)
		if randf() < 0.4:
			a = randi_range(0, 3) * PI * 0.5
			r = randf_range(13.0, 23.5)
		var at: Vector3 = Vector3(sin(a) * r, 1.0, cos(a) * r)
		at.y = world.floor_at(at)
		loot[_next_loot] = [3, at] if _event_kind == "stars" else [4, at, randi_range(1, 6)]
		_event_loot.append(_next_loot)
		_next_loot += 1
	_set_loot.rpc(loot)


func _srv_end_event() -> void:
	if _event_kind == "":
		return
	_event_kind = ""
	for lid in _event_loot:
		loot.erase(lid)
	if not _event_loot.is_empty():
		_event_loot.clear()
		_set_loot.rpc(loot)
	_event.rpc("", 0.0, 0.0)


## Hermit crabs turn up a few coins every so often.
func _srv_crabs(delta: float) -> void:
	_crab_t -= delta
	if _crab_t > 0.0:
		return
	_crab_t = 40.0
	for pid: int in _srv:
		if int(_srv[pid].pet) == 2 and _srv[pid].down <= 0.0:
			var found: int = randi_range(3, 8)
			crew.wallet = int(crew.wallet) + found
			_crew_dirty = true
			_note.rpc_id(pid, "Your crab found %d coins" % found, "tick")


# ------------------------------------------------------------------ host: the secret vault

## The first hole dug each day turns up a scrap of map. Crates sometimes hide one too.
func _srv_find_scrap(kind: int) -> void:
	if deep_sea() or crew.pig_done or int(crew.scraps) >= 3 or not [0, 2].has(kind):
		return
	if kind == 2:
		if _scrap_day == int(crew.day):
			return
		_scrap_day = crew.day
	elif randf() > 0.12:
		return
	crew.scraps = int(crew.scraps) + 1
	_crew_dirty = true
	_scrap.rpc(int(crew.scraps))


## The day's clock stops while the crew is away.
func _srv_open_vault() -> void:
	_held_time = time_left
	_baits.clear()
	_marks.clear()
	_send_baits()
	for pid: int in _srv:
		srv_cancel(pid)
		_srv_unseat(pid)
		var p: Dictionary = _srv[pid]
		p.fuse = 0.0
		p.gull = false
		p.down = 0.0
		p.hp = 100.0
	crew.pig_max = 5 + 2 * _srv.size() + (2 if int(crew.diff) == 2 else 0)
	crew.pig = crew.pig_max
	crew.rage = false
	_pig_t = 5.0
	_pig_leap = true
	_vault_out = 0.0
	_flush()
	_send_vitals()
	_set_phase.rpc("vault", VAULT_TIME)


func _srv_vault(delta: float) -> void:
	_srv_land_marks()
	_second_t -= delta
	if _second_t <= 0.0:
		_second_t = 1.0
		_set_time.rpc(time_left)
	if _vault_out > 0.0:
		_vault_out -= delta
		if _vault_out <= 0.0:
			_srv_leave_vault()
		return
	var standing: int = 0
	for pid: int in _srv:
		var p: Dictionary = _srv[pid]
		if p.down > 0.0:
			p.down = maxf(p.down - delta, 0.0)
			if p.down <= 0.0:
				p.hp = 45.0
				standing += 1
		elif p.hp <= 0.0:
			srv_cancel(pid)
			p.hp = 0.0
			p.down = 9.0
			_fell.rpc(pid)
		else:
			standing += 1
	if standing == 0 or time_left <= 0.0:
		# He keeps a scrap of the map, so the crew has to dig up one more.
		crew.scraps = 2
		_crew_dirty = true
		_vault_out = 4.0
		_pig_escapes.rpc()
		return
	_pig_t -= delta
	if _pig_t <= 0.0:
		var pace: float = 0.65 if crew.rage else 1.0
		if _pig_leap:
			_pig_t = 5.0 * pace
			_pig_jump.rpc()
		else:
			_pig_t = 5.5 * pace
			for i in 3 if crew.rage else 2:
				_srv_drop_coin()
		_pig_leap = not _pig_leap


func _srv_drop_coin() -> void:
	var ids: Array = players.keys()
	if ids.is_empty():
		return
	var at: Vector3 = players[ids[randi() % ids.size()]].global_position + Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0))
	at.y = World.Piggy.FLOOR_Y
	_marks.append({"pos": at, "at": _clock + 2.3, "type": 3})
	_mark.rpc(at, 2.3, 3)


func _srv_crack_pig(pid: int) -> void:
	if _vault_out > 0.0 or int(crew.pig) <= 0:
		return
	crew.pig = int(crew.pig) - 1
	crew.wallet = int(crew.wallet) + PIG_COINS
	crew.rage = int(crew.pig) * 2 <= int(crew.pig_max)
	if int(crew.pig) <= 0:
		crew.wallet = int(crew.wallet) + JACKPOT
		crew.pig_done = true
		_marks.clear()
		_vault_out = 11.0
		for other: int in _srv:
			srv_cancel(other)
	_flush()
	_pig_hit.rpc(pid, int(crew.pig), 1.0 - float(crew.pig) / float(crew.pig_max))


func _srv_leave_vault() -> void:
	_marks.clear()
	crew.rage = false
	for pid: int in _srv:
		srv_cancel(pid)
		_srv[pid].down = 0.0
		_srv[pid].hp = maxf(_srv[pid].hp, 60.0)
	_flush()
	_send_vitals()
	_set_phase.rpc("day", _held_time)


## Give the shrine one fish and it gives something back.
func _srv_offer(pid: int) -> void:
	var p: Dictionary = _srv[pid]
	if _offerings >= 2:
		_note.rpc_id(pid, "The stones are quiet until tomorrow", "tick")
		return
	if pack.srv_pull(pid) == 0:
		_note.rpc_id(pid, "The stones want a fish", "tick")
		return
	_offerings += 1
	dream.srv_whisper()
	_dirty = true
	match randi() % 3:
		0:
			_luck_until = _clock + 60.0
			_blessing.rpc("Blessing of luck: rarer fish for a minute")
		1:
			_shark_rest = 75.0
			_gull_t = 75.0
			_blessing.rpc("Blessing of peace: no shark or gulls for a while")
		_:
			for other: int in _srv:
				if _srv[other].down <= 0.0:
					_srv[other].food = minf(_srv[other].food + 40.0, 100.0)
					_srv[other].warm = minf(_srv[other].warm + 40.0, 100.0)
					_srv[other].hp = minf(_srv[other].hp + 40.0, 100.0)
			_send_vitals()
			_blessing.rpc("Blessing of life: the whole crew feels better")


func _srv_board(pid: int) -> bool:
	var i: int = near_boat(players[pid].global_position)
	if i < 0:
		return false
	srv_cancel(pid)
	# Everybody walks aboard a ship. Whoever wants to steer goes to the wheel.
	var place: int = boats[i].seats.find(0, 1) if Ship.is_ship(int(boats[i].type)) else -1
	boats[i].seats[place if place > 0 else boats[i].seats.find(0)] = pid
	_send_seats()
	return true


## E aboard a ship: take the wheel, leave it, or climb over the side. Returns false on anything smaller.
func _srv_ship_use(pid: int) -> bool:
	var seat: Array = seat_of(pid)
	if seat.is_empty() or not Ship.is_ship(int(boats[seat[0]].type)):
		return false
	var seats: Array = boats[seat[0]].seats
	var at: Vector3 = players[pid].deck_pos
	if int(seat[1]) == 0:
		var place: int = seats.find(0, 1)
		if place > 0:
			seats[0] = 0
			seats[place] = pid
			_send_seats()
		return true
	if rests.has(pid):
		_srv_rise(pid)
		return true
	if wilds.srv_patch(pid, int(seat[0]), at):
		return true
	var what: Array = Ship.action(at, rests.values())
	if what.is_empty():
		return true
	if what[0] == "wheel":
		if int(seats[0]) != 0:
			_note.rpc_id(pid, "%s is steering" % who(int(seats[0])), "tick")
			return true
		srv_cancel(pid)
		seats[seat[1]] = 0
		seats[0] = pid
		_send_seats()
		return true
	match what[0]:
		"net":
			wilds.srv_net(pid, int(seat[0]))
		"sit", "sleep", "gun":
			if p_busy(pid) and what[0] != "sit":
				srv_cancel(pid)
			rests[pid] = what[1]
			_set_rests.rpc(rests)
		"music":
			_set_music.rpc(not gramophone)
		"radio":
			_radio.rpc_id(pid)
		"rail":
			srv_cancel(pid)
			_srv_unseat(pid)
	return true


func p_busy(pid: int) -> bool:
	return _srv[pid].fs != "idle"


func _srv_rise(pid: int) -> void:
	if rests.erase(pid):
		_set_rests.rpc(rests)


## Sleep mends you, company cheers you up, and a whole crew asleep wakes up to a new day.
func _srv_rest(delta: float) -> void:
	_cheer_t = maxf(_cheer_t - delta, 0.0)
	var asleep: int = 0
	var up: int = 0
	var sitting: int = 0
	for pid: int in rests:
		sitting += int(Ship.SPOTS[int(rests[pid])][0] == "sit")
	for pid: int in _srv:
		if _srv[pid].down > 0.0:
			continue
		if not rests.has(pid):
			up += 1
			continue
		var p: Dictionary = _srv[pid]
		if Ship.SPOTS[int(rests[pid])][0] == "sleep":
			asleep += 1
			p.hp = minf(p.hp + 5.0 * (1 + level("beds")) * delta, 100.0)
		elif Ship.SPOTS[int(rests[pid])][0] == "sit":
			p.hp = minf(p.hp + (2.5 if sitting > 1 else 1.0) * (1 + level("beds")) * delta, 100.0)
	if asleep == 0 or up > 0 or not free_play() or phase != "day" or asleep < _srv.size():
		_sleep_t = 0.0
		return
	var before: float = _sleep_t
	_sleep_t += delta
	if before == 0.0:
		_doze.rpc()
	if _sleep_t < 3.2:
		return
	_sleep_t = 0.0
	for pid: int in _srv:
		_srv[pid].hp = 100.0
		_srv[pid].warm = 100.0
		_srv[pid].food = maxf(_srv[pid].food - 12.0, 25.0)
	rests.clear()
	_set_rests.rpc(rests)
	_send_vitals()
	_srv_roll_day()


## Mugs up. Everyone sitting down gets the good of it.
func _srv_cheers(pid: int) -> void:
	if not rests.has(pid) or Ship.SPOTS[int(rests[pid])][0] != "sit" or _cheer_t > 0.0:
		return
	_cheer_t = 12.0
	var round_of: Array = []
	for other: int in rests:
		if Ship.SPOTS[int(rests[other])][0] == "sit" and _srv.has(other):
			round_of.append(other)
	for other: int in round_of:
		_srv[other].warm = minf(_srv[other].warm + 12.0, 100.0)
		_srv[other].hp = minf(_srv[other].hp + 4.0 * round_of.size(), 100.0)
		_gesture.rpc(other, "eat")
		_note.rpc_id(other, "Cheers!" if round_of.size() > 1 else "Here's to the fish", "bank")
	_send_vitals()


func _srv_unseat(pid: int) -> void:
	var seat: Array = seat_of(pid)
	if seat.is_empty():
		return
	boats[seat[0]].seats[seat[1]] = 0
	_srv_rise(pid)
	_send_seats()


func _send_seats() -> void:
	var data: Array = []
	for b in boats:
		data.append(b.seats.duplicate())
	_set_seats.rpc(data)


func _srv_stock_isles() -> void:
	loot = {}
	for isle in world.isles:
		var kind: int = isle.kind
		if not [1, 2, 6].has(kind):
			continue
		var count: int = 3 + _srv.size()
		for i in count:
			var a: float = TAU * i / count + randf_range(-0.2, 0.2) + (1.2 if kind == 1 else 0.0)
			var r: float = {1: 5.0, 2: 3.4, 6: 4.6}[kind]
			var at: Vector3 = isle.pos + Vector3(sin(a) * r, 0, cos(a) * r)
			at.y = world.height(at.x, at.z)
			loot[_next_loot] = [{1: 0, 2: 1, 6: 2}[kind], at]
			_next_loot += 1
	voyage.srv_stock(loot)
	_set_loot.rpc(loot)


func _srv_take(pid: int, lid: int) -> void:
	var piece: Array = loot[lid]
	var kind: int = piece[0]
	loot.erase(lid)
	_gesture.rpc(pid, "eat" if kind == 1 else "reach")
	_srv_find_scrap(kind)
	_set_loot.rpc(loot)
	if kind == cooler.DROPPED:
		cooler.srv_pick_up(pid, piece)
		return
	if kind >= 5:
		voyage.srv_found(pid, piece)
		return
	if kind == 0:
		var pay: int = randi_range(10, 20) + 4 * lap()
		crew.wallet = int(crew.wallet) + pay
		_crew_dirty = true
		_srv_job("salvage", 1)
		_note.rpc_id(pid, "Salvage!  +%d coins" % pay, "buy")
	elif kind == 3:
		var shine: int = randi_range(14, 24)
		crew.wallet = int(crew.wallet) + shine
		_crew_dirty = true
		_note.rpc_id(pid, "Still warm!  +%d coins" % shine, "free")
	elif kind == 4:
		var worth: int = Kit.FISH[int(piece[2])][1]
		if not pack.srv_add(pid, int(piece[2]), worth, float(Kit.FISH[int(piece[2])][9])):
			return
		_note.rpc_id(pid, "%s  +%d in your bag" % [Kit.FISH[int(piece[2])][0], worth], "catch")
	elif kind == 2:
		_srv_job("dig", 1)
		var luck: float = randf()
		var found: int = 1 if luck < 0.2 else (randi_range(60, 90) if luck > 0.9 else randi_range(14, 32))
		crew.wallet = int(crew.wallet) + found
		_crew_dirty = true
		if found == 1:
			_note.rpc_id(pid, "Just an old boot with a coin in it", "plop")
		else:
			_note.rpc_id(pid, "%s  +%d coins" % ["JACKPOT!" if found >= 60 else "Buried treasure!", found], "win" if found >= 60 else "buy")
	else:
		var p: Dictionary = _srv[pid]
		p.food = minf(p.food + 25.0, 100.0)
		p.hp = minf(p.hp + 6.0, 100.0)
		_send_vitals()
		_note.rpc_id(pid, "Fresh berries. That's better", "bank")


# ------------------------------------------------------------------ host: staying alive

## A night's sleep: warm and dry, a bit healthier, no less hungry.
func _srv_make_camp() -> void:
	for pid: int in _srv:
		var p: Dictionary = _srv[pid]
		p.warm = 100.0
		p.hp = minf(maxf(p.hp, 40.0) + 30.0, 100.0)
		p.food = maxf(p.food, 45.0)
		p.down = 0.0
		p.wood = 0
	fire = 70.0
	wood = {}
	_wood_t = 0.0
	for i in 2 + _srv.size():
		_srv_drop_wood()
	for i in 3:
		_srv_drop_wood(true)
	_srv_stock_isles()
	_set_wood.rpc(wood)
	_send_vitals()


func _srv_wood(delta: float) -> void:
	_wood_t -= delta
	if _wood_t > 0.0:
		return
	_wood_t = 20.0
	if wood.size() < 6 + _srv.size():
		_srv_drop_wood(randf() < 0.3)
		_set_wood.rpc(wood)


func _srv_drop_wood(at_wreck: bool = false) -> void:
	var mid: Vector3 = Vector3.ZERO
	if at_wreck:
		for isle in world.isles:
			if int(isle.kind) == 1:
				mid = isle.pos
	for attempt in 12:
		var a: float = randf() * TAU
		var r: float = randf_range(6.2, 7.0) if at_wreck else randf_range(12.4, 13.6)
		var at: Vector3 = mid + Vector3(sin(a) * r, 0, cos(a) * r)
		if world.on_dock(at):
			continue
		at.y = world.height(at.x, at.z)
		wood[_next_wood] = at
		_next_wood += 1
		return


## Hunger, cold and health. Returns false if the run just ended.
func _srv_visit(place: Variant) -> void:
	if not _visited.has(place):
		_visited[place] = true
		_srv_job("visit", _visited.size(), true)


func _srv_survive(delta: float) -> bool:
	var harsh: float = float(level_row()[5]) * (1.0 + (0.0 if free_play() else 0.15 * lap()))
	var land: Dictionary = Kit.MAPS[world.map_index]
	var day: int = kind_of_day()
	fire = maxf(fire - (1.25 if day == 3 else 0.75) * CALM * pow(0.75, level("pit")) * delta, 0.0)
	var awake: int = 0
	for pid: int in _srv:
		if _srv[pid].down <= 0.0:
			awake += 1
	for pid: int in _srv.keys():
		if not players.has(pid):
			continue
		var p: Dictionary = _srv[pid]
		if p.down > 0.0:
			# With nobody left to help, there's no point waiting.
			p.down -= delta * (1.0 if awake > 0 else 6.0)
			if p.down <= 0.0 and not _srv_black_out(pid):
				return false
			continue
		var at: Vector3 = players[pid].global_position
		p.food = maxf(p.food - HUNGER * harsh * CALM * float(land.hunger) * pow(0.8, level("lunch")) * delta, 0.0)
		var place: Variant = world.area_at(at)
		if place == 0 and world.deep:
			var wild: Dictionary = world.ocean.isle_at(at)
			if not wild.is_empty():
				place = wild.key
		if place is Vector2i or int(place) > 0:
			_srv_visit(place)
		if world.deep and world.ocean.in_lava(at) and _held_bait(pid) == 0:
			_srv_burn(pid, at)
			continue
		if world.in_spring(at):
			p.hp = minf(p.hp + 4.0 * delta, 100.0)
		if cozy(at) or _aboard(pid) == 3 or _aboard(pid) == 5:
			p.warm = minf(p.warm + 9.0 * delta, 100.0)
		else:
			var chill: float = maxf(float(Kit.CHILL[day - 1]) + float(land.chill), 0.1)
			chill += weather.cold() * (0.0 if players[pid].on_ship and Ship.indoors(players[pid].deck_pos) else 1.0)
			if at.y < -0.35 and seat_of(pid).is_empty():
				chill += 1.1 if deep_sea() else 3.0
			chill *= tools.srv_chill(pid)
			p.warm = maxf(p.warm - chill * CALM * harsh * pow(0.75, level("coat")) * delta, 0.0)
		var change: float = voyage.srv_breathe(pid, p, at, delta)
		if p.food <= 0.0:
			change -= 2.0 * harsh
		if p.warm <= 0.0:
			change -= 3.0 * harsh
		if p.food > 30.0 and p.warm > 30.0:
			change += 1.5
		p.hp = minf(p.hp + change * delta, 100.0)
		if p.hp <= 0.0:
			_srv_fall(pid)
	return true


func _srv_hurt(pid: int, amount: float) -> void:
	if (playing() or phase == "vault" or phase == "dream") and _srv[pid].down <= 0.0:
		_srv[pid].hp -= amount * float(level_row()[5])


## Lava. There's no saving anybody from that, so it's straight back to camp without the bag.
func _srv_burn(pid: int, at: Vector3) -> void:
	srv_cancel(pid)
	_srv[pid].hp = 0.0
	_srv[pid].help = 0
	_srv[pid].gull = false
	# Long enough to watch, whoever's left: time runs faster once the whole crew is down.
	_srv[pid].down = 12.0
	for other: int in _srv:
		if _srv[other].down <= 0.0:
			_srv[pid].down = 2.0
	_send_vitals()
	_burnt.rpc(pid, at)


func _srv_fall(pid: int) -> void:
	var p: Dictionary = _srv[pid]
	if _held_bait(pid) != 0:
		p.hp = 1.0  # the sky decides this one
		return
	srv_cancel(pid)
	p.hp = 0.0
	p.help = 0
	p.gull = false
	p.down = RESCUE_TIME if _srv.size() > 1 else 3.5
	_send_vitals()
	_fell.rpc(pid)


## Nobody came. Costs the bag and a lantern. Returns false if that was the last one.
func _srv_black_out(pid: int) -> bool:
	var p: Dictionary = _srv[pid]
	p.down = 0.0
	pack.srv_clear(pid)
	p.hp = 60.0
	p.air = 100.0
	p.food = maxf(p.food, 50.0)
	p.warm = 70.0
	if not free_play():
		crew.lanterns = int(crew.lanterns) - 1
	_dirty = true
	if int(crew.lanterns) <= 0:
		_srv_clear_lake()
		_flush()
		_send_vitals()
		_set_phase.rpc("lost", 0.0)
		return false
	_srv_unseat(pid)
	if free_play() and phase == "day":
		_srv_fetch_boats(pid)
	_flush()
	_send_vitals()
	var spot: Vector3 = world.fire_pos() * 0.72
	_woke.rpc(pid, Vector3(spot.x, 1.4, spot.z), false)
	return true


## E does whatever is closest at hand: revive, grab a prize, pick up wood, feed the fire.
func _srv_use(pid: int) -> void:
	if not players.has(pid) or _held_bait(pid) != 0:
		return
	if phase == "lobby":
		if _srv_ship_use(pid):
			pass
		elif seat_of(pid).is_empty():
			_srv_board(pid)
		else:
			_srv_unseat(pid)
		return
	if not playing():
		return
	var p: Dictionary = _srv[pid]
	var at: Vector3 = players[pid].global_position
	var friend: int = 0
	for other: int in _srv:
		if other != pid and _srv[other].down > 0.0 and players.has(other) and players[other].global_position.distance_to(at) < 3.0:
			friend = other
	if friend != 0:
		_srv[friend].help += 1
		if int(_srv[friend].help) >= 5:
			_srv[friend].down = 0.0
			_srv[friend].hp = 45.0
			_srv[friend].air = maxf(_srv[friend].air, 50.0)
			_srv[friend].food = maxf(_srv[friend].food, 30.0)
			_srv[friend].warm = maxf(_srv[friend].warm, 40.0)
			p.rescues += 1
			_dirty = true
			_send_vitals()
			_woke.rpc(friend, Vector3.ZERO, true)
		return
	if voyage.srv_use(pid, at) or wilds.srv_use(pid, at):
		return
	if _srv_grab(pid):
		return
	var pot: int = near_pot(at)
	if pot != 0:
		_srv_empty_pot(pid, pot)
		return
	if not seat_of(pid).is_empty():
		if not _srv_ship_use(pid):
			srv_cancel(pid)
			_srv_unseat(pid)
		return
	if world.near_shrine(at):
		_srv_offer(pid)
		return
	if world.near_chest(at) and phase == "day" and int(crew.scraps) >= 3 and not crew.pig_done:
		_srv_open_vault()
		return
	var lid: int = near_loot(at)
	if lid != 0:
		_srv_take(pid, lid)
		return
	var wid: int = near_wood(at)
	if wid != 0:
		if int(p.wood) >= MAX_WOOD:
			_note.rpc_id(pid, "Your arms are full. Feed the fire", "tick")
			return
		wood.erase(wid)
		p.wood += 1
		_gesture.rpc(pid, "reach")
		_set_wood.rpc(wood)
		_send_vitals()
		_note.rpc_id(pid, "", "plop")
	elif near_fire(at) and int(p.wood) > 0:
		p.wood -= 1
		fire = minf(fire + WOOD_BURN, 100.0)
		_gesture.rpc(pid, "reach")
		_srv_job("fuel", 1)
		_send_vitals()
		_note.rpc_id(pid, "The fire roars up", "fire")
	else:
		_srv_board(pid)


## Trades one fish from the bag for a hot meal.
func _srv_cook(pid: int, item_id: int = 0) -> void:
	if not playing() or not players.has(pid):
		return
	var at: Vector3 = players[pid].global_position
	if not near_fire(at) and not world.near_brazier(at) and not by_stove(at):
		return
	var p: Dictionary = _srv[pid]
	if not cozy(at):
		_note.rpc_id(pid, "The fire is out. Bring driftwood from the beach", "tick")
		return
	if p.items.is_empty():
		_note.rpc_id(pid, "Nothing in your bag to cook", "tick")
		return
	if p.food > 95.0:
		_note.rpc_id(pid, "You're full", "tick")
		return
	var cost: int = pack.srv_pull(pid, item_id)
	if cost == 0:
		_note.rpc_id(pid, "Nothing in your bag to cook", "tick")
		return
	p.food = minf(p.food + minf(30.0 + cost * 0.6, 65.0), 100.0)
	p.hp = minf(p.hp + 10.0, 100.0)
	_dirty = true
	_srv_job("cook", 1)
	_gesture.rpc(pid, "eat")
	_send_vitals()
	_note.rpc_id(pid, "Hot fish supper!  -%d from your bag" % cost, "fire")


func _send_vitals() -> void:
	var data: Dictionary = {}
	for pid: int in _srv:
		var p: Dictionary = _srv[pid]
		data[pid] = [p.food, p.warm, p.hp, p.down, p.wood, p.air]
	_set_vitals.rpc(data, fire)


func _check_ready() -> void:
	var count: int = 0
	for pid: int in _srv:
		if _srv[pid].ready:
			count += 1
	crew.ready = count
	_crew_dirty = true
	if phase == "shop" and count >= _srv.size():
		_srv_begin_day()


func _flush() -> void:
	_dirty = false
	_crew_dirty = false
	var data: Dictionary = {}
	for pid: int in _srv:
		var p: Dictionary = _srv[pid]
		data[pid] = [p.name, p.color, p.score, p.bag, p.bag_n, p.rescues, p.caught, p.rod, p.lure, p.wanted, p.hat, p.pet, p.pots, p.tool, p.look]
	_set_crew.rpc(crew)
	_set_roster.rpc(data)
	pack.srv_send()
	if phase == "shop":
		_srv_save()


func _tell(pid: int, kind: String, value: int = 0) -> void:
	if _srv.has(pid):
		_fish_event.rpc_id(pid, kind, value)


# ------------------------------------------------------------------ host: fishing

func _srv_fishing() -> void:
	for pid: int in _srv.keys():
		if not players.has(pid):
			continue
		var p: Dictionary = _srv[pid]
		if p.fs == "waiting" and _clock >= p.at:
			p.fs = "bite"
			p.at = _clock + (2.7 if int(p.pet) == 1 else 1.9)
			p.fish = _pick_fish(p.rare, world.area_kind(p.spot))
			_set_line.rpc(pid, Player.LINE_BITE, p.spot, 0)
			_tell(pid, "bite")
		elif p.fs == "bite" and _clock >= p.at:
			p.fs = "idle"
			_set_line.rpc(pid, Player.LINE_NONE, Vector3.ZERO, 0)
			_tell(pid, "missed")
		elif p.fs == "idle" and p.line_off > 0.0 and _clock >= p.line_off:
			p.line_off = 0.0
			_set_line.rpc(pid, Player.LINE_NONE, Vector3.ZERO, 0)
		if p.fuse > 0.0 and _clock >= p.fuse:
			p.fuse = 0.0
			# The fish goes with its own bang, and takes half of everything loose.
			for item: Array in p.items.duplicate():
				if int(item[1]) == Kit.FUSEFISH:
					pack.srv_pull(pid, int(item[0]))
			var lost: int = pack.srv_lose(pid, 0.5)
			_dirty = true
			_srv_hurt(pid, 15.0)
			wear.srv_harm_under(pid, 25.0)
			_srv_unseat(pid)
			_boom.rpc(pid, lost)


## One fish is in the cooler. Whoever threw it may have left since.
func _srv_bank(pid: int, amount: int, kind: int) -> void:
	var before: int = crew.banked
	if _srv.has(pid):
		_srv[pid].score += amount
	_srv_job("haul", amount)
	crew.banked = before + amount
	if free_play():
		# With no quota to fill, the cooler just pays.
		crew.wallet = int(crew.wallet) + amount
		_crew_dirty = true
	_dirty = true
	_banked.rpc(pid, amount, kind)
	if phase == "day" and before < int(crew.quota) and before + amount >= int(crew.quota):
		_quota_met.rpc()


## How likely each kind is to bite, as shares of the total.
func odds(rare: float, area: int) -> Array[float]:
	var weights: Array[float] = []
	for row: Array in Kit.FISH:
		var w: float = maxf(lerpf(row[6], row[7], rare), 0.0)
		if int(row[10]) != 0 and int(row[10]) != kind_of_day():
			w = 0.0
		if int(row[11]) >= 0 and int(row[11]) != world.map_index:
			w = 0.0
		if int(row[12]) != 0 and int(row[12]) != area:
			w = 0.0
		weights.append(w)
	return weights


func _pick_fish(rare: float, area: int) -> int:
	var weights: Array[float] = odds(rare, area)
	var total: float = 0.0
	for w: float in weights:
		total += w
	var roll: float = randf() * total
	for i in weights.size():
		roll -= weights[i]
		if roll <= 0.0 and weights[i] > 0.0:
			return i
	return 1


## 0 for the everyday fish near shore, up to 1.35 for the best water with the best gear.
func rare_at(pid: int, spot: Vector3) -> float:
	var rare: float = clampf((Vector2(spot.x, spot.z).length() - 18.0) / 24.0, 0.0, 1.0) * 0.6 + float(lure_of(pid)[4])
	if hosting() and _clock < _luck_until:
		rare += 0.3
	if _aboard(pid) == 3 or _aboard(pid) == 5:
		rare += 0.15
	if world.bubbling().is_finite() and Vector2(spot.x - world.bubbling().x, spot.z - world.bubbling().z).length() < 4.0:
		rare += 0.35
	if world.area_kind(spot) == 3:
		rare += 0.35
	# Rough water brings up things that don't come up otherwise.
	return minf(rare + 0.12 * world.rough, 1.35)


func _srv_cast(pid: int, spot: Vector3) -> void:
	if not _srv.has(pid) or not players.has(pid) or not spot.is_finite():
		return
	var p: Dictionary = _srv[pid]
	spot.y = 0.0
	var reach: float = players[pid].global_position.distance_to(spot)
	var allowed: bool = playing() or phase == "lobby"
	if not allowed or p.down > 0.0 or p.fs != "idle" or _held_bait(pid) != 0 or reach > 28.0 + float(rod_of(pid)[3]) or not world.is_water(spot):
		_tell(pid, "idle")
		return
	var wait: float = randf_range(3.0, 7.0)
	wait *= float(lure_of(pid)[3]) * tools.srv_bait(pid)
	p.bubbly = _spot_on and Vector2(spot.x - _spot.x, spot.z - _spot.z).length() < 4.0
	if p.bubbly:
		wait *= 0.45
	if kind_of_day() == 3:
		wait *= 0.6
	if _event_kind == "frenzy":
		wait *= 0.35
	p.fs = "waiting"
	p.line_off = 0.0
	p.spot = spot
	p.at = _clock + wait
	p.rare = rare_at(pid, spot)
	_set_line.rpc(pid, Player.LINE_WAIT, spot, 0)
	_tell(pid, "waiting")


func _srv_hook(pid: int) -> void:
	var p: Dictionary = _srv[pid]
	if p.fs == "bite":
		p.fs = "fight"
		p.at = _clock
		_set_line.rpc(pid, Player.LINE_FIGHT, p.spot, 0)
		_tell(pid, "fight", p.fish)
	elif p.fs == "waiting":
		srv_cancel(pid)


func _srv_hook_boss(pid: int) -> void:
	var p: Dictionary = _srv[pid]
	if not players.has(pid) or not boss_in_reach(players[pid].global_position) or p.fs != "idle" or _held_bait(pid) != 0:
		return
	if phase == "boss" and int(crew.boss) <= 0:
		return
	p.fs = "fight"
	p.fish = Kit.BOSS_FISH
	p.at = _clock
	p.line_off = 0.0
	_set_line.rpc(pid, Player.LINE_BOSS, Vector3.ZERO, 0)
	_tell(pid, "fight", Kit.BOSS_FISH)


func _srv_result(pid: int, won: bool) -> void:
	var p: Dictionary = _srv[pid]
	if p.fs != "fight":
		return
	var good: bool = won and _clock - p.at > 0.7
	var fish: int = p.fish
	if fish == Kit.BOSS_FISH:
		srv_cancel(pid)
		if phase == "vault":
			if good:
				_srv_crack_pig(pid)
			return
		if phase == "day":
			# Beaten back for now: coins, and less of it to face at the end of the week.
			if good and foe() > 0:
				crew.sunk = _undertow_turn()
				crew.weak = mini(int(crew.weak) + 1, 4)
				crew.wallet = int(crew.wallet) + 60
				_crew_dirty = true
				_beaten_back.rpc(pid, int(crew.weak))
			return
		if phase != "boss":
			return
		if good:
			crew.boss = maxi(int(crew.boss) - 1, 0)
			if not crew.rage and int(crew.boss) > 0 and int(crew.boss) * 2 <= int(crew.boss_max):
				crew.rage = true
				_mark_t = 2.5
				_enraged.rpc()
			_crew_dirty = true
			_boss_hit.rpc(pid, int(crew.boss))
			if int(crew.boss) <= 0:
				_srv_finish_day()
		elif randf() < 0.4 and _held_bait(pid) == 0:
			if foe() > 0:
				# The Undertow drags you in. The heron flings you away.
				var tug: Vector3 = undertow_spot() - players[pid].global_position if undertow_week() else players[pid].global_position - beak_at
				tug.y = 0.0
				_srv_unseat(pid)
				_srv_hurt(pid, 12.0)
				_yank.rpc_id(pid, tug.normalized() * 14.0 + Vector3(0, 7.0, 0))
			else:
				_srv_snatch(pid)
		return
	if good:
		var row: Array = Kit.FISH[fish]
		p.big = randf_range(1.2, 1.6) if randf() < float(lure_of(pid)[5]) else randf_range(0.75, 1.15)
		var worth: int = maxi(int(round(int(row[1]) * p.big * float(rod_of(pid)[6]))), 1)
		if _event_kind == "golden":
			worth *= 2
		var fits: bool = pack.srv_add(pid, fish, worth, float(row[9]) * pow(p.big, 3.0))
		p.caught += 1
		voyage.srv_landed(fish)
		if playing():
			_kinds[fish] = true
			_srv_job("count", 1)
			_srv_job("kinds", _kinds.size(), true)
			if world.area_kind(p.spot) == 3:
				_srv_job("abyss", 1)
			if p.bubbly:
				_srv_job("bubbles", 1)
			if p.big > 1.2:
				_srv_job("huge", 1)
			if worth >= 25:
				_srv_job("prime", 1)
		if int(p.pet) == 3 and randf() < 0.15 and pack.srv_add(pid, fish, worth, float(row[9]) * pow(p.big, 3.0)):
			_note.rpc_id(pid, "Your otter brought you a second one!  +%d" % worth, "catch")
		_dirty = true
		_caught.rpc(pid, fish, worth, p.big)
		if _event_kind == "contest" and float(row[9]) * pow(p.big, 3.0) >= _event_value:
			crew.wallet = int(crew.wallet) + 60
			_crew_dirty = true
			_srv_end_event()
			_won_contest.rpc(pid)
		if fits and fish == Kit.FUSEFISH and p.fuse <= 0.0 and playing():
			p.fuse = _clock + 30.0
			_tell(pid, "fuse", 30)
	srv_cancel(pid)


## Puts a player's line away, whatever it was doing.
func srv_cancel(pid: int) -> void:
	if not _srv.has(pid):
		return
	var p: Dictionary = _srv[pid]
	if p.fs == "idle" and p.line_off <= 0.0:
		return
	var was: String = p.fs
	p.fs = "idle"
	p.line_off = 0.0
	_set_line.rpc(pid, Player.LINE_NONE, Vector3.ZERO, 0)
	_tell(pid, "idle")
	if was == "fight":
		_drop_helpers(pid)
	elif was == "assist":
		_count_helpers(p.target)


## Throw a line at a friend: help their fight, hold them down if the sky has them, or just yank them.
func _srv_throw(pid: int, target: int) -> void:
	if pid == target or not _srv.has(target) or _srv[target].down > 0.0 or not players.has(target) or not players.has(pid):
		return
	var p: Dictionary = _srv[pid]
	var me: Node3D = players[pid]
	var them: Node3D = players[target]
	if p.fs != "idle" or _held_bait(pid) != 0 or me.global_position.distance_to(them.global_position) > 46.0:
		return
	var bid: int = _held_bait(target)
	if bid != 0 or _srv[target].fs == "fight":
		p.fs = "tether" if bid != 0 else "assist"
		p.tether = bid
		p.target = target
		p.line_off = 0.0
		_set_line.rpc(pid, Player.LINE_FRIEND, Vector3.ZERO, target)
		_tell(pid, "tether")
		if bid == 0:
			_count_helpers(target)
		return
	if _clock < p.throw_at:
		return
	p.throw_at = _clock + 3.0
	p.line_off = _clock + 0.6
	_set_line.rpc(pid, Player.LINE_FRIEND, Vector3.ZERO, target)
	srv_cancel(target)
	_srv_unseat(target)
	var pull: Vector3 = me.global_position - them.global_position
	pull.y = 0.0
	_yank.rpc_id(target, pull.normalized() * clampf(pull.length() * 1.3, 4.0, 16.0) + Vector3(0, 6.5, 0))


func _count_helpers(target: int) -> void:
	var count: int = 0
	for pid: int in _srv:
		if _srv[pid].fs == "assist" and int(_srv[pid].target) == target:
			count += 1
	_tell(target, "help", count)


func _drop_helpers(target: int) -> void:
	for pid: int in _srv:
		if _srv[pid].fs == "assist" and int(_srv[pid].target) == target:
			# Marked first, so putting this line away doesn't recount a finished fight.
			_srv[pid].fs = "tether"
			srv_cancel(pid)


# ------------------------------------------------------------------ host: bubbling water, bolts and falling hooks

func _srv_hotspot(delta: float) -> void:
	_spot_t -= delta
	if _spot_t > 0.0:
		return
	_spot_t = 42.0
	for attempt in 12:
		var a: float = randi_range(0, 3) * PI * 0.5 + randf_range(-0.38, 0.38)
		var r: float = randf_range(26.0, 38.0)
		var at: Vector3 = Vector3(sin(a) * r, 0, cos(a) * r)
		if world.is_water(at):
			_spot = at
			_spot_on = true
			_set_hotspot.rpc(at, true)
			return


func _srv_marks(delta: float) -> void:
	var day: int = kind_of_day()
	if day < 3 and lap() > 0 and not free_play():
		day = 3
	if day >= 3:
		_mark_t -= delta
		if _mark_t <= 0.0:
			var gaps: Array = [Vector2(8.0, 13.0), Vector2(10.0, 15.0), Vector2(4.5, 7.0)]
			var gap: Vector2 = gaps[day - 3]
			_mark_t = randf_range(gap.x, gap.y) * float(level_row()[2]) * (0.65 if crew.rage else 1.0)
			_srv_pick_mark(day)
	_srv_land_marks()


func _srv_land_marks() -> void:
	for i in range(_marks.size() - 1, -1, -1):
		var m: Dictionary = _marks[i]
		if _clock >= m.at:
			_marks.remove_at(i)
			_srv_land_mark(m)


## Aims near someone who is standing on the island or a dock.
## On the Undertow's own day its tentacles do the hitting, with lightning once it's furious.
func _srv_pick_mark(day: int) -> void:
	if phase == "boss" and foe() == 2:
		if crew.rage:
			_srv_aim_mark(5)
	elif phase == "boss" and undertow_week():
		if crew.rage and randf() < 0.4:
			_srv_aim_mark(0)
		elif undertow_up():
			_srv_aim_mark(2)
	elif crew.rage:
		_srv_aim_mark(randi() % 2)
	else:
		_srv_aim_mark(0 if day == 3 else 1)


## The Undertow on ordinary days of its week, and what happens if you get too close.
func _srv_undertow(delta: float) -> void:
	if not undertow_up():
		return
	_slam_t -= delta
	if phase == "day" and _slam_t <= 0.0:
		_slam_t = randf_range(7.5, 12.0) * float(level_row()[2])
		_srv_aim_mark(2)
	_touch_t -= delta
	if _touch_t > 0.0:
		return
	var mid: Vector3 = undertow_spot()
	for pid: int in _srv.keys():
		if not players.has(pid) or _held_bait(pid) != 0 or _srv[pid].down > 0.0:
			continue
		var away: Vector3 = players[pid].global_position - mid
		away.y = 0.0
		if away.length() < 10.0:
			_touch_t = 1.5
			srv_cancel(pid)
			wear.srv_harm_under(pid, 20.0)
			_srv_unseat(pid)
			_srv_hurt(pid, 18.0)
			_yank.rpc_id(pid, away.normalized() * 15.0 + Vector3(0, 9.0, 0))


## The Night Heron picks someone, warns them, and strikes. Then its beak is stuck for a while.
func _srv_heron(delta: float) -> void:
	if not heron_up():
		_stab_t = 6.0
		return
	if beak_wait > 0.0 or beak_left > 0.0:
		return
	_stab_t -= delta
	if _stab_t > 0.0:
		return
	_stab_t = randf_range(3.5, 6.0) * float(level_row()[2]) * (0.6 if crew.rage else 1.0)
	var a: float = randf() * TAU
	var at: Vector3 = Vector3(sin(a) * 7.0, 0.6, cos(a) * 7.0)
	var ids: Array = players.keys().filter(func(who_id: int) -> bool: return _srv.has(who_id) and _srv[who_id].down <= 0.0 and _held_bait(who_id) == 0 and players[who_id].global_position.length() < 75.0)
	if not ids.is_empty():
		at = players[ids[randi() % ids.size()]].global_position + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))
	at.y = 0.6
	var seconds: float = 2.6 if crew.rage else 3.2
	_marks.append({"pos": at, "at": _clock + seconds, "type": 4})
	_mark.rpc(at, seconds, 4)


func _srv_aim_mark(type: int) -> void:
	var ids: Array = players.keys()
	if type == 2:
		# Tentacles only reach so far.
		ids = ids.filter(func(who_id: int) -> bool: return players[who_id].global_position.distance_to(undertow_spot()) < 52.0)
	if ids.is_empty():
		return
	var pid: int = ids[randi() % ids.size()]
	var at: Vector3 = players[pid].global_position
	if at.y < -0.35 or at.y > 4.0:
		return
	at += Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6))
	at.y = 0.6
	var seconds: float = 2.5
	_marks.append({"pos": at, "at": _clock + seconds, "type": type})
	_mark.rpc(at, seconds, type)


func _srv_land_mark(m: Dictionary) -> void:
	var at: Vector3 = m.pos
	var radius: float = world.strike_radius(int(m.type))
	if int(m.type) != 1 and playing():
		wear.srv_harm_near(at, radius, 24.0)
	for pid: int in _srv.keys():
		if not players.has(pid) or _held_bait(pid) != 0 or _srv[pid].down > 0.0:
			continue
		var them: Vector3 = players[pid].global_position
		if Vector2(them.x - at.x, them.z - at.z).length() > radius or them.y - at.y > 3.4:
			if playing() and them.distance_to(at) < 5.0:
				_srv_job("strikes", 1)
			continue
		if tools.srv_shield(pid, int(m.type)):
			_srv_job("strikes", 1)
			continue
		if int(m.type) == 1:
			_srv_snatch(pid)
		else:
			var p: Dictionary = _srv[pid]
			var lost: int = pack.srv_lose(pid, 0.3) if phase != "vault" else 0
			_dirty = true
			_srv_hurt(pid, 28.0)
			srv_cancel(pid)
			_srv_unseat(pid)
			var push: Vector3 = Vector3(them.x - at.x, 0, them.z - at.z).normalized() * 7.0 + Vector3(0, 9.0, 0)
			_yank.rpc_id(pid, push)
			_zapped.rpc(pid, lost, int(m.type))


## A hook with no prize on it: already set, straight up.
func _srv_snatch(pid: int) -> void:
	srv_cancel(pid)
	var at: Vector3 = players[pid].global_position
	_srv_unseat(pid)
	_baits[_next_bait] = {
		"kind": 3, "pos": Vector3(at.x, maxf(at.y + 1.9, HANG_Y), at.z), "phase": SET, "t": 0.0,
		"holder": pid, "set_at": 0.0, "value": 10, "mash": 0.0,
	}
	_next_bait += 1
	_send_baits()
	_hooked.rpc(pid)


# ------------------------------------------------------------------ host: the sky's baits

func _srv_baits(delta: float) -> void:
	_bait_t -= delta
	if _bait_t <= 0.0:
		var red: bool = kind_of_day() == 4
		_bait_t = randf_range(10.0, 15.0) if red else randf_range(19.0, 28.0)
		if _baits.size() < 1 + _srv.size() + (1 if red else 0):
			_srv_spawn_bait()
	for bid: int in _baits.keys():
		if not _baits.has(bid):
			continue
		var b: Dictionary = _baits[bid]
		b.t += delta
		match int(b.phase):
			DROP:
				b.pos.y = maxf(b.pos.y - 9.0 * delta, HANG_Y)
				if b.pos.y <= HANG_Y:
					b.phase = HANG
					b.t = 0.0
			HANG:
				if b.t > 22.0:
					b.phase = LEAVE
			LEAVE:
				b.pos.y += 9.0 * delta
				if b.pos.y > 30.0:
					_baits.erase(bid)
			_:
				_srv_held(bid, b, delta)


func _srv_spawn_bait() -> void:
	var a: float = randf() * TAU
	var r: float = randf_range(3.6, 6.4)
	if randf() < 0.45:
		a = randi_range(0, 3) * PI * 0.5
		r = randf_range(15.0, 23.0)
	var spot: Vector3 = Vector3(sin(a) * r, 30.0, cos(a) * r)
	if randf() < 0.25:
		var isle: Dictionary = world.isles[randi() % world.isles.size()]
		if int(isle.kind) != 3:
			spot = isle.pos + Vector3(sin(a) * 3.6, 30.0, cos(a) * 3.6)
	_baits[_next_bait] = {
		"kind": randi_range(0, 2), "pos": spot, "phase": DROP, "t": 0.0,
		"holder": 0, "set_at": 0.0, "value": 0, "mash": 0.0,
	}
	_next_bait += 1


func _srv_held(bid: int, b: Dictionary, delta: float) -> void:
	var pullers: int = 0
	for pid: int in _srv:
		if _srv[pid].fs == "tether" and int(_srv[pid].tether) == bid:
			pullers += 1
	var climb: float = 1.5
	if int(b.phase) == SET:
		climb = 2.4
		b.mash = maxf(b.mash - 0.15 * delta, 0.0)
	else:
		var rate: float = 15.0 if kind_of_day() == 4 else 10.5
		b.value = 15 + int(b.t * rate)
		if b.t >= b.set_at:
			b.phase = SET
			b.mash = 0.0
			_hooked.rpc(b.holder)
		elif b.t >= b.set_at - 0.9:
			b.phase = WARN
	b.pos.y = maxf(b.pos.y + (climb - 5.5 * pullers) * delta, HANG_Y)
	if int(b.phase) != SET:
		return
	if pullers > 0 and b.pos.y <= HANG_Y:
		_srv_free(bid, true)
	elif b.pos.y >= EATEN_Y:
		var eaten: int = b.holder
		var p: Dictionary = _srv[eaten]
		var lost: int = pack.srv_empty(eaten)
		p.fuse = 0.0
		_tell(eaten, "fuse", 0)
		_srv_hurt(eaten, 30.0)
		_dirty = true
		_drop_tethers(bid, false)
		_baits.erase(bid)
		_send_baits()
		var a: float = randf() * TAU
		_eaten.rpc(eaten, lost, Vector3(sin(a) * 22.0, 24.0, cos(a) * 22.0))


func _srv_free(bid: int, rescued: bool) -> void:
	var b: Dictionary = _baits[bid]
	var pid: int = b.holder
	_srv_job("greedy", int(b.value), true)
	pack.srv_add(pid, Kit.PRIZE, int(b.value), 1.0)
	_drop_tethers(bid, rescued)
	_baits.erase(bid)
	_dirty = true
	_send_baits()
	_freed.rpc(pid, b.value, rescued)


func _drop_tethers(bid: int, rescued: bool) -> void:
	for pid: int in _srv:
		if _srv[pid].fs == "tether" and int(_srv[pid].tether) == bid:
			if rescued:
				_srv[pid].rescues += 1
				crew.wallet = int(crew.wallet) + RESCUE_PAY
				_crew_dirty = true
			srv_cancel(pid)
			_dirty = true


func _held_bait(pid: int) -> int:
	for bid: int in _baits:
		if int(_baits[bid].holder) == pid:
			return bid
	return 0


func _srv_grab(pid: int) -> bool:
	var at: Vector3 = players[pid].global_position + Vector3(0, 1.2, 0)
	for bid: int in _baits:
		var b: Dictionary = _baits[bid]
		if int(b.phase) == HANG and at.distance_to(b.pos) < 3.0:
			srv_cancel(pid)
			_srv_unseat(pid)
			b.phase = FREE
			b.holder = pid
			b.t = 0.0
			b.set_at = randf_range(3.0, 8.0)
			_send_baits()
			_grabbed.rpc(pid)
			return true
	return false


## Before the hook sets this drops you with the prize. After, each press only saws at the line.
func _srv_let_go(pid: int) -> void:
	var bid: int = _held_bait(pid)
	if bid == 0:
		return
	var b: Dictionary = _baits[bid]
	if int(b.phase) != SET:
		_srv_free(bid, false)
		return
	# Alone there's nobody to throw a line, so wriggling works better.
	b.mash += (0.055 if _srv.size() == 1 else 0.038) + 0.015 * level("knife")
	if b.mash >= 1.0:
		_srv_free(bid, false)


func _send_baits() -> void:
	var data: Array = []
	for bid: int in _baits:
		var b: Dictionary = _baits[bid]
		data.append([bid, b.kind, b.pos, b.phase, b.holder, b.value, b.mash])
	_set_baits.rpc(data)


# ------------------------------------------------------------------ requests to the host

func ask(what: String, value: int) -> void:
	_req.rpc_id(1, what, value)


func ask_cast(spot: Vector3) -> void:
	_req_cast.rpc_id(1, spot)


## Aboard a ship the place is measured from the ship, so it stays right however fast she's going.
func send_move(pid: int, pos: Vector3, yaw: float, aboard: bool = false) -> void:
	if multiplayer.get_peers().size() > 0:
		_move.rpc(pid, pos, yaw, aboard)


## Who sent the current message (this machine, when it called itself).
func _from() -> int:
	var sender: int = multiplayer.get_remote_sender_id()
	return sender if sender != 0 else multiplayer.get_unique_id()


@rpc("any_peer", "call_remote", "reliable")
func _register(player_name: String, look: Array) -> void:
	var pid: int = _from()
	if not hosting() or _srv.has(pid):
		return
	if _srv.size() >= MAX_PLAYERS:
		multiplayer.multiplayer_peer.disconnect_peer(pid)
		return
	var clean: String = player_name.strip_edges().left(14)
	if clean.is_empty():
		clean = "Angler"
	_srv_add(pid, clean, look)
	_flush()
	_set_phase.rpc_id(pid, phase, time_left)
	if _spot_on:
		_set_hotspot.rpc_id(pid, _spot, true)
	_set_wood.rpc_id(pid, wood)
	_set_loot.rpc_id(pid, loot)
	_set_pots.rpc_id(pid, pots)
	if _event_kind != "":
		_event.rpc_id(pid, _event_kind, _event_left, _event_value)
	voyage.srv_welcome(pid)
	weather.srv_welcome(pid)
	wilds.srv_welcome(pid)
	_set_rests.rpc_id(pid, rests)
	tools.srv_welcome(pid)
	radio.srv_welcome(pid)
	cooler.srv_welcome(pid)
	_launch.rpc_id(pid, _fleet_now())
	_toast.rpc("%s joined the crew" % clean, 0)


@rpc("any_peer", "call_local", "reliable")
func _ask_look(look: Array) -> void:
	var pid: int = _from()
	if hosting() and _srv.has(pid):
		_srv[pid].look = Looks.clean(look)
		_dirty = true


@rpc("any_peer", "call_local", "reliable")
func _req_cast(spot: Vector3) -> void:
	if hosting():
		_srv_cast(_from(), spot)


@rpc("any_peer", "call_local", "reliable")
func _req(what: String, value: int) -> void:
	var pid: int = _from()
	if not hosting() or not _srv.has(pid):
		return
	if _srv[pid].down > 0.0 and what != "ready" and what != "skip":
		return
	match what:
		"hook":
			_srv_hook(pid)
		"boss":
			_srv_hook_boss(pid)
		"cancel":
			srv_cancel(pid)
		"result":
			_srv_result(pid, value == 1)
		"rise":
			_srv_rise(pid)
		"cheers":
			_srv_cheers(pid)
		"overboard":
			var place: Array = seat_of(pid)
			if not place.is_empty() and int(place[1]) != 0 and Ship.is_ship(int(boats[place[0]].type)):
				srv_cancel(pid)
				_srv_unseat(pid)
		"aboard":
			if seat_of(pid).is_empty() and _held_bait(pid) == 0:
				_srv_board(pid)
		"use":
			_srv_use(pid)
		"buy":
			_srv_shop(pid, value)
		"sell_all":
			if at_market(players[pid].global_position):
				_srv_sell(pid)
		"cook":
			_srv_cook(pid)
		"whale":
			wilds.srv_photo(pid)
		"spear":
			if phase == "dream":
				if value == -2:
					dream.srv_spear(pid)
			else:
				voyage.srv_spear(pid, value)
		"gazed", "bitten":
			dream.srv_ask(pid, what)
		"skip":
			if cut != "":
				_cut_votes[pid] = true
		"pot":
			_srv_drop_pot(pid)
		"call":
			_srv_call(pid)
		"let_go":
			_srv_let_go(pid)
		"throw":
			_srv_throw(pid, value)
		"gull":
			_srv_gull_result(pid, value == 1)
		"wave":
			if phase == "vault" and _vault_out <= 0.0:
				srv_cancel(pid)
				_srv_hurt(pid, 22.0)
				var out: Vector3 = players[pid].global_position
				out.y = 0.0
				_yank.rpc_id(pid, out.normalized() * 7.0 + Vector3(0, 8.0, 0))
		"ready":
			if phase == "shop" and not _srv[pid].ready:
				_srv[pid].ready = true
				_note.rpc_id(pid, "Ready when the crew is", "tick")
				_check_ready()
		_:
			# Everything else is a button in the backpack.
			pack.srv_request(pid, what, value)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _move(pid: int, pos: Vector3, yaw: float, aboard: bool) -> void:
	if multiplayer.get_remote_sender_id() == pid and players.has(pid) and pos.is_finite() and pos.length() < world.brink + 420.0:
		players[pid].net_move(pos, yaw, aboard)


# ------------------------------------------------------------------ news from the host

@rpc("authority", "call_local", "reliable")
func _set_crew(data: Dictionary) -> void:
	crew = data
	if int(crew.map) != world.map_index or int(crew.get("sea", 0)) != world.sea:
		build_world(int(crew.map), int(crew.get("sea", 0)))
	if crew.get("charted", []).size() >= 15:
		trophy("mapper")
	if int(crew.get("farthest", 0)) >= 3000:
		trophy("horizon")
	world.set_wanted(int(crew.wanted), float(crew.rate))
	if crew.fleet.has(1) and crew.fleet.has(2) and crew.fleet.has(3) and crew.fleet.has(4):
		trophy("fleet")
	if crew.fleet.has(5):
		trophy("hog")
	if crew.tools.size() >= Kit.TOOLS.size() - 1:
		trophy("handy")


@rpc("authority", "call_local", "reliable")
func _set_roster(data: Dictionary) -> void:
	roster = data
	for pid: int in players.keys():
		if not data.has(pid):
			players[pid].queue_free()
			players.erase(pid)
	var me: int = multiplayer.get_unique_id()
	for pid: int in data:
		if players.has(pid):
			continue
		var row: Array = data[pid]
		var node: CharacterBody3D = Player.new()
		add_child(node)
		node.setup(self, pid, row[0], color_at(int(row[1])), pid == me)
		node.dress(row[14], color_at(int(row[1])))
		node.teleport(_home_spot(pid))
		players[pid] = node
	_check_my_trophies()


@rpc("authority", "call_local", "reliable")
func _set_phase(new_phase: String, seconds: float) -> void:
	_finish_cut()
	var from: String = phase
	phase = new_phase
	sky_home = false
	beak_wait = 0.0
	beak_left = 0.0
	director.troupe.settle(nell_is_back(), _nell_line(), world.height(3.1, 8.1))
	world.set_lamp(lamp_lit())
	time_left = seconds
	paused = false
	hud.enter_phase(new_phase)
	var me: Node3D = my_player()
	if me != null:
		me.reset_fishing()
	world.set_vault(new_phase == "vault")
	if new_phase == "day" or new_phase == "boss" or new_phase == "shop" or new_phase == "vault" or new_phase == "dream":
		for pid: int in players:
			players[pid].seated = false
			players[pid].teleport(_home_spot(pid))
		rests.clear()
	var free_mouse: bool = new_phase == "won" or new_phase == "lost"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free_mouse else Input.MOUSE_MODE_CAPTURED
	world.set_look(0 if new_phase == "lobby" else _sky_today())
	sfx.set_mood("tense" if new_phase == "boss" or new_phase == "dream" or new_phase == "vault" or (new_phase == "day" and (foe() > 0 or (kind_of_day() >= 3 and not free_play()))) else "calm")
	if new_phase != "lobby":
		_write_best()
	match new_phase:
		"day":
			sfx.play("horn")
			if int(crew.day) == 1 and seconds > DAY_TIME - 1.0:
				hud.toast("Throw fish in the red cooler to fill the quota. Press R near it to take one out", 0)
			if seconds > DAY_TIME - 1.0:
				cooler.new_day()
				hud.announce_day(int(crew.day))
		"boss":
			sfx.play("roar")
			hud.announce_day(int(crew.day))
			if foe() == 2:
				hud.toast("Get out of the white circle, then hook the beak while it's stuck", 0)
		"dream":
			if world.sleeper != null:
				world.sleeper.reset()
			dream.won = false
			if me != null:
				me.look_along(PI)
			sfx.play("roar", 0.35)
		"vault":
			sfx.play("roar", 1.6)
			hud.announce("???", "The map folds itself shut. You smell bacon and gunpowder.", 6.0)
		"shop":
			if hosting():
				_srv_save()
			sfx.play("bank")
			world.set_progress(0.35)
			hud.announce("The market is open", crew.note, 6.0)
		"won":
			trophy(["sky", "deep", "heron"][maxi(foe(), 0)])
			if int(crew.diff) == 2:
				trophy("nightmare")
			if hosting():
				_srv_save()
			sfx.play("win")
			sfx.play("roar", 0.8)
			if undertow_week():
				world.splash(world.undertow.position, 5.0)
		"lost":
			if hosting():
				_forget_save()
			sfx.play("eaten")
	var scene: String = _scene_for(from, new_phase, seconds)
	if scene != "":
		_start_cut(scene)


func _nell_line() -> String:
	if crew.is_empty():
		return ""
	if deep_sea():
		return Kit.NELL_DEEP[(kind_of_day() - 1) % Kit.NELL_DEEP.size()]
	return Kit.NELL_SAYS[mini(maxi(lap() - 1, 0) * 5 + kind_of_day() - 1, Kit.NELL_SAYS.size() - 1)]


## Weeks 2 and 3 open and close under skies of their own.
func _sky_today() -> int:
	var day: int = kind_of_day()
	if foe() > 0 and (day == 1 or day == LAST_DAY):
		return 4 + foe()
	return day - 1


@rpc("authority", "call_local", "reliable")
func _new_day(day: int) -> void:
	cooler.new_day()
	crew.day = day
	time_left = DAY_TIME
	world.set_look(_sky_today())
	director.troupe.settle(nell_is_back(), _nell_line(), world.height(3.1, 8.1))
	hud.announce_day(day)
	sfx.play("horn")
	_write_best()


@rpc("authority", "call_local", "reliable")
func _call_over(which: int, won: bool, pay: int) -> void:
	var title: String = ["The Big One", "The Undertow", "The Night Heron"][which]
	if won:
		trophy("called")
		sfx.play("win")
		hud.announce("Good match!", "%s goes home.   +%d coins" % [title, pay], 6.0)
	else:
		hud.announce("It got bored", "%s wanders off. Bring another lure any time." % title, 6.0)


@rpc("authority", "call_remote", "unreliable_ordered")
func _set_time(seconds: float) -> void:
	time_left = seconds


@rpc("authority", "call_local", "unreliable_ordered")
func _set_vitals(data: Dictionary, fuel: float) -> void:
	vitals = data
	fire = fuel
	world.set_fire(fuel / 100.0)


## A scene in the middle of a day. The day waits for it.
@rpc("authority", "call_local", "reliable")
func _play_cut(scene: String) -> void:
	_start_cut(scene)


@rpc("authority", "call_local", "reliable")
func _end_cut() -> void:
	_finish_cut()


@rpc("any_peer", "call_local", "reliable")
func _emote(kind: int) -> void:
	var pid: int = _from()
	if players.has(pid) and kind >= 1 and kind <= 4:
		players[pid].emote(kind)


@rpc("any_peer", "call_local", "reliable")
func _ping(at: Vector3) -> void:
	var pid: int = _from()
	var row: Array = stats_of(pid)
	if row.size() < 2 or not at.is_finite() or at.length() > world.brink + 400.0:
		return
	sfx.play("bite", 0.7)
	world.ping(at, tint_of(row), str(row[0]))


@rpc("authority", "call_local", "reliable")
func _set_pots(data: Dictionary) -> void:
	pots = data
	world.set_pots(data)


@rpc("authority", "call_local", "reliable")
func _earn(key: String) -> void:
	trophy(key)


## An empty kind means the surprise is over.
@rpc("authority", "call_local", "reliable")
func _event(kind: String, seconds: float, value: float) -> void:
	if kind == "":
		surprise = {}
		return
	var row: Array = Kit.EVENTS[kind]
	surprise = {"kind": kind, "left": seconds, "value": value}
	sfx.play("horn", 1.25)
	hud.announce(row[0], row[1] % value if kind == "contest" else row[1], 5.0)


@rpc("authority", "call_local", "reliable")
func _won_contest(pid: int) -> void:
	sfx.play("win")
	hud.toast("%s won the weigh-in!  +60 coins" % ("You" if is_me(pid) else who(pid)), 2)
	if is_me(pid):
		trophy("contest")


@rpc("authority", "call_local", "reliable")
func _set_rests(data: Dictionary) -> void:
	rests = data.duplicate()


@rpc("authority", "call_local", "reliable")
func _set_music(on: bool) -> void:
	gramophone = on


## Everybody's asleep. Lights out until morning.
@rpc("authority", "call_local", "reliable")
func _doze() -> void:
	hud.doze()


@rpc("authority", "call_local", "reliable")
func _radio() -> void:
	voyage.radio("Nell, on the radio", weather.RADIO[weather.coming])


@rpc("authority", "call_local", "reliable")
func _set_loot(pieces: Dictionary) -> void:
	loot = pieces
	world.set_loot(pieces)


@rpc("authority", "call_local", "reliable")
func _launch(fleet: Array) -> void:
	boats.clear()
	for row: Array in fleet:
		boats.append({"seats": row[3], "type": row[2], "pos": row[0], "yaw": row[1], "speed": 0.0, "view": row[0], "view_yaw": row[1]})
	_show_boats()


@rpc("authority", "call_local", "reliable")
func _set_seats(data: Array) -> void:
	for i in mini(data.size(), boats.size()):
		var seats: Array = data[i]
		if int(boats[i].seats[0]) != int(seats[0]):
			boats[i].speed = 0.0
		boats[i].seats = seats


## Only the driver of a boat may move it.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _move_boat(index: int, pos: Vector3, yaw: float, speed: float) -> void:
	if index < 0 or index >= boats.size() or not pos.is_finite() or pos.length() > world.brink + 200.0:
		return
	var b: Dictionary = boats[index]
	if multiplayer.get_remote_sender_id() == int(b.seats[0]):
		b.pos = pos
		b.yaw = yaw
		b.speed = clampf(speed, -20.0, 20.0)


@rpc("authority", "call_local", "reliable")
func _set_wood(pieces: Dictionary) -> void:
	wood = pieces
	world.set_wood(pieces)


@rpc("authority", "call_local", "reliable")
func _note(text: String, sound: String) -> void:
	sfx.play(sound)
	if text != "":
		hud.toast(text, 0)


@rpc("authority", "call_local", "reliable")
func _burnt(pid: int, at: Vector3) -> void:
	sfx.play("splash", 0.5)
	hud.toast("%s fell in the lava" % ("You" if is_me(pid) else who(pid)), 1)
	var fire_up: GPUParticles3D = Kit.particles(70, 1.4, Color(1.0, 0.5, 0.15, 0.95), 0.7, Vector3(0.6, 0.1, 0.6), Vector2(4.0, 9.0), Vector3(0, -6.0, 0), 4.0)
	fire_up.one_shot = true
	fire_up.explosiveness = 0.8
	world.add_child(fire_up)
	fire_up.global_position = Vector3(at.x, world.ocean.LAVA + 0.2, at.z)
	fire_up.emitting = true
	get_tree().create_timer(3.0).timeout.connect(fire_up.queue_free)
	if is_me(pid):
		my_player().shake = 0.9
		burnt_at = Time.get_ticks_msec()


@rpc("authority", "call_local", "reliable")
func _fell(pid: int) -> void:
	sfx.play("hooked", 0.7)
	if phase == "dream":
		hud.toast("%s asleep. In a dream. Give it nine seconds" % ("You fall" if is_me(pid) else who(pid) + " falls"), 1)
		return
	if phase == "vault":
		hud.toast("%s flattened" % ("You got" if is_me(pid) else who(pid) + " got"), 1)
		return
	if is_me(pid):
		hud.toast("Everything goes dark ..." if solo else "You passed out. A friend can wake you", 1)
	else:
		hud.toast("%s passed out! Get to them and tap E" % who(pid), 1)


@rpc("authority", "call_local", "reliable")
func _woke(pid: int, at: Vector3, saved: bool) -> void:
	_gesture(pid, "wake")
	sfx.play("free")
	if saved:
		hud.toast("You're back on your feet" if is_me(pid) else "%s is back on their feet" % who(pid), 2)
		return
	if players.has(pid):
		players[pid].teleport(at)
	hud.toast("%s by the fire. %s" % ["You wake" if is_me(pid) else who(pid) + " wakes", "The bag is gone" if free_play() else "A lantern went out"], 1)


@rpc("authority", "call_local", "unreliable_ordered")
func _set_shark(at: Vector3, on: bool) -> void:
	world.set_shark(at, on)


@rpc("authority", "call_local", "reliable")
func _gull(pid: int, seconds: float) -> void:
	if not players.has(pid):
		return
	world.send_thief(players[pid], seconds)
	sfx.play("gull")
	if is_me(pid):
		my_player().gull_coming(seconds)


@rpc("authority", "call_local", "reliable")
func _gull_over(pid: int, lost: int) -> void:
	sfx.play("gull", 1.3)
	if is_me(pid):
		hud.toast("The gull made off with %d of fish" % lost if lost > 0 else "The gull missed!", 1 if lost > 0 else 2)


@rpc("authority", "call_local", "reliable")
func _chomped(pid: int, swimmer: bool, lost: int) -> void:
	sfx.play("chomp")
	world.splash(world.shark.position, 2.4)
	if swimmer:
		_gesture(pid, "hurt")
	if is_me(pid):
		my_player().shake = 0.6
		hud.toast("The shark bit you! Lost %d of fish" % lost if swimmer else "The shark ate your catch right off the line", 1)
	else:
		hud.toast("The shark got %s" % who(pid) if swimmer else "The shark stole a fish from %s" % who(pid), 0)


@rpc("authority", "call_local", "reliable")
func _job_done(text: String, pay: int) -> void:
	sfx.play("win", 1.2)
	hud.toast("Bounty done: %s   +%d coins" % [text, pay], 2)


@rpc("authority", "call_local", "reliable")
func _enraged() -> void:
	sfx.play("roar", 0.7)
	world.bolt(Vector3(0, 0, 34))
	hud.toast("IT'S FURIOUS! " + ["Lightning and hooks together now", "Watch the whirlpool and the lightning", "Faster strikes, and falling feathers"][maxi(foe(), 0)], 1)


@rpc("authority", "call_local", "reliable")
func _set_hotspot(at: Vector3, on: bool) -> void:
	world.set_hotspot(at, on)


@rpc("authority", "call_local", "reliable")
func _mark(at: Vector3, seconds: float, type: int) -> void:
	world.add_mark(at, seconds, type)
	sfx.play("tick", 0.6)
	if type == 4:
		start_beak(at, seconds)
	await get_tree().create_timer(seconds).timeout
	sfx.play(["thunder", "grab", "boom", "boom", "boom", "snap"][type], 0.6 if type == 1 else randf_range(0.8, 1.1))
	var me: Node3D = my_player()
	if me != null and me.global_position.distance_to(at) < 14.0:
		me.shake = maxf(me.shake, 0.4)


@rpc("authority", "call_local", "unreliable_ordered")
func _set_baits(data: Array) -> void:
	var seen: Dictionary = {}
	for row: Array in data:
		var bid: int = row[0]
		var pos: Vector3 = row[2]
		seen[bid] = true
		if not views.has(bid):
			var node: Node3D = _make_bait(row[1])
			add_child(node)
			node.position = pos
			views[bid] = {"node": node}
		var v: Dictionary = views[bid]
		v.goal = pos
		v.phase = row[3]
		v.holder = row[4]
		v.value = row[5]
		v.mash = row[6]
		var line: MeshInstance3D = v.node.get_node("Line")
		var mat: StandardMaterial3D = line.material_override
		var tint: Color = Color(1, 1, 1)
		if int(v.phase) == WARN:
			tint = Color(1.0, 0.8, 0.1)
		elif int(v.phase) == SET:
			tint = Color(1.0, 0.15, 0.1)
		mat.albedo_color = tint
		mat.emission = tint
	for bid: int in views.keys():
		if not seen.has(bid):
			views[bid].node.queue_free()
			views.erase(bid)


@rpc("authority", "call_local", "reliable")
func _set_line(pid: int, mode: int, pos: Vector3, target: int) -> void:
	if players.has(pid):
		players[pid].set_line(mode, pos, target)


@rpc("authority", "call_local", "reliable")
func _fish_event(kind: String, value: int) -> void:
	var me: Node3D = my_player()
	if me != null:
		me.fish_event(kind, value)


@rpc("authority", "call_local", "reliable")
func _yank(push: Vector3) -> void:
	sfx.play("grab", 0.8)
	var me: Node3D = my_player()
	if me != null:
		me.yank(push)


@rpc("authority", "call_local", "reliable")
func _toast(text: String, kind: int) -> void:
	hud.toast(text, kind)


@rpc("authority", "call_local", "reliable")
func _caught(pid: int, fish: int, worth: int, big: float) -> void:
	if players.has(pid):
		players[pid].show_prize(fish, big)
	var row: Array = Kit.FISH[fish]
	var kg: float = float(row[9]) * big * big * big
	if is_me(pid):
		sfx.play("catch")
		var fresh: bool = _write_journal(row[0], kg)
		trophy("first")
		var seen_kinds: int = 0
		var deep_kinds: int = 0
		for i in Kit.FISH.size():
			if journal.has(Kit.FISH[i][0]):
				if i < Kit.FIRST_DEEP:
					seen_kinds += 1
				else:
					deep_kinds += 1
		if deep_kinds >= Kit.FISH.size() - Kit.FIRST_DEEP:
			trophy("wonders")
		if seen_kinds >= 10:
			trophy("kinds")
		if seen_kinds >= Kit.FIRST_DEEP:
			trophy("every")
		if big >= 1.5:
			trophy("huge")
		if fish == 14:
			trophy("mayor")
		elif fish == 21:
			trophy("coin")
		var size_word: String = "Huge " if big > 1.2 else ""
		hud.toast("%s%s, %.1f kg   +%d in your bag%s" % [size_word, row[0], kg, worth, "   NEW!" if fresh else ""], 2)
		hud.show_catch(fish, "%s%s" % [size_word, row[0]], "%.1f kg     +%d" % [kg, worth])
		if fish == Kit.FUSEFISH:
			hud.toast("It's fizzing! Get it in the cooler or sell it in 30 seconds or it blows", 1)
	elif fish >= 8:
		hud.toast("%s landed %s!" % [who(pid), row[0]], 0)


@rpc("authority", "call_local", "reliable")
func _boom(pid: int, lost: int) -> void:
	sfx.play("boom")
	if players.has(pid):
		world.splash(players[pid].global_position, 2.2)
	if is_me(pid):
		my_player().yank(Vector3(randf_range(-6, 6), 11, randf_range(-6, 6)))
		hud.toast("BOOM! The Fusefish cost you %d" % lost, 1)


@rpc("authority", "call_local", "reliable")
func _zapped(pid: int, lost: int, type: int) -> void:
	_gesture(pid, "hurt")
	if is_me(pid):
		if type == 3:
			hud.toast("Crushed by loose change!", 1)
			return
		hud.toast({2: "Flattened by a tentacle! Dropped %d", 4: "Pecked! Dropped %d", 5: "Pinned by a feather the size of a door! Dropped %d"}.get(type, "Struck by lightning! Dropped %d") % lost, 1)


@rpc("authority", "call_local", "reliable")
func _banked(pid: int, amount: int, kind: int) -> void:
	cooler.fed(pid, amount, kind)


@rpc("authority", "call_local", "reliable")
func _quota_met() -> void:
	sfx.play("win")
	hud.toast("QUOTA MET! Sell the rest of your catch at the Fish Market", 2)


## A one-off move everyone can see: picking something up, eating, flinching.
@rpc("authority", "call_local", "reliable")
func _gesture(pid: int, kind: String) -> void:
	if players.has(pid) and Player.CLIPS.has(kind):
		players[pid].act_out(kind)
		if kind == "buy":
			world.cheer_keeper(players[pid].global_position)


@rpc("authority", "call_local", "reliable")
func _bought(pid: int, title: String) -> void:
	_gesture(pid, "buy")
	sfx.play("buy")
	hud.toast("%s is yours" % title if solo else "%s bought %s for the crew" % [who(pid), title], 2)


@rpc("authority", "call_local", "reliable")
func _blessing(text: String) -> void:
	sfx.play("win", 0.8)
	hud.toast(text, 2)


@rpc("authority", "call_local", "reliable")
func _grabbed(pid: int) -> void:
	sfx.play("grab")
	if is_me(pid):
		hud.toast("It's worth more the longer you hang on ...", 0)


@rpc("authority", "call_local", "reliable")
func _hooked(pid: int) -> void:
	sfx.play("hooked")
	if is_me(pid):
		my_player().shake = 0.6
		hud.toast("HOOKED! Mash SPACE to saw the line!" if solo else "HOOKED! Mash SPACE and yell for help!", 1)
	else:
		hud.toast("%s is hooked! Aim at them and press F" % who(pid), 1)


@rpc("authority", "call_local", "reliable")
func _freed(pid: int, value: int, rescued: bool) -> void:
	sfx.play("free")
	if rescued:
		hud.toast("%s was saved! +%d coins each rescuer" % [who(pid), RESCUE_PAY], 2)
	elif is_me(pid):
		hud.toast("Got away with it!  +%d in your bag" % value, 2)
		if value >= 80:
			trophy("daring")


@rpc("authority", "call_local", "reliable")
func _eaten(pid: int, lost: int, drop: Vector3) -> void:
	sfx.play("eaten")
	hud.toast("The sky ate %s and %d points of fish" % ["you" if is_me(pid) else who(pid), lost], 1)
	if is_me(pid):
		trophy("eaten")
	# Drop our own copy of the bait now, so it can't pull the player back up.
	for bid: int in views.keys():
		if int(views[bid].holder) == pid:
			views[bid].node.queue_free()
			views.erase(bid)
	if players.has(pid):
		players[pid].teleport(drop)


@rpc("authority", "call_local", "reliable")
func _scrap(count: int) -> void:
	sfx.play("free", 0.7)
	hud.toast("A torn scrap of map, sticky with coin grease  (%d of 3)" % count, 2)
	if count >= 3:
		hud.toast("It shows a chest on the treasure beach", 0)


@rpc("authority", "call_local", "reliable")
func _pig_jump() -> void:
	world.piggy.leap()
	sfx.play("roar", 1.9)
	await get_tree().create_timer(World.Piggy.JUMP_TIME).timeout
	if phase != "vault":
		return
	sfx.play("boom")
	var me: Node3D = my_player()
	if me != null:
		me.shake = 0.6


@rpc("authority", "call_local", "reliable")
func _pig_hit(pid: int, left: int, broken: float) -> void:
	world.piggy.hurt(broken)
	world.piggy.angry = left * 2 <= int(crew.pig_max)
	var me: Node3D = my_player()
	if me != null:
		me.shake = 0.6
	if left > 0:
		sfx.play("bank")
		sfx.play("roar", 1.8)
		hud.toast("%s cracked him!  +%s coins" % ["You" if is_me(pid) else who(pid), Kit.commas(PIG_COINS)], 2)
		return
	world.piggy.smash()
	sfx.play("snap", 0.5)
	sfx.play("boom", 0.7)
	sfx.play("win")
	hud.jackpot(JACKPOT)
	trophy("pig")


@rpc("authority", "call_local", "reliable")
func _pig_escapes() -> void:
	sfx.play("eaten")
	hud.toast("Captain Oinkbeard laughs and snatches back a scrap of the map", 1)


@rpc("authority", "call_local", "reliable")
func _beaten_back(pid: int, weak: int) -> void:
	sfx.play("win")
	if undertow_week():
		world.undertow.hurt()
		hud.splat()
	else:
		world.heron.hurt()
		beak_left = 0.0
	hud.toast("%s beat back %s!  +60 coins" % ["You" if is_me(pid) else who(pid), boss_name()], 2)
	hud.toast("It will be %d weaker on the last day of the week" % weak, 0)


@rpc("authority", "call_local", "reliable")
func _boss_hit(pid: int, left: int) -> void:
	sfx.play("roar", 1.0 + randf() * 0.2)
	if undertow_week():
		world.undertow.hurt()
		hud.splat()
	elif foe() == 2:
		world.heron.hurt()
		# Every hit shakes it loose, so each hook has to be earned with another dodge.
		beak_left = minf(beak_left, 0.5)
	else:
		world.angler.hurt()
	var me: Node3D = my_player()
	if me != null:
		me.shake = 0.7
	if left > 0:
		hud.toast(["%s dragged it lower! %d to go", "%s tore a hold loose! %d to go", "%s bent the beak! %d to go"][maxi(foe(), 0)] % ["You" if is_me(pid) else who(pid), left], 2)


# ------------------------------------------------------------------ local bits

func is_me(pid: int) -> bool:
	return pid == multiplayer.get_unique_id()


func who(pid: int) -> String:
	var row: Array = stats_of(pid)
	return str(row[0]) if row.size() > 0 else "Someone"


func bait_held_by(pid: int) -> Dictionary:
	for bid: int in views:
		if int(views[bid].holder) == pid:
			return views[bid]
	return {}


## True when a dangling prize is close enough to grab.
func bait_near(pos: Vector3) -> bool:
	for bid: int in views:
		var goal: Vector3 = views[bid].goal
		if int(views[bid].phase) == HANG and goal.distance_to(pos + Vector3(0, 1.2, 0)) < 2.8:
			return true
	return false


func _home_spot(pid: int) -> Vector3:
	var row: Array = stats_of(pid)
	var a: float = (int(row[1]) if row.size() > 1 else 0) * PI * 0.5 + 0.4
	if phase == "dream":
		return Vector3(sin(a) * 6.0, -290.0, -27.0 + cos(a) * 3.0)
	if phase == "vault":
		return Vector3(sin(a) * 13.0, World.Piggy.FLOOR_Y + 0.6, cos(a) * 13.0)
	return Vector3(sin(a) * 4.5, 1.2, cos(a) * 4.5)


func _check_my_trophies() -> void:
	var row: Array = stats_of(multiplayer.get_unique_id())
	if row.size() < 12:
		return
	if int(row[5]) > 0:
		trophy("hero")
	if int(row[10]) > 0 and int(row[11]) > 0:
		trophy("dressed")


func has_trophy(key: String) -> bool:
	return journal.has("_trophies") and journal["_trophies"].has(key)


## Trophies belong to this computer and stay between runs.
func trophy(key: String) -> void:
	if has_trophy(key):
		return
	if not journal.has("_trophies"):
		journal["_trophies"] = {}
	journal["_trophies"][key] = true
	_save_journal()
	sfx.play("win", 1.3)
	hud.show_trophy(key)


# ------------------------------------------------------------------ settings

func _load_prefs() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load("user://settings.cfg") != OK:
		return
	for key: String in prefs:
		var value: Variant = file.get_value("prefs", key, prefs[key])
		if typeof(value) == typeof(prefs[key]):
			prefs[key] = value
	# Older settings only knew high and low.
	if not file.has_section_key("prefs", "detail") and not bool(file.get_value("prefs", "high", true)):
		prefs.detail = 0


func set_pref(key: String, value: Variant) -> void:
	prefs[key] = value
	apply_prefs()
	var file: ConfigFile = ConfigFile.new()
	for each: String in prefs:
		file.set_value("prefs", each, prefs[each])
	file.save("user://settings.cfg")


func apply_prefs() -> void:
	sfx.set_volume("Sounds", prefs.sound)
	sfx.set_volume("Music", prefs.music)
	sfx.set_volume("Voice", prefs.voice)
	if world.detail != int(prefs.detail):
		world.set_quality(clampi(int(prefs.detail), 0, 2))
	# Below full sharpness the 3D part is drawn smaller and scaled up. Words and buttons stay crisp.
	get_viewport().scaling_3d_scale = clampf(prefs.sharp, 0.5, 1.0)
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if prefs.sharp < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	var full_now: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full_now != bool(prefs.full):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if prefs.full else DisplayServer.WINDOW_MODE_WINDOWED)


func _load_journal() -> void:
	if not FileAccess.file_exists("user://journal.json"):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://journal.json"))
	if data is Dictionary:
		journal = data


## The furthest day reached on each difficulty.
func best_day(diff: int) -> int:
	var best: Dictionary = journal.get("_best", {})
	return int(best.get(str(diff), 0))


func _write_best() -> void:
	var diff: int = crew.diff
	if deep_sea() or int(crew.day) <= best_day(diff):
		return
	var best: Dictionary = journal.get("_best", {})
	best[str(diff)] = int(crew.day)
	journal["_best"] = best
	_save_journal()


func _save_journal() -> void:
	var file: FileAccess = FileAccess.open("user://journal.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(journal))


## Returns true the first time this kind is caught.
func _write_journal(fish_name: String, kg: float) -> bool:
	var fresh: bool = not journal.has(fish_name)
	var row: Array = [0, 0.0] if fresh else journal[fish_name]
	journal[fish_name] = [int(row[0]) + 1, maxf(float(row[1]), kg)]
	_save_journal()
	return fresh


func _make_bait(kind: int) -> Node3D:
	var root: Node3D = Node3D.new()
	var prize: Node3D = Node3D.new()
	root.add_child(prize)
	match kind:
		0:
			var donut: MeshInstance3D = Kit.add(prize, Kit.ring(0.2, 0.55), Color(0.85, 0.55, 0.28), Vector3.ZERO)
			donut.rotation.x = PI * 0.5
			var icing: MeshInstance3D = Kit.add(prize, Kit.ring(0.22, 0.53), Color(1.0, 0.5, 0.7), Vector3(0, 0, -0.05), 0.4)
			icing.rotation.x = PI * 0.5
			for i in 12:
				var a: float = TAU * i / 12.0
				Kit.add(prize, Kit.ball(0.03), [Color(1, 1, 0.5), Color(0.5, 1, 0.9), Color(1, 1, 1)][i % 3], Vector3(cos(a) * 0.38, sin(a) * 0.38, -0.2), 0.8)
		1:
			Kit.add(prize, Kit.box(Vector3(0.8, 0.42, 0.52)), Color(0.5, 0.28, 0.15), Vector3(0, -0.1, 0))
			var lid: CylinderMesh = Kit.tube(0.26, 0.26, 0.8)
			var top: MeshInstance3D = Kit.add(prize, lid, Color(0.56, 0.32, 0.17), Vector3(0, 0.1, 0))
			top.rotation.z = PI * 0.5
			for x: float in [-0.3, 0.0, 0.3]:
				var band: MeshInstance3D = Kit.add(prize, Kit.tube(0.275, 0.275, 0.07), Color(1.0, 0.8, 0.3), Vector3(x, 0.1, 0), 0.5)
				band.rotation.z = PI * 0.5
			Kit.add(prize, Kit.box(Vector3(0.14, 0.18, 0.05)), Color(1.0, 0.85, 0.4), Vector3(0, 0.05, -0.28), 1.2)
		2:
			var gem: MeshInstance3D = Kit.add(prize, Kit.lathe([Vector2(0.01, -0.5), Vector2(0.42, 0.05), Vector2(0.3, 0.25), Vector2(0.01, 0.27)], 8), Color(0.4, 1.0, 0.85), Vector3.ZERO, 1.1)
			gem.rotation.z = 0.15
		_:
			var claw: MeshInstance3D = Kit.add(prize, Kit.ring(0.3, 0.42), Color(0.8, 0.82, 0.9), Vector3.ZERO, 0.3)
			claw.rotation.x = PI * 0.5
	var line: MeshInstance3D = Kit.add(root, Kit.tube(0.03, 0.03, 40.0), Color.WHITE, Vector3(0, 20.5, 0), 1.0)
	line.name = "Line"
	Kit.no_shadow(line)
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.85, 0.5)
	glow.light_energy = 1.8
	glow.omni_range = 6.0
	root.add_child(glow)
	root.add_child(Kit.particles(14, 1.4, Color(1.0, 0.9, 0.5, 0.9), 0.09, Vector3(0.5, 0.5, 0.5), Vector2(0.1, 0.4), Vector3.ZERO, 3.0))
	return root
