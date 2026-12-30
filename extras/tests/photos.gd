extends SceneTree
const Kit := preload("res://scripts/kit.gd")
var main: Node
var cam: Camera3D
func _initialize() -> void:
	_go.call_deferred()
func _wait(s: float) -> void:
	await create_timer(s).timeout
func _snap(n: String, at: Vector3, look: Vector3) -> void:
	cam.look_at_from_position(at, look)
	cam.make_current()
	main.world.tick(0.016, at)
	for i in 5:
		await process_frame
		cam.make_current()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://build/%s.jpg" % n, 0.85)
	print("saved ", n)
func _begin(map: int) -> void:
	main.map_choice = map
	main.start_solo("Robot")
	for i in 6:
		await _wait(0.2)
		main.skip_cut()
	main.hud.visible = false
	main.time_left = 299.0
	main.wilds._raid_t = 9999.0
	main.wilds._whale_t = 9999.0
func _go() -> void:
	seed(5)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	cam = Camera3D.new()
	cam.far = 420.0
	root.add_child(cam)
	await _wait(1.0)
	for n in main.find_children("*", "", false, false):
		if n.has_signal("finished") and n.has_method("_finish"):
			n._finish()
	main.hud._settings.visible = true
	await _wait(1.0)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://build/a_settings.jpg", 0.9)
	main.hud._settings.visible = false
	await _begin(3)
	var w: Node = main.world
	var town: Dictionary = {}
	for isle: Dictionary in w.ocean.isles_near(Vector3(600, 0, 600), 900.0):
		if isle.lived_in:
			town = isle
			break
	var stand: Vector3 = main.wilds.yard_spot(town) + Vector3(0, 0.6, 0)
	main.my_player().teleport(stand)
	for i in 60:
		await _wait(1.0)
		main.my_player().teleport(stand)
		if w.ocean._isles.has(town.key) and w.ocean._steps.is_empty() and w.ocean._jobs.is_empty() and i > 4:
			break
	print("built after ", Engine.get_process_frames())
	var c: Vector3 = town.camp + Vector3(0, 2.5, 0)
	await _snap("u_1", c + Vector3(12, 6, 12), c)
	await _snap("u_2", c + Vector3(-12, 6, 10), c)
	await _snap("u_3", c + Vector3(4, 1.5, -9), c)
	await _snap("u_4", c + Vector3(-60, 30, 40), c)
	for level: int in [2, 1, 0]:
		main.set_pref("detail", level)
		await _snap("u_detail%d" % level, c + Vector3(12, 6, 12), c)
	print("PHOTOS DONE")
	quit()
