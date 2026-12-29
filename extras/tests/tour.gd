extends SceneTree
## A robot plays through the whole game so script errors show up before a build goes out.
## Run it from the project folder: godot --headless --path . -s extras/tests/tour.gd
## Any line starting with FAIL, or a SCRIPT ERROR in the output, stops the Windows build.

const Kit := preload("res://scripts/kit.gd")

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
	main.start_solo("Robot")
	await _live(2.0)
	_check(main.phase == "day", "a solo run starts")
	await _play()
	await _shops()
	await _run()
	await _scenes(false)
	for map in Kit.MAPS.size():
		main.leave()
		await _wait(0.4)
		main.map_choice = map
		main.start_solo(["Robot", "Oink", "Nell"][mini(map, 2)])
		await _live(4.0)
		_check(main.phase == "day", "map %d starts" % map)
		if main.deep_sea():
			await _shops()
			await _scenes(true)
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


func _shops() -> void:
	var me: Node3D = main.my_player()
	var shop: Node = main.hud._shop
	main.crew.wallet = 900000
	for which in main.world.stores.size():
		var row: Array = Kit.store_row(which)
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
				_check(Rect2(-20, -20, 716, 492).encloses(box) and box.size.x > 40.0, "%s: item %d can be clicked" % [row[0], i])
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
		var until: int = Time.get_ticks_msec() + 14000
		while main.cut != "" and Time.get_ticks_msec() < until:
			await process_frame
		if main.cut != "":
			main._finish_cut()
		await process_frame
	Engine.time_scale = 1.0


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
