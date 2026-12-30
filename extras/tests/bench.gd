extends SceneTree
# Headless: script cost and hitches. With a window: what gets drawn.
const Kit := preload("res://scripts/kit.gd")
var main: Node
var drawn: bool = DisplayServer.get_name() != "headless"
func _initialize() -> void:
	_go.call_deferred()
func _wait(s: float) -> void:
	await create_timer(s).timeout
func _frames(seconds: float) -> Array:
	var from: int = Time.get_ticks_usec()
	var last: int = from
	var n: int = 0
	var worst: int = 0
	var over: int = 0
	while Time.get_ticks_usec() - from < seconds * 1e6:
		await process_frame
		var now: int = Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		over += int(now - last > 8000)
		last = now
		n += 1
	return [float(last - from) / n / 1000.0, worst / 1000.0, over, n]
func _cost(name: String, times: int, what: Callable) -> void:
	var t: int = Time.get_ticks_usec()
	for i in times:
		what.call()
	print("  COST %-26s %8.1f us" % [name, float(Time.get_ticks_usec() - t) / times])
func _who(n: Node) -> String:
	var path: String = str(main.get_path_to(n))
	var bits: PackedStringArray = path.split("/")
	return "/".join(bits.slice(0, 2)) if bits.size() > 1 else path
func _census() -> void:
	var by: Dictionary = {}
	var kinds: Dictionary = {}
	var total: Array = [0, 0, 0]
	for n: Node in main.find_children("*", "", true, false):
		kinds[n.get_class()] = int(kinds.get(n.get_class(), 0)) + 1
		if n is MeshInstance3D and n.is_visible_in_tree() and n.mesh != null:
			var tris: int = 0
			for s in n.mesh.get_surface_count():
				var a: Array = n.mesh.surface_get_arrays(s)
				tris += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
			var key: String = _who(n)
			if n.get_script() == null and n.name.begins_with("@"):
				key += " (%s)" % n.mesh.get_class()
			if not by.has(key):
				by[key] = [0, 0, 0]
			for box: Array in [by[key], total]:
				box[0] += 1
				box[1] += n.mesh.get_surface_count()
				box[2] += tris
	print("  MESHES %d  SURFACES %d  TRIS %d" % total)
	var rows: Array = by.keys()
	rows.sort_custom(func(a: String, b: String) -> bool: return by[a][1] > by[b][1])
	for k: String in rows.slice(0, 16):
		print("    surf %5d  meshes %5d  tris %8d  %s" % [by[k][1], by[k][0], by[k][2], k])
	rows.sort_custom(func(a: String, b: String) -> bool: return by[a][2] > by[b][2])
	for k: String in rows.slice(0, 8):
		print("    TRIS %8d  %s" % [by[k][2], k])
	print("  NODES ", kinds)
func _scene(title: String) -> void:
	await _wait(3.0)
	print("SCENE ", title)
	if drawn:
		for i in 3:
			await process_frame
		var v: RID = root.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(v, true)
		var cpu: float = 0.0
		for i in 6:
			await process_frame
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(v)
		print("  DRAW objects %d  calls %d  tris %d  render cpu %.2f ms  shadow calls %d  shadow tris %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), cpu / 6.0, RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
		print("  MEM video %.0f MB  textures %.0f MB  buffers %.0f MB  ram %.0f MB" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1e6, OS.get_static_memory_usage() / 1e6])
		return
	var f: Array = await _frames(2.0)
	print("  FRAME %.3f ms  worst %.1f ms" % [f[0], f[1]])
	for part: Array in [["game (all)", main], ["hud", main.hud], ["player", main.my_player()], ["wilds", main.wilds], ["wear", main.wear], ["radio", main.radio], ["tools", main.tools], ["voice", main.voice], ["voyage", main.voyage], ["cooler", main.cooler]]:
		var node: Node = part[1]
		node.set_process(false)
		node.set_physics_process(false)
		var g: Array = await _frames(0.9)
		node.set_process(true)
		node.set_physics_process(true)
		print("  WITHOUT %-10s %.3f ms  saves %.3f" % [part[0], g[0], f[0] - g[0]])
	var w: Node = main.world
	var at: Vector3 = main.my_player().global_position
	_cost("world.tick", 300, func() -> void: w.tick(0.0, at))
	_cost("world._apply_look", 300, w._apply_look)
	_cost("world._bail_out", 300, w._bail_out)
	_cost("world._find_lees", 100, w._find_lees.bind(at))
	_cost("world._sway", 300, w._sway.bind(0.0))
	_cost("world._swim", 300, w._swim.bind(0.0))
	_cost("world._tend x all", 300, func() -> void:
		for i in w._keepers.size():
			w._tend(i, 0.0, at))
	_cost("piggy.tick", 300, w.piggy.tick.bind(0.0))
	_cost("world._move_shark", 300, w._move_shark.bind(0.0))
	_cost("world._move_thieves", 300, w._move_thieves.bind(0.0))
	if w.deep:
		_cost("ocean.tick", 300, w.ocean.tick.bind(0.0, at))
		_cost("world._apply_depth", 300, w._apply_depth.bind(at))
		_cost("reef.tick", 300, func() -> void: w.reef.tick(0.0, 1.0, at))
		_cost("ocean.isles_near 430", 300, w.ocean.isles_near.bind(at, 430.0))
	_cost("level_at", 1000, w.level_at.bind(at.x, at.z))
	_cost("height", 1000, w.height.bind(at.x, at.z))
	_cost("player._process", 200, main.my_player()._process.bind(0.0))
	_cost("player._physics_process", 100, main.my_player()._physics_process.bind(0.001))
	_cost("game._process", 200, main._process.bind(0.0))
	_cost("game._physics_process", 100, main._physics_process.bind(0.0001))
	_cost("wilds._process", 200, main.wilds._process.bind(0.0))
	_cost("tools._process", 200, main.tools._process.bind(0.0))
	_cost("hud._process", 200, main.hud._process.bind(0.0))
func _start(map: int) -> void:
	main.map_choice = map
	main.start_solo("Robot")
	for i in 8:
		await _wait(0.25)
		main.skip_cut()
	main.time_left = 299.0
	main.wilds._raid_t = 9999.0
	main.wilds._whale_t = 9999.0
	main.wilds._bottle_t = 9999.0
	main._shark_rest = 9999.0
func _go() -> void:
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var t: int = Time.get_ticks_msec()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	print("LOAD main ", Time.get_ticks_msec() - t, " ms")
	await _wait(1.0)
	for n in main.find_children("*", "", false, false):
		if n.has_signal("finished") and n.has_method("_finish"):
			n._finish()
	await _start(0)
	await _scene("lake harbour")
	if drawn:
		_census()
	main.leave()
	await _wait(1.0)
	t = Time.get_ticks_msec()
	await _start(3)
	print("START deep ", Time.get_ticks_msec() - t - 2000, " ms")
	await _scene("deep harbour")
	if drawn:
		_census()
	var w: Node = main.world
	var me: Node3D = main.my_player()
	var b: Dictionary = main.boats[0]
	var town: Dictionary = {}
	for isle: Dictionary in w.ocean.isles_near(Vector3(600, 0, 600), 900.0):
		if isle.lived_in:
			town = isle
			break
	b.pos = town.pos + Vector3(float(town.size) + 22.0, 0, 0)
	b.view = b.pos
	me.teleport(main.wilds.yard_spot(town) + Vector3(0, 0.6, 0))
	await _wait(5.0)
	await _scene("village")
	if drawn:
		_census()
	main.weather._change("gale", "calm", true)
	w.rough = w._rough_goal
	me.teleport(b.pos + Vector3(0, 9, 0))
	await _wait(0.5)
	me.teleport(main.from_boat(0, Vector3(2, 6, -1)))
	await _wait(3.0)
	main.wilds._raider_up.rpc("The Black Trotter", 7, 7, main.from_boat(0, Vector3(34, 0, -6)), b.yaw)
	await _scene("ship, gale, pirates")
	if not drawn:
		main.wilds.raider = {}
		# Straight across the map at speed, over ground nobody has seen.
		var way: Vector3 = Vector3(0.7, 0, 0.7)
		var worst: float = 0.0
		var late: int = 0
		var many: int = 0
		var from: Vector3 = b.pos
		var last: int = Time.get_ticks_usec()
		var began: int = last
		var bad: Array = []
		while Time.get_ticks_usec() - began < 30e6:
			await process_frame
			var now: int = Time.get_ticks_usec()
			var ms: float = (now - last) / 1000.0
			last = now
			from += way * 14.0 * ms * 0.001 * 1.5
			b.pos = from
			b.view = from
			worst = maxf(worst, ms)
			late += int(ms > 16.0)
			many += 1
			if ms > 12.0:
				print('LONG ', ms, ' at ', Engine.get_process_frames(), ' jobs ', w.ocean._jobs.size(), ' steps ', w.ocean._steps.size(), ' physics ', Engine.get_physics_frames())
				bad.append(snappedf(ms, 0.1))
		bad.sort()
		bad.reverse()
		print("SAIL frames %d  worst %.1f ms  over 16 ms %d  list %s" % [many, worst, late, bad.slice(0, 20)])
	print("BENCH DONE")
	quit()
