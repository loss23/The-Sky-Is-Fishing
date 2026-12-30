extends SceneTree
## A robot plays through the whole game so script errors show up before a build goes out.
## Run it from the project folder: godot --headless --path . -s extras/tests/tour.gd
## Any line starting with FAIL, or a SCRIPT ERROR in the output, stops the Windows build.

const Kit := preload("res://scripts/kit.gd")
const Ship := preload("res://scripts/ship.gd")

const DEEP_SCENES: Array[String] = ["voyage", "dream", "slept", "first_light"]

var main: Node
var fails: int = 0


func _initialize() -> void:
	_tour.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		fails += 1


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


## Lets things run for a while, with scenes skipped and the angler kept alive.
func _live(seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if main.cut != "":
			main.skip_cut()
		for pid: int in main._srv:
			main._srv[pid].hp = 100.0
			main._srv[pid].food = 100.0
			main._srv[pid].warm = 100.0
			main._srv[pid].air = 100.0
		await physics_frame


func _tap(action: String, seconds: float = 0.08) -> void:
	Input.action_press(action)
	await _wait(seconds)
	Input.action_release(action)
	await _wait(0.08)


func _tour() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await _wait(3.0)
	for intro in main.find_children("*", "", false, false):
		if intro.has_signal("finished") and intro.has_method("_finish"):
			intro._finish()
	await _wait(1.0)
	main.choose_deep(true)
	_check(main.map_choice == Kit.DEEP_MAP, "anybody can pick the deep sea")
	main.choose_deep(false)
	main.start_solo("Robot")
	await _live(2.0)
	await _lean("the harbour", 700)
	_check(main.phase == "day", "a solo run starts")
	await _play()
	await _shops()
	await _run()
	await _scenes(false)
	for map in Kit.MAPS.size():
		main.leave()
		await _wait(0.4)
		main.map_choice = map
		main.start_solo(["Robot", "Oink", "Robot"][mini(map, 2)])
		await _live(4.0)
		_check(main.phase == "day", "map %d starts" % map)
		if main.deep_sea():
			await _shops()
			await _scenes(true)
			await _ship()
			await _weather()
			await _wilds()
			await _yard()
			await _harm()
			await _sail_far()
			_voices()
	_check(main.deep_sea(), "the last map is the deep sea")
	await _sail_deep()
	main.leave()
	await _wait(1.0)
	_check(main.phase == "menu", "back to the menu")
	print("TOUR DONE, %d failed" % fails)
	quit(1 if fails > 0 else 0)


## Every key a player can press, on land and in the water.
func _play() -> void:
	var me: Node3D = main.my_player()
	for first: bool in [false, true]:
		main.set_pref("first", first)
		for action: String in ["forward", "back", "left", "right", "jump", "sprint", "dive", "throw", "cook", "grab", "tool"]:
			if InputMap.has_action(action):
				await _tap(action, 0.25)
	main.set_pref("first", false)
	var out: Vector3 = me.global_position
	out = Vector3(out.x, 0, out.z).normalized() * 20.0
	main.ask_cast(out)
	await _live(12.0)
	main.ask("cancel", 0)
	me.teleport(Vector3(0, -1.5, 27.0))
	await _live(3.0)
	main.toggle_bag(true)
	await _live(0.5)
	main.toggle_bag(false)
	main.hud.toggle_journal()
	await _live(0.5)
	main.hud.close_journal()


## No hooks, lightning, gulls or surprises for a while. Those are fair in the game, but not while testing something else.
func _calm() -> void:
	main._srv_clear_lake(true)
	main._bait_t = 500.0
	main._mark_t = 500.0
	main._gull_t = 500.0
	main._event_t = 500.0
	main._shark_rest = 500.0
	main.wilds.clear()
	main.wilds._raid_t = 900.0
	main.wilds._bottle_t = 900.0
	main.wilds._whale_t = 900.0
	main.wilds._storm_t = 900.0


func _shops() -> void:
	var me: Node3D = main.my_player()
	var shop: Node = main.hud._shop
	main.crew.wallet = 900000
	for which in main.world.stores.size():
		var row: Array = Kit.store_row(which)
		_calm()
		me.teleport(main.world.stores[which])
		await _live(0.4)
		_check(main.near_store(me.global_position) == which, "%s: standing at the counter" % row[0])
		if which == 0:
			for kind: int in [1, 4, 20, 21]:
				main.pack.srv_add(1, kind, 30, 2.0)
			await _live(0.5)
		main.press_use()
		await _live(0.6)
		_check(shop.is_open(), "%s: E opens it" % row[0])
		if which == 0:
			_check(shop._list.size() == main.pack.items.size() and shop._list.size() >= 4, "FISH MARKET: shows the bag")
			var had: int = main.pack.items.size()
			shop._press_buy()
			await _live(0.6)
			_check(main.pack.items.size() == had - 1, "FISH MARKET: sells one fish")
			shop._all.pressed.emit()
			await _live(0.6)
			_check(main.pack.items.is_empty(), "FISH MARKET: sells the rest")
		else:
			_check(shop._list.size() == row[4].size() and shop._slots.size() == row[4].size(), "%s: everything is on the shelf" % row[0])
			for i in shop._slots.size():
				var b: Button = shop._slots[i].button
				var box: Rect2 = Rect2(b.position, b.size)
				_check(Rect2(-20, -20, 716, 496).encloses(box) and box.size.x > 40.0, "%s: item %d can be clicked" % [row[0], i])
			for i in row[4].size():
				var entry: Dictionary = shop._list[i]
				var before: int = int(main.crew.wallet)
				shop._point(i)
				shop._pick(entry.key)
				await _live(0.2)
				_check(shop._model != null and shop._name.text == entry.name, "%s: picks %s" % [row[0], entry.name])
				if entry.can:
					shop._press_buy()
					await _live(0.4)
					_check(int(main.crew.wallet) < before, "%s: buys %s" % [row[0], entry.name])
		main.toggle_bag(false)
		await _live(0.4)
		_check(not shop.is_open(), "%s: closes" % row[0])
	# Try each tool now that they're all owned.
	for kind in range(1, Kit.TOOLS.size()):
		main._srv[1].tool = kind
		main._dirty = true
		await _live(0.3)
		await _tap("tool", 0.5)
	await _live(1.0)
	await _radio()


## Round the dial, and that every station has something on.
func _radio() -> void:
	var radio: Node = main.radio
	main._srv[1].tool = 9
	main._dirty = true
	radio.clear()
	main.sfx.set_mood("calm")
	await _live(0.4)
	var count: int = radio.STATIONS.size()
	for station in range(1, count + 1):
		radio.turn()
		await _live(0.4)
		_check(int(radio.dials.get(1, 0)) == station, "RADIO: the dial finds %s" % radio.title(station))
		if station == radio.YOURS:
			break
		var show: Array = radio._show_of(station)
		_check(show.size() - 1 == radio.STATIONS[station - 1][2].size(), "RADIO: %s has all %d parts of its show" % [radio.title(station), show.size() - 1])
		_check(float(show[show.size() - 1]) > 60.0, "RADIO: which lasts %d seconds" % int(show[show.size() - 1]))
		# Wherever the clock has got to, skip to the middle of something.
		radio._ahead = float(show[0][1]) + 1.0 - station * 71.0 - Time.get_ticks_msec() * 0.001
		await _live(0.4)
		var box: Dictionary = radio._sets.get(1, {})
		_check(not box.is_empty() and box.player.playing and box.stream == show[0][0], "RADIO: and it plays (%s)" % [radio.playing()])
	_check(main.has_trophy("tuned"), "RADIO: every station heard")
	_check(radio._hush > 0.9 and main.sfx._music.volume_db < -40.0, "RADIO: the game's own music makes way")
	DirAccess.make_dir_recursive_absolute(radio.MINE)
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://extras/tests/beep.mp3"), ProjectSettings.globalize_path(radio.MINE + "/a beep.mp3"))
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://radio/lofi_1.ogg"), ProjectSettings.globalize_path(radio.MINE + "/b song.ogg"))
	radio.look_for_songs()
	await _live(0.4)
	_check(radio.playing()[1] == "a beep" and radio._sets[1].player.playing, "RADIO: plays an MP3 of yours (%s)" % [radio.playing()])
	await _live(3.0)
	_check(radio.playing()[1] == "b song" and radio._sets[1].player.playing, "RADIO: then an OGG (%s)" % [radio.playing()])
	for file: String in ["/a beep.mp3", "/b song.ogg"]:
		DirAccess.remove_absolute(radio.MINE + file)
	radio.turn()
	await _live(1.2)
	_check(radio.playing().is_empty() and radio._sets.is_empty() and main.sfx._music.volume_db > -14.0, "RADIO: and off")
	# It has to keep going in your pocket.
	radio.turn()
	main._srv[1].tool = 0
	main._dirty = true
	await _live(0.5)
	_check(not radio.playing().is_empty(), "RADIO: plays on when it's put away")
	radio.clear()


## Three weeks, one day at a time, ending in free play.
func _run() -> void:
	var guard: int = 0
	while guard < 60 and not main.free_play():
		guard += 1
		await _live(1.6)
		if main.phase == "day":
			main.crew.banked = main.crew.quota
			main.time_left = 0.05
		elif main.phase == "boss":
			await _live(8.0)
			main.crew.boss = 0
			main.time_left = 0.05
		elif main.phase == "shop":
			main.ask("ready", 0)
		elif main.phase == "won":
			await _live(3.0)
			main.srv_endless()
		elif main.phase == "lost":
			break
		await _live(0.6)
	_check(main.free_play(), "all three weeks can be won (day %d, %s)" % [int(main.crew.day), main.phase])
	if main.phase == "shop":
		main.ask("ready", 0)
	await _live(3.0)
	for which in [1, 2, 3]:
		main.crew.call = which
		main.ask("call", 0)
		await _live(4.0)
		_check(main.phase == "boss", "boss lure %d works" % which)
		main.crew.boss = 0
		main.time_left = 0.05
		await _live(3.0)
	main._srv_open_vault()
	await _live(8.0)
	main.time_left = 0.05
	await _live(6.0)
	_check(main.phase == "day", "the vault lets you out again (%s)" % main.phase)


## Every cutscene, watched rather than skipped. Some only ever happen in the deep sea.
func _scenes(deep: bool) -> void:
	var text: String = FileAccess.get_file_as_string("res://scripts/cutscene.gd")
	text = text.substr(text.find("func _write("))
	var finder: RegEx = RegEx.create_from_string("(?m)^\\t\\t\"(\\w+)\":$")
	Engine.time_scale = 4.0
	for hit: RegExMatch in finder.search_all(text):
		var scene: String = hit.get_string(1)
		if DEEP_SCENES.has(scene) != deep:
			continue
		main._play_cut(scene)
		_check(main.cut == scene, "scene %s plays" % scene)
		for shot: Dictionary in main.director._shots:
			var line: Array = main.director.split(shot.get("words", ""))
			if line[1] != "":
				_check(main.voice.length_of(line[0], line[1]) > 0.3, "voice: %s" % line[1])
		var until: int = Time.get_ticks_msec() + 20000
		while main.cut != "" and Time.get_ticks_msec() < until:
			await process_frame
		if main.cut != "":
			main._finish_cut()
		await process_frame
	Engine.time_scale = 1.0


## Walks one step at a time toward a place on the ship, the way a held key would.
func _stroll(me: Node3D, to: Vector3, seconds: float = 6.0) -> void:
	for i in int(seconds * 60.0):
		var way: Vector3 = Vector3(to.x - me.deck_pos.x, 0, to.z - me.deck_pos.z)
		if way.length() < 0.12:
			return
		var step: Array = Ship.walk(me.deck_pos, way.normalized() * minf(5.0, way.length() * 60.0), 0.0, me._standing, 1.0 / 60.0)
		me.deck_pos = step[0]
		me._standing = step[2]
		if i % 6 == 0:
			await physics_frame


## All over the big boat: aboard, at the wheel, down below, and over the side.
func _ship() -> void:
	_calm()
	var me: Node3D = main.my_player()
	var b: Dictionary = main.boats[0]
	_check(Ship.is_ship(int(b.type)), "the deep sea starts you with a ship")
	_check(not main.world.boat_blocked(b.pos, b.yaw, 1.0, Kit.BOATS[int(b.type)][8], true), "she isn't moored on top of anything")
	me.teleport(main.from_boat(0, Vector3(-4.6, 0.9, 6.0)))
	await _live(0.2)
	_check(main.near_boat(me.global_position) == 0, "she's in reach from beside the hull")
	main.press_use()
	await _live(1.2)
	_check(me.on_ship and me.afoot and absf(me.deck_pos.y - Ship.DECK) < 0.05, "E puts you on deck, on your feet (%s)" % me.deck_pos)
	await _stroll(me, Vector3(-2.2, 0, 7.05))
	await _stroll(me, Vector3(0, 0, 7.05))
	_check(Ship.indoors(me.deck_pos) and not Ship.below(me.deck_pos), "the wheelhouse door lets you in (%s)" % me.deck_pos)
	await _stroll(me, Vector3(0, 0, 6.4))
	await _live(0.3)
	_check(Ship.at_wheel(me.deck_pos), "you can reach the wheel")
	main.press_use()
	await _live(0.5)
	_check(me.driving, "E takes the wheel")
	var from: Vector3 = b.pos
	for i in 240:
		main.drive(0, 1.0 / 60.0, 1.0, 0.25)
		if i % 4 == 0:
			await physics_frame
	_check(b.pos.distance_to(from) > 12.0, "she sails (%.0f m)" % b.pos.distance_to(from))
	await _live(0.4)
	_check(main.on_boat(0, me.global_position).distance_to(me.deck_pos) < 0.6, "you stay put on board while she moves")
	main.press_use()
	await _live(0.4)
	_check(me.afoot and me.on_ship, "E leaves the wheel without leaving the ship")
	await _stroll(me, Vector3(0, 0, 7.05))
	await _stroll(me, Vector3(2.2, 0, 7.05))
	await _stroll(me, Vector3(2.2, 0, 3.6))
	await _stroll(me, Vector3(0, 0, 3.6))
	_check(absf(me.deck_pos.x) < 0.2 and me.deck_pos.y > Ship.DECK - 0.05, "round to the top of the stairs (%s)" % me.deck_pos)
	await _stroll(me, Vector3(0, 0, -2.2 + 1.2))
	_check(Ship.below(me.deck_pos) and absf(me.deck_pos.y - Ship.HOLD) < 0.05, "the stairs take you down into the hull (%s)" % me.deck_pos)
	await _live(0.8)
	_check(me._inside, "the view goes first person down there")
	var home: Vector3 = me.deck_pos
	for way: Vector3 in [Vector3(9, 0, -1), Vector3(-9, 0, -1), Vector3(0.5, 0, -30), Vector3(1.4, 0, 30)]:
		me.deck_pos = home
		await _stroll(me, way, 5.0)
		_check(absf(me.deck_pos.x) < Ship.half_at(me.deck_pos.z, Ship.HOLD) and absf(me.deck_pos.z) < 8.4 and me.deck_pos.y > Ship.HOLD - 0.05, "the hull keeps you in (%s)" % me.deck_pos)
	me.deck_pos = home
	await _stroll(me, Vector3(1.75, 0, -1.0))
	await _stroll(me, Vector3(1.75, 0, 3.4))
	await _stroll(me, Vector3(-0.7, 0, 3.6))
	await _live(0.3)
	_check(Ship.by_stove(me.deck_pos) and main.cozy(me.global_position), "past the stairs to the stove (%s)" % me.deck_pos)
	main.pack.srv_add(1, 2, 20, 1.0)
	main._srv[1].food = 40.0
	main.ask("cook", 0)
	await physics_frame
	await physics_frame
	_check(float(main._srv[1].food) > 45.0, "you can cook on it (%.0f)" % float(main._srv[1].food))
	await _stroll(me, Vector3(1.75, 0, 3.4))
	await _stroll(me, Vector3(1.75, 0, -1.0))
	await _stroll(me, Vector3(0, 0, -1.0))
	await _stroll(me, Vector3(0, 0, 3.4))
	_check(absf(me.deck_pos.y - Ship.DECK) < 0.05, "and back up (%s)" % me.deck_pos)
	await _stroll(me, Vector3(2.0, 0, 3.4))
	await _stroll(me, Vector3(2.0, 0, -1.0))
	await _stroll(me, Vector3(0.77, 0, -3.2))
	await _stroll(me, Vector3(0.77, 0, -5.8))
	_check(me.deck_pos.z < -5.0, "the foredeck is open (%s)" % me.deck_pos)
	await _life(me)
	me.deck_pos = Vector3(1.9, Ship.DECK, -1.2)
	await _stroll(me, Vector3(9, 0, -1.5), 2.0)
	_check(not Ship.outside(me.deck_pos) and me.on_ship, "the bulwark stops you (%s)" % me.deck_pos)
	main.ask_cast(main.from_boat(0, Vector3(16, 0, -1.5)))
	await _live(0.5)
	_check(main._srv[1].fs == "waiting", "you can fish over the side (%s)" % main._srv[1].fs)
	main.ask("cancel", 0)
	me.deck_pos = Vector3(3.6, Ship.DECK + 0.8, 1.0)
	await _live(1.6)
	_check(not me.seated and me.swimming(), "over the side is over the side (%s)" % me.global_position)
	me.teleport(main.from_boat(0, Vector3(0.5, 0.0, 2.0)))
	await _live(0.4)
	var outside: Vector3 = main.on_boat(0, me.global_position)
	_check(absf(outside.x) > Ship.half_at(outside.z, 0.8), "you can't swim through the hull (%s)" % outside)
	me.teleport(main.from_boat(0, Vector3(2.0, 6.0, -1.0)))
	await _live(1.6)
	_check(me.on_ship and me.deck_pos.y > Ship.DECK - 0.1, "drop onto the deck and you're aboard (%s)" % me.deck_pos)
	await _tap("forward", 0.6)
	await _tap("jump", 0.4)
	_check(me.on_ship, "keys walk you about")
	await _stroll(me, Vector3(2.4, 0, 0.0))
	main.press_use()
	await _live(0.5)
	_check(not me.seated, "E at the side climbs off")


## Sitting, warming up, music, the radio, and a night's sleep.
func _life(me: Node3D) -> void:
	for i in Ship.SPOTS.size():
		var spot: Array = Ship.SPOTS[i]
		me.deck_pos = Ship.rise_spot(i) if spot[0] == "sit" or spot[0] == "sleep" else spot[1]
		_check(Ship._free(me.deck_pos), "there's room to stand by spot %d, %s (%s)" % [i, spot[0], me.deck_pos])
		await _live(0.15)
		var what: Array = Ship.action(me.deck_pos, [])
		_check(not what.is_empty() and what[0] == spot[0], "E does %s at spot %d (%s)" % [spot[0], i, what])
	me.deck_pos = Ship.rise_spot(1)
	await _live(0.2)
	main.press_use()
	await _live(0.5)
	_check(me.resting >= 0 and Ship.SPOTS[me.resting][0] == "sit", "E sits you down at the table")
	main._srv[1].warm = 50.0
	main.ask("cheers", 0)
	_check(float(main._srv[1].warm) > 55.0, "a mug warms you up")
	main.press_use()
	await _live(0.4)
	_check(me.resting < 0 and Ship._free(me.deck_pos), "and E gets you up")
	me.deck_pos = Ship.SPOTS[13][1]
	await _live(0.2)
	main.press_use()
	await _live(0.5)
	_check(main.gramophone, "the gramophone plays")
	main.press_use()
	await _live(0.3)
	_check(not main.gramophone, "and stops")
	me.deck_pos = Ship.SPOTS[14][1]
	await _live(0.2)
	main.press_use()
	await _live(0.3)
	_check(float(main.voyage.speech[2]) > 1.0 and str(main.voyage.speech[0]).begins_with("Nell"), "Nell answers the radio")
	me.deck_pos = Ship.HEARTH + Vector3(0, 0, 1.3)
	await _live(0.2)
	_check(main.cozy(me.global_position), "the fire on deck warms you")
	me.deck_pos = Ship.rise_spot(9)
	await _live(0.2)
	var day: int = int(main.crew.day)
	main.press_use()
	await _live(5.5)
	_check(int(main.crew.day) == day + 1, "sleep takes you to the next day (%d to %d)" % [day, int(main.crew.day)])
	_check(me.on_ship and me.resting < 0, "and you wake up aboard")
	_calm()


## Every kind of weather, and what it does to the water.
func _weather() -> void:
	var out: Vector3 = Vector3(0, 0, 0)
	var sea: Node3D = main.world.ocean
	# Somewhere with no land near it.
	for i in 400:
		out = Vector3(randf_range(-1500.0, 1500.0), 0, randf_range(-1500.0, 1500.0))
		if out.length() > 500.0 and sea.isles_near(out, 110.0).is_empty():
			break
	var me: Node3D = main.my_player()
	var high: Dictionary = {}
	for kind: String in main.weather.NEXT:
		_check(main.voice.length_of("Nell", main.weather.RADIO[kind]) > 0.3, "voice: %s" % main.weather.RADIO[kind])
		main.weather._change(kind, "calm", false)
		main.world.rough = main.world._rough_goal
		me.teleport(out + Vector3(0, 0.5, 0))
		await _live(0.8)
		var most: float = 0.0
		for i in 200:
			most = maxf(most, absf(main.world.level_at(out.x + i * 1.7, out.z + i * 0.9)))
		high[kind] = most
	_check(high.gale > high.squall and high.squall > high.breeze and high.breeze > high.calm and high.gale > 1.1, "worse weather, bigger waves (%s)" % high)
	main.weather._change("gale", "calm", false)
	main.world.rough = main.world._rough_goal
	_check(absf(main.world.level_at(10.0, 5.0)) < 0.01, "the harbour stays quiet")
	var b: Dictionary = main.boats[0]
	b.pos = out
	b.view = out
	var low: float = 9.0
	var top: float = -9.0
	for i in 420:
		await physics_frame
		var y: float = main.world.boat_frame(0).origin.y
		low = minf(low, y)
		top = maxf(top, y)
	_check(top - low > 0.5, "the ship rides them (%.1f m)" % (top - low))
	me.teleport(out + Vector3(30, 0, 0))
	await _live(2.5)
	var gap: float = me.global_position.y - me.sea_here()
	_check(gap > -1.9 and gap < -0.3, "so do swimmers (%.1f)" % gap)
	main.weather._change("calm", "breeze", true)
	main.world.rough = 0.1


## Pirates, leaks, the net, cargo, treasure and whales.
func _wilds() -> void:
	_calm()
	var wilds: Node3D = main.wilds
	var sea: Node3D = main.world.ocean
	var me: Node3D = main.my_player()
	var b: Dictionary = main.boats[0]
	var out: Vector3 = Vector3(700, 0, 0)
	for i in 900:
		out = Vector3(randf_range(-1500.0, 1500.0), 0, randf_range(-1500.0, 1500.0))
		if out.length() > 500.0 and sea.isles_near(out, 90.0).is_empty() and main.world.height(out.x, out.z) < -16.0:
			break
	b.pos = out
	b.view = out
	me.teleport(out + Vector3(0, 9.0, 0))
	await _live(0.3)
	me.teleport(main.from_boat(0, Vector3(2.0, 6.0, -1.0)))
	await _live(1.8)
	_check(me.on_ship, "aboard, a long way out")
	for guess in 8:
		if wilds.srv_raise(0):
			break
	_check(not wilds.raider.is_empty() and wilds._raider_node != null, "pirates turn up")
	wilds._shoot_t = 900.0
	var far: float = wilds.raider.pos.distance_to(b.pos)
	await _live(7.0)
	_check(wilds.raider.pos.distance_to(b.pos) < far - 20.0, "they come after you (%.0f to %.0f m)" % [far, wilds.raider.pos.distance_to(b.pos)])
	for i in 150:
		wilds._srv_raid(0.1)
	var ring: float = wilds.raider.pos.distance_to(b.pos)
	_check(ring > 12.0 and ring < 48.0, "and circle (%.0f m)" % ring)
	me.deck_pos = Ship.SPOTS[16][1]
	await _live(0.2)
	main.press_use()
	await _live(0.4)
	_check(me.resting == 16, "E mans the cannon (%d)" % me.resting)
	_check(wilds.aim_point().is_finite(), "the cannon has something to aim at")
	var hp: int = wilds.raider.hp
	wilds._req_shot.rpc_id(1, main.from_boat(0, Vector3(-30, 0, -2)))
	_check(wilds._balls.is_empty(), "it won't fire through your own ship")
	var purse: int = int(main.crew.wallet)
	main.crew.quests[15] = 0
	for shot in 20:
		if wilds.raider.is_empty():
			break
		wilds.raider.pos = main.from_boat(0, Vector3(32, 0, -2))
		wilds._req_shot.rpc_id(1, wilds.raider.pos)
		await _live(1.7)
	_check(wilds.raider.is_empty() and int(main.crew.wallet) > purse + 100, "%d hits sink them, for %d coins" % [hp, int(main.crew.wallet) - purse])
	_check(main.voyage.is_done(15), "Jo hears about it")
	main.press_use()
	await _live(0.4)
	_check(me.resting < 0 and Ship._free(me.deck_pos), "E steps away from the cannon (%s)" % me.deck_pos)
	main.crew.quests.clear()
	main.crew.chart = {}
	for which in wilds.LEAKS.size():
		var hole: Vector3 = wilds.leak_at(which)
		var stand: Vector3 = Vector3(hole.x, Ship.HOLD, hole.z)
		for i in 60:
			if Ship._free(stand):
				break
			stand.x -= 0.05 * signf(hole.x)
		_check(Ship._free(stand) and Vector2(stand.x - hole.x, stand.z - hole.z).length() < 1.4, "you can get at leak %d (%s)" % [which, stand])
	wilds.srv_hole(0)
	wilds.hulls[0].water = 30.0
	_check(wilds.drag(0) < 0.9, "water aboard slows her down")
	var bad: int = wilds.hulls[0].holes.keys()[0]
	var by: Vector3 = wilds.leak_at(bad)
	me.deck_pos = Vector3(by.x - 0.55 * signf(by.x), Ship.HOLD, by.z)
	await _live(0.3)
	_check(wilds._holds.has(0) and wilds._holds[0].jets.size() == 1, "the leak shows")
	for i in 3:
		main.press_use()
		await _live(0.3)
	_check(wilds.hulls[0].holes.is_empty(), "three taps patch it")
	await _live(6.0)
	_check(not wilds.hulls.has(0), "and the pumps do the rest")
	wilds._raider_up.rpc("The Test Trotter", 5, 5, b.pos + Vector3(40, 0, 0), 0.0)
	wilds._srv_their_shot(0, 40.0)
	_check(wilds._balls.size() == 1, "they shoot back")
	await _live(2.2)
	wilds.srv_hole(0)
	wilds.hulls[0].water = 99.9
	purse = int(main.crew.wallet)
	await _live(0.6)
	_check(wilds.raider.is_empty() and int(main.crew.wallet) < purse and int(main.crew.wallet) >= purse - 150, "a full hold costs you (%d)" % (purse - int(main.crew.wallet)))
	wilds.hulls.clear()
	me.deck_pos = Ship.SPOTS[17][1]
	await _live(0.2)
	main.press_use()
	await _live(0.4)
	_check(not wilds.net.is_empty() and wilds._net_node != null, "E lowers the net")
	me.deck_pos = Ship.HELM
	await _live(0.2)
	main.press_use()
	await _live(0.4)
	for i in 120:
		b.speed = 5.0
		await physics_frame
	_check(float(wilds.net.get("fill", 0.0)) > 2.0, "it fills as you sail (%s)" % wilds.net)
	main.press_use()
	await _live(0.4)
	wilds.net.fill = 78.0
	main.pack.srv_clear(1)
	me.deck_pos = Ship.SPOTS[17][1]
	await _live(0.2)
	main.press_use()
	await _live(0.4)
	_check(wilds.net.is_empty() and main._srv[1].items.size() == 7, "and comes up full of fish (%d)" % main._srv[1].items.size())
	main.crew.chart = {}
	wilds._set_bottle.rpc(main.from_boat(0, Vector3(5.0, 0, 0)))
	await _live(0.5)
	_check(wilds.bottle == Vector3.INF, "sailing over a bottle picks it up")
	main.crew.chart = {}
	_check(wilds.srv_call_whale(b.pos, true), "a whale comes by")
	if not wilds.whale.is_empty():
		_check(wilds.whale_spot(wilds.whale, 22.0)[0].y > 4.0, "it jumps")
		wilds.whale.age = 34.0
		await _live(0.4)
		purse = int(main.crew.wallet)
		main.ask("whale", 0)
		main.ask("whale", 0)
		_check(int(main.crew.wallet) == purse + 220, "one photo, one payment (%d)" % (int(main.crew.wallet) - purse))
	main.ask("overboard", 0)
	await _live(0.5)
	_check(wilds._srv_new_chart(out), "a bottle holds a map")
	if not wilds.chart().is_empty():
		var x: Vector3 = wilds.chart().pos
		me.teleport(x + Vector3(0.5, 0.6, 0))
		await _live(3.0)
		_check(wilds.near_cross(me.global_position), "the X is somewhere you can stand (%s)" % me.global_position)
		purse = int(main.crew.wallet)
		for i in 4:
			main.press_use()
			await _live(0.2)
		_check(wilds.chart().is_empty() and int(main.crew.wallet) > purse + 100, "four digs find it (%d coins)" % (int(main.crew.wallet) - purse))
	for isle: Dictionary in sea.isles_near(Vector3(3000, 0, 0), 900.0):
		if not isle.lived_in:
			continue
		await _to_board(isle)
		_check(wilds.near_board(me.global_position).get("key") == isle.key, "%s has a notice board (%s)" % [isle.name, wilds.hint(me.global_position)])
		main.press_use()
		await _live(0.4)
		var load_of: Dictionary = wilds.cargo()
		_check(not load_of.is_empty(), "it has work: %s" % load_of)
		if load_of.is_empty():
			break
		await _to_board(sea.cell_isle(load_of.key))
		purse = int(main.crew.wallet)
		main.press_use()
		await _live(0.4)
		_check(wilds.cargo().is_empty() and int(main.crew.wallet) == purse + int(load_of.pay), "and pays on delivery")
		break
	_calm()


## The shipwrights, and whether what they sell does anything.
func _yard() -> void:
	_calm()
	var wilds: Node3D = main.wilds
	var sea: Node3D = main.world.ocean
	var me: Node3D = main.my_player()
	var shop: Node = main.hud._shop
	var b: Dictionary = main.boats[0]
	var near: Dictionary = {}
	var far: Dictionary = {}
	for isle: Dictionary in sea.isles_near(Vector3.ZERO, 2500.0):
		var out: float = Vector2(isle.pos.x, isle.pos.z).length()
		if isle.lived_in and out < 930.0 and near.is_empty():
			near = isle
		if isle.lived_in and out > 1100.0 and far.is_empty():
			far = isle
	_check(not near.is_empty() and not far.is_empty(), "there are villages near and far")
	if near.is_empty() or far.is_empty():
		return
	main.crew.wallet = 900000
	for row: Array in Kit.SHIPYARD[4]:
		if row[0] == "up":
			main.crew.up[row[1]] = 0
	await _to_yard(near)
	_check(main.near_store(me.global_position) == Kit.YARD, "%s has a shipwright (%s)" % [near.name, me.global_position])
	main.crew.up["plate"] = 2
	_check(not main.ware_info("up", "plate", 1).can and main.ware_info("up", "guns", 1).can, "the last level takes a far yard")
	main._srv_shop(1, Kit.YARD * 100)
	_check(main.level("plate") == 2, "and the host agrees")
	main.crew.up["plate"] = 0
	await _to_yard(far)
	main.press_use()
	await _live(0.6)
	_check(shop.is_open() and shop._slots.size() == Kit.SHIPYARD[4].size(), "E opens the shipwright's counter")
	for i in shop._slots.size():
		var button: Button = shop._slots[i].button
		_check(Rect2(-20, -20, 716, 496).encloses(Rect2(button.position, button.size)) and button.size.x > 40.0, "SHIPWRIGHT: item %d can be clicked (%s %s)" % [i, button.position, button.size])
	for i in shop._list.size():
		var key: String = Kit.SHIPYARD[4][i][1]
		if Kit.SHIPYARD[4][i][0] != "up":
			b.pos = wilds.yard_spot(far) + Vector3(50, 0, 0)
			main.crew.wear = {0: 50.0}
			await _live(0.4)
			var had: int = int(main.crew.wallet)
			shop._pick(shop._list[i].key)
			shop._press_buy()
			await _live(0.4)
			_check(main.wear.left(0) >= 100.0 and int(main.crew.wallet) == had - 40, "SHIPWRIGHT: mends the ship for %d" % (had - int(main.crew.wallet)))
			continue
		for step in int(Kit.UPGRADES[key][3]):
			shop._pick(shop._list[i].key)
			await _live(0.15)
			shop._press_buy()
			await _live(0.35)
		_check(main.maxed(key), "SHIPWRIGHT: %s goes up to level %d" % [key, main.level(key)])
		_check(main.hud._art("up_" + key) != null, "SHIPWRIGHT: %s has a picture" % key)
	main.toggle_bag(false)
	await _live(0.5)
	var parts: Node = main.world._boats[0].get_node_or_null("Fittings")
	_check(parts != null and parts.get_child_count() == 2, "the ship wears all of it")
	_check(main.has_trophy("fitted"), "and that's a trophy")
	# Out to open water to try it.
	var spot: Vector3 = Vector3(700, 0, 0)
	for i in 900:
		spot = Vector3(randf_range(-1500.0, 1500.0), 0, randf_range(-1500.0, 1500.0))
		if spot.length() > 500.0 and sea.isles_near(spot, 90.0).is_empty() and main.world.height(spot.x, spot.z) < -16.0:
			break
	b.pos = spot
	b.view = spot
	me.teleport(spot + Vector3(0, 9.0, 0))
	await _live(0.3)
	me.teleport(main.from_boat(0, Vector3(2.0, 6.0, -1.0)))
	await _live(1.8)
	_check(me.on_ship, "aboard the finished ship")
	b.speed = 0.0
	for i in 80:
		main.drive(0, 0.05, 1.0, 0.0)
	_check(float(b.speed) > float(Kit.BOATS[int(b.type)][3]) * 1.3, "more sail is faster (%.1f)" % float(b.speed))
	var held: int = 0
	wilds.hulls.clear()
	for i in 60:
		wilds.hulls.clear()
		wilds._srv_knock(0)
		held += int(not wilds.hulls.has(0))
	_check(held > 20 and held < 52, "plating turns %d of 60 hits away" % held)
	wilds.hulls = {0: {"holes": {2: 3}, "water": 50.0}}
	await _live(2.0)
	_check(float(wilds.hulls[0].water) < 50.0, "the pump beats one leak (%.1f)" % float(wilds.hulls[0].water))
	wilds.hulls = {0: {"holes": {0: 3, 2: 3, 4: 3}, "water": 50.0}}
	await _live(1.0)
	_check(float(wilds.hulls[0].water) > 50.0, "but not three (%.1f)" % float(wilds.hulls[0].water))
	wilds.hulls = {}
	_check(is_equal_approx(wilds.reload(), 0.8), "the cannons load twice as fast")
	wilds._raider_up.rpc("The Test Trotter", 7, 7, main.from_boat(0, Vector3(40, 0, 0)), 0.0)
	wilds._srv_struck(1 + main.level("guns"))
	_check(int(wilds.raider.hp) == 4, "a heavy shot does three damage")
	wilds.raider.pos = main.from_boat(0, Vector3(0, 0, -13.0))
	wilds.raider.yaw = float(b.yaw) + PI * 0.5
	wilds._shoot_t = 900.0
	wilds._ram_t = 0.0
	b.speed = 9.0
	wilds._srv_raid(0.02)
	_check(int(wilds.raider.get("hp", 0)) == 1, "the ram bites (%s)" % wilds.raider.get("hp", "gone"))
	wilds._srv_leave("far")
	main.pack.srv_clear(1)
	var caught: int = main._srv[1].caught
	wilds._srv_empty(1, 100.0)
	_check(int(main._srv[1].caught) == caught + 20, "a full wide net is twenty fish")
	_check(is_equal_approx(main.hud._reach(), 1.8), "the crow's nest sees farther")
	for row: Array in Kit.SHIPYARD[4]:
		main.crew.up.erase(row[1])
	await _live(0.3)
	_check(main.world._boats[0].get_node("Fittings").get_child_count() == 0, "a plain ship is plain")
	main.ask("overboard", 0)
	await _live(0.4)
	_calm()


## Boats that hit things, things that hit boats, and lava.
func _harm() -> void:
	_calm()
	var wear: Node = main.wear
	var me: Node3D = main.my_player()
	var b: Dictionary = main.boats[0]
	main.crew.wear = {}
	# Straight at the nearest beach with the wheel lashed.
	var shore: Dictionary = {}
	for isle: Dictionary in main.world.ocean.isles_near(Vector3(700, 0, 700), 500.0):
		shore = isle
		break
	var from: Vector3 = shore.pos + Vector3(float(shore.size) + 60.0, 0, 0)
	b.pos = from
	b.view = from
	b.yaw = PI * 0.5
	me.teleport(from + Vector3(0, 9.0, 0))
	await _live(0.3)
	me.teleport(main.from_boat(0, Vector3(2.0, 6.0, -1.0)))
	await _live(1.8)
	me.deck_pos = Ship.HELM
	await _live(0.2)
	main.press_use()
	await _live(0.4)
	_check(int(b.seats[0]) == 1, "at the wheel for a crash")
	for i in 1500:
		main.drive(0, 0.04, 1.0, 0.0)
		if wear.left(0) < 100.0:
			break
	_check(wear.left(0) < 97.0 and wear.left(0) > 70.0, "running aground hurts her (%.0f%%)" % wear.left(0))
	wear.srv_harm(0, 500.0)
	_check(wear.left(0) <= 0.0 and int(b.seats[0]) == 1 and wear.pace(0) < 0.5, "a ship limps, but floats")
	await _live(0.4)
	_check(main.world._boats[0].get_node_or_null("Harm") != null, "and smokes")
	main.press_use()
	await _live(0.3)
	main.ask("overboard", 0)
	await _live(0.4)
	main.crew.wear = {}
	# A small one, borrowed for the test.
	me.teleport(Vector3(4, 1.0, 4))
	var fleet: Array = main.crew.fleet.duplicate()
	main.crew.fleet = [3, 0]
	main._srv_launch()
	await _live(0.5)
	var little: Vector3 = main.boats[1].pos
	main._srv_land_mark({"pos": little, "at": 0.0, "type": 0})
	_check(wear.left(1) < 80.0, "lightning hurts a boat (%.0f%%)" % wear.left(1))
	main.boats[1].seats[0] = 1
	main.boats[1].pos = little * 1.6
	wear.srv_harm(1, 90.0)
	_check(main.seat_of(1).is_empty() and is_equal_approx(wear.left(1), 50.0) and main.boats[1].pos.distance_to(little) < 1.0, "a small boat sinks, and turns up at the dock")
	await _live(3.0)
	_check(wear.left(1) > 53.0, "and gets mended there (%.0f%%)" % wear.left(1))
	main.crew.fleet = fleet
	main.crew.wear = {}
	main._srv_launch()
	await _live(0.4)
	var hot: Dictionary = {}
	for isle: Dictionary in main.world.ocean.isles_near(Vector3.ZERO, 3000.0):
		if int(isle.kind) == 7:
			hot = isle
			break
	_check(not hot.is_empty(), "there's a volcano")
	if hot.is_empty():
		return
	var top: float = 0.0
	for i in 40:
		top = maxf(top, main.world.height(hot.pos.x + i * 0.5, hot.pos.z))
	_check(top > 13.0 and main.world.height(hot.pos.x, hot.pos.z) < 11.5, "with a crater you can fall into (%.1f)" % top)
	me.teleport(hot.pos + Vector3(8.5, main.world.height(hot.pos.x + 8.5, hot.pos.z) + 0.6, 0))
	await _live(2.5)
	_check(main._srv[1].down <= 0.0 and me.global_position.y > 12.0, "the rim is safe (%s)" % me.global_position)
	me.teleport(hot.pos + Vector3(1.0, 14.0, 0))
	await _live(1.2)
	_check(main._srv[1].down > 0.0, "the lava isn't")
	await _live(3.0)
	_check(main._srv[1].down <= 0.0 and Vector2(me.global_position.x, me.global_position.z).length() < 30.0, "you wake up at camp (%s)" % me.global_position)
	_calm()


func _to_yard(isle: Dictionary) -> void:
	var at: Vector3 = main.wilds.yard_spot(isle)
	at.y = main.world.height(at.x, at.z) + 0.5
	main.my_player().teleport(at)
	await _live(3.0)


func _to_board(isle: Dictionary) -> void:
	var at: Vector3 = main.wilds.board_spot(isle) + Vector3(0, 0, 1.0)
	at.y = main.world.height(at.x, at.z) + 0.5
	main.my_player().teleport(at)
	await _live(3.0)


## Sails a long way out, twice, and checks that the endless part of the sea is really there and the same each time.
func _sail_far() -> void:
	_calm()
	var sea: Node3D = main.world.ocean
	var me: Node3D = main.my_player()
	_check(int(main.crew.sea) > 0 and sea.seed_now == int(main.crew.sea), "this run has an ocean of its own")
	var before: Array = [main.world.height(5210.0, -3333.0), main.world.height(-900.0, 1400.0), str(sea.isles_near(Vector3(4000, 0, 4000), 600.0))]
	var twin: Node3D = load("res://scripts/ocean.gd").new()
	twin.world = main.world
	main.add_child(twin)
	twin.start(sea.seed_now)
	_check(str(twin.isles_near(Vector3(4000, 0, 4000), 600.0)) == before[2] and before[2].length() > 50, "every player gets the same islands")
	twin.queue_free()
	var sizes: Array = [0, 0, 0]
	var towns: int = 0
	for isle: Dictionary in sea.isles_near(Vector3(3000, 0, 0), 1500.0):
		sizes[0 if float(isle.size) < 16.0 else (1 if float(isle.size) < 32.0 else 2)] += 1
		towns += int(isle.lived_in)
	_check(sizes[0] > 20 and sizes[1] > 20 and sizes[2] > 15 and towns > 10, "small, middling and large islands: %s, %d with a village" % [sizes, towns])
	for isle: Dictionary in sea.isles_near(Vector3(3000, 0, 0), 900.0):
		if isle.lived_in:
			var square: Vector3 = isle.camp + Vector3(1.8, 0, 0)
			square.y = main.world.height(square.x, square.z) + 0.5
			me.teleport(square)
			await _live(3.0)
			_check(main.cozy(me.global_position) and me.global_position.distance_to(square) < 2.0, "a village fire on %s" % isle.name)
			break
	var kinds: Dictionary = {}
	for spot: Vector3 in [Vector3(700, 0, 200), Vector3(-1500, 0, 900), Vector3(9000, 0, -7000), Vector3(40000, 0, 41000)]:
		var found: Array = sea.isles_near(spot, 700.0)
		_check(found.size() >= 2, "islands near %s: %d" % [spot, found.size()])
		for isle: Dictionary in found.slice(0, 3):
			kinds[int(isle.kind)] = true
			# On the rim of a volcano, not in it.
			var beach: Vector3 = isle.pos + Vector3(5.5 if int(isle.kind) != 7 else 8.5, 0, 0)
			beach.y = main.world.height(beach.x, beach.z) + 0.6
			me.teleport(beach)
			await _live(3.0)
			_check(sea._isles.has(isle.key), "%s is built (%.0f m out)" % [isle.name, isle.pos.length()])
			_check(me.global_position.distance_to(beach) < 6.0 and me.global_position.y > 0.2, "%s holds you up (%.1f)" % [isle.name, me.global_position.y])
			_check(main.crew.charted.has(isle.key), "%s is charted" % isle.name)
	var c: Dictionary = {}
	for near: Dictionary in sea.nearby(me.global_position):
		if not near.site.is_empty():
			c = near
	_check(not c.is_empty(), "something is on the bottom out here")
	if not c.is_empty():
		var low: Vector3 = c.vents[0] + Vector3(1.0, 1.5, 0)
		me.teleport(low)
		await _live(6.5)
		_check(sea._sites.has(c.key) and sea._tiles.size() >= 3, "the sea floor is built under you (%d tiles)" % sea._tiles.size())
		_check(me.global_position.y >= main.world.height(me.global_position.x, me.global_position.z) - 0.5, "you can't fall through it")
		_check(main.voyage.near_vent(me.global_position), "air vents work out here")
		var close: int = 0
		for id: int in main.voyage._prey:
			close += int(main.voyage._prey[id][1].distance_to(low) < 200.0)
		_check(close > 5, "fish live out here (%d)" % close)
	_check(int(main.crew.farthest) > 50000, "it remembers how far you got (%d m)" % int(main.crew.farthest))
	_check(is_equal_approx(before[0], main.world.height(5210.0, -3333.0)) and is_equal_approx(before[1], main.world.height(-900.0, 1400.0)), "the ground never changes")
	# A boat drives out past where the wall used to be.
	me.teleport(main.boats[0].pos + Vector3(0, 0.6, 2.5))
	main.boats[0].pos = Vector3(0, 0, 230.0)
	main.boats[0].yaw = 2.9
	for i in 200:
		main.drive(0, 0.05, 1.0, 0.0)
	_check(main.boats[0].pos.distance_to(Vector3(0, 0, 230.0)) > 20.0, "boats sail past the old edge (%s)" % main.boats[0].pos)
	me.teleport(Vector3(4, 1.0, 4))
	await _live(7.0)
	_check(Vector2(main.boats[0].pos.x, main.boats[0].pos.z).length() < 40.0, "an empty boat drifts home")


## Nothing that stands still should be drawn in crumbs, and nothing that moves should have been welded down.
func _lean(title: String, most: int) -> void:
	var parts: int = 0
	for n: Node in main.world.find_children("*", "MeshInstance3D", true, false):
		parts += int(n.is_visible_in_tree() and n.mesh != null)
	_check(parts < most, "%s is made of few pieces (%d)" % [title, parts])
	for k: Node3D in main.world._keepers:
		_check(k.get_meta("paws").size() == 2 and is_instance_valid(k.get_meta("paws")[0]) and k.get_meta("paws")[0].get_child_count() > 0, "a keeper still has paws")
	for bird: Node3D in main.world._birds:
		_check(bird.get_child(0).get_child_count() == 1 and bird.get_child(1).get_child_count() == 1, "a bird still has wings")
	for level: int in [0, 1, 2]:
		main.set_pref("detail", level)
		await _wait(0.1)
		_check(main.world.detail == level, "graphics level %d" % level)
	main.set_pref("sharp", 0.7)
	_check(is_equal_approx(root.scaling_3d_scale, 0.7), "sharpness changes the 3D size")
	main.set_pref("sharp", 1.0)


## Every line anybody says when you talk to them.
func _voices() -> void:
	for row: Array in Kit.FOLK:
		_check(main.voice.length_of(row[0], row[4]) > 0.3, "voice: %s" % row[4])
	for row: Array in Kit.QUESTS:
		for i in [2, 3]:
			_check(main.voice.length_of(Kit.FOLK[int(row[0])][0], row[i]) > 0.3, "voice: %s" % row[i])
	for line: String in Kit.NELL_SAYS + Kit.NELL_DEEP:
		_check(main.voice.length_of("Nell", line) > 0.3, "voice: %s" % line)
	var shop: GDScript = load("res://scripts/shop.gd")
	for i in shop.HELLOS.size():
		for line: String in shop.HELLOS[i] + Array(shop.THANKS):
			_check(main.voice.length_of("Keeper %d" % i, line) > 0.3, "voice of keeper %d: %s" % [i, line])


func _sail_deep() -> void:
	main.leave()
	await _wait(0.4)
	main.start_solo("fhtagn")
	await _live(5.0)
	_check(not main.crew.is_empty(), "the secret start works (%s)" % main.phase)
	main.dream._srv_open()
	await _live(10.0)
	_check(main.phase == "dream", "the dream opens (%s)" % main.phase)
	main.dream._srv_leave()
	await _live(2.0)
