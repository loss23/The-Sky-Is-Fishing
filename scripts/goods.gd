extends RefCounted
## A 3D model of everything the stores sell. Each one stands on its origin, faces +Z and is about one metre tall.

const Kit := preload("res://scripts/kit.gd")

const WOOD: Color = Color(0.5, 0.34, 0.22)
const BRASS: Color = Color(0.92, 0.7, 0.32)
const STEEL: Color = Color(0.72, 0.76, 0.84)
const RED: Color = Color(0.86, 0.3, 0.25)
const YELLOW: Color = Color(1.0, 0.77, 0.22)
const CREAM: Color = Color(1.0, 0.95, 0.84)
const INK: Color = Color(0.08, 0.09, 0.13)


## The world builds the boats, so it has to be passed in.
static func make(kind: String, id: Variant, world: Node3D) -> Node3D:
	var root: Node3D = Node3D.new()
	match kind:
		"rod":
			_rod(root, Kit.RODS[id][7])
		"lure":
			_lure(root, Kit.LURES[id][7], int(id))
		"call":
			_boss_lure(root, int(id))
		"up":
			_upgrade(root, str(id))
		"hat":
			Kit.add(root, Kit.lathe([Vector2(0.26, 0.0), Vector2(0.24, 0.05), Vector2(0.06, 0.09), Vector2(0.05, 0.3)]), WOOD, Vector3.ZERO)
			_put(root, Kit.make_hat(int(id), Color.WHITE), Vector3(0, 0.36, 0), 0.85, PI)
		"pet":
			Kit.add(root, Kit.ball(0.42), Color(0.68, 0.42, 0.72), Vector3(0, 0.07, 0)).scale = Vector3(1.0, 0.3, 1.0)
			_put(root, Kit.make_pet(int(id)), Vector3(0, 0.15, 0), 1.45, PI)
		"boat":
			_put(root, world.make_boat(int(id), false), Vector3(0, 0.2 if int(id) != 3 and int(id) != 5 else 0.1, 0), 0.21 if int(id) != 3 and int(id) != 5 else 0.056, -0.95)
		"tool":
			var thing: Node3D = Kit.make_tool(int(id))
			for part in thing.get_children():
				if part is OmniLight3D:
					part.omni_range = 2.0
			if int(id) == 4:
				_put(root, thing, Vector3(0, 0.18, 0), 0.52, 0.0)
				thing.rotation.x = PI
			else:
				# Hung from a little gallows, so nothing leans or rolls away.
				var small: float = {2: 0.72, 5: 1.35, 6: 1.5, 1: 1.25}.get(int(id), 1.4)
				var top: float = {2: 0.78}.get(int(id), 0.88)
				Kit.add(root, Kit.box(Vector3(0.44, 0.05, 0.36)), WOOD.darkened(0.2), Vector3(0, 0.025, -0.1))
				Kit.add(root, Kit.tube(0.018, 0.022, top + 0.1), WOOD.darkened(0.2), Vector3(0, (top + 0.1) * 0.5, -0.24))
				Kit.add(root, Kit.box(Vector3(0.04, 0.04, 0.28)), WOOD.darkened(0.2), Vector3(0, top + 0.1, -0.12))
				_put(root, thing, Vector3(0, top, 0.0), small, 0.0)
		"mend":
			for i in 3:
				Kit.add(root, Kit.box(Vector3(0.86, 0.07, 0.2)), WOOD.lightened(0.1 * i), Vector3(0, 0.04 + i * 0.075, 0.05 * i)).rotation.y = -0.12 + i * 0.14
			Kit.add(root, Kit.tube(0.035, 0.045, 0.74), WOOD.darkened(0.1), Vector3(0.02, 0.6, 0.05)).rotation.z = 0.35
			Kit.add(root, Kit.box(Vector3(0.36, 0.17, 0.17)), STEEL, Vector3(-0.12, 0.93, 0.05)).rotation.z = 0.35
			for i in 4:
				Kit.add(root, Kit.tube(0.018, 0.008, 0.16), STEEL.lightened(0.2), Vector3(-0.3 + i * 0.07, 0.3, 0.1)).rotation.z = 0.2 * (i - 1)
		"meal":
			Kit.add(root, Kit.lathe([Vector2(0.17, 0.0), Vector2(0.19, 0.05), Vector2(0.36, 0.22), Vector2(0.42, 0.4), Vector2(0.38, 0.4)]), RED, Vector3.ZERO)
			Kit.add(root, Kit.tube(0.38, 0.38, 0.03), Color(1.0, 0.88, 0.62), Vector3(0, 0.36, 0))
			for i in 7:
				var a: float = i * 2.4
				Kit.add(root, Kit.ball(0.05), [Color(1.0, 0.6, 0.25), Color(0.5, 0.75, 0.35), CREAM][i % 3], Vector3(sin(a) * 0.05 * (i + 1) * 0.8, 0.385, cos(a) * 0.05 * (i + 1) * 0.8))
			Kit.add(root, Kit.tube(0.025, 0.025, 0.55), STEEL, Vector3(0.28, 0.58, 0)).rotation.z = -0.55
		"kit":
			Kit.add(root, Kit.box(Vector3(0.78, 0.54, 0.34)), Color(0.96, 0.96, 0.94), Vector3(0, 0.27, 0))
			Kit.add(root, Kit.box(Vector3(0.8, 0.04, 0.36)), RED.darkened(0.1), Vector3(0, 0.4, 0))
			Kit.add(root, Kit.box(Vector3(0.09, 0.27, 0.03)), RED, Vector3(0, 0.2, 0.17))
			Kit.add(root, Kit.box(Vector3(0.27, 0.09, 0.03)), RED, Vector3(0, 0.2, 0.17))
			for x: float in [-0.13, 0.13]:
				Kit.add(root, Kit.box(Vector3(0.04, 0.13, 0.05)), INK, Vector3(x, 0.6, 0))
			Kit.add(root, Kit.box(Vector3(0.3, 0.05, 0.06)), INK, Vector3(0, 0.66, 0))
		"logs":
			for i in 3:
				var at: Vector3 = [Vector3(0, 0.15, -0.16), Vector3(0, 0.15, 0.16), Vector3(0, 0.42, 0)][i]
				var bole: MeshInstance3D = Kit.add(root, Kit.tube(0.15, 0.15, 0.86), WOOD.darkened(0.08 * i), at)
				bole.rotation.z = PI * 0.5
				for x: float in [-0.435, 0.435]:
					Kit.add(root, Kit.tube(0.125, 0.125, 0.02), Color(0.86, 0.7, 0.48), at + Vector3(x, 0, 0)).rotation.z = PI * 0.5
			for x: float in [-0.22, 0.22]:
				Kit.add(root, Kit.box(Vector3(0.05, 0.03, 0.64)), Color(0.85, 0.74, 0.52), Vector3(x, 0.3, 0)).rotation.x = 0.0
		"pot":
			for y: float in [0.04, 0.32, 0.6]:
				for turn: float in [0.0, PI * 0.5]:
					for side: float in [-0.36, 0.36]:
						var slat: MeshInstance3D = Kit.add(root, Kit.box(Vector3(0.78, 0.06, 0.05)), WOOD.lightened(0.1), Vector3(0, y, side).rotated(Vector3.UP, turn))
						slat.rotation.y = turn
			for i in 4:
				Kit.add(root, Kit.box(Vector3(0.07, 0.64, 0.07)), WOOD, Vector3(0.36, 0.32, 0.36).rotated(Vector3.UP, i * PI * 0.5))
			for x: float in [-0.18, 0.0, 0.18]:
				Kit.add(root, Kit.box(Vector3(0.04, 0.04, 0.72)), WOOD.lightened(0.1), Vector3(x, 0.6, 0))
			Kit.add(root, Kit.ball(0.17), Color(1.0, 0.45, 0.2), Vector3(0, 0.79, 0))
			Kit.add(root, Kit.ring(0.13, 0.19), CREAM, Vector3(0, 0.79, 0))
	return root


static func _put(root: Node3D, model: Node3D, at: Vector3, size: float, turn: float) -> void:
	root.add_child(model)
	model.position = at
	model.scale = Vector3.ONE * size
	model.rotation.y = turn


static func _rod(root: Node3D, tone: Color) -> void:
	Kit.add(root, Kit.box(Vector3(0.5, 0.06, 0.34)), WOOD.darkened(0.25), Vector3(0, 0.03, 0))
	var lean: Node3D = Node3D.new()
	root.add_child(lean)
	lean.position = Vector3(0.16, 0.05, 0)
	lean.rotation.z = 0.3
	Kit.add(lean, Kit.tube(0.04, 0.046, 0.34), Color(0.75, 0.52, 0.34), Vector3(0, 0.17, 0))
	Kit.add(lean, Kit.tube(0.01, 0.03, 0.78), tone, Vector3(0, 0.72, 0), 0.12)
	for i in 4:
		Kit.add(lean, Kit.ring(0.026, 0.042), BRASS, Vector3(0, 0.5 + i * 0.19, 0.03)).rotation.x = PI * 0.5
	Kit.add(lean, Kit.tube(0.1, 0.1, 0.1), BRASS, Vector3(0, 0.36, 0.1)).rotation.z = PI * 0.5
	Kit.add(lean, Kit.box(Vector3(0.02, 0.15, 0.03)), STEEL, Vector3(-0.08, 0.4, 0.1))
	Kit.add(lean, Kit.ball(0.03), RED, Vector3(-0.1, 0.48, 0.1))


## A painted plug with two eyes and a treble hook.
static func _lure(root: Node3D, paint: Color, id: int) -> void:
	Kit.add(root, Kit.tube(0.2, 0.24, 0.06), WOOD.darkened(0.25), Vector3(0, 0.03, 0))
	Kit.add(root, Kit.tube(0.014, 0.014, 0.36), STEEL, Vector3(0, 0.2, 0))
	var bug: Node3D = Node3D.new()
	root.add_child(bug)
	bug.position = Vector3(0, 0.58, 0)
	bug.rotation.z = 0.35
	Kit.add(bug, Kit.lathe([Vector2(0.01, -0.36), Vector2(0.13, -0.24), Vector2(0.2, 0.0), Vector2(0.17, 0.2), Vector2(0.02, 0.32)]), paint, Vector3.ZERO, 0.9 if id == 2 else 0.05)
	Kit.add(bug, Kit.lathe([Vector2(0.135, -0.23), Vector2(0.205, 0.0), Vector2(0.196, 0.06), Vector2(0.13, 0.06)]), CREAM, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		Kit.add(bug, Kit.ball(0.055), Color.WHITE, Vector3(0.1 * side, 0.16, 0.13))
		Kit.add(bug, Kit.ball(0.03), INK, Vector3(0.11 * side, 0.16, 0.175))
	Kit.add(bug, Kit.ring(0.03, 0.05), STEEL, Vector3(0, 0.36, 0)).rotation.x = PI * 0.5
	_hook(bug, Vector3(0, -0.4, 0), 0.09)


static func _hook(parent: Node3D, at: Vector3, size: float) -> void:
	for i in 3:
		for k in 5:
			var a: float = PI * k / 4.0
			var out: float = size * (1.0 - cos(a)) * 0.6
			Kit.add(parent, Kit.ball(size * 0.17), STEEL, at + Vector3(out, -sin(a) * size, 0).rotated(Vector3.UP, TAU * i / 3.0))


static func _boss_lure(root: Node3D, id: int) -> void:
	Kit.add(root, Kit.lathe([Vector2(0.38, 0.0), Vector2(0.36, 0.08), Vector2(0.3, 0.12), Vector2(0.02, 0.12)]), Color(0.3, 0.2, 0.16), Vector3.ZERO)
	match id:
		1:
			# The Thunder Fly.
			var storm: Color = Color(0.45, 0.42, 0.85)
			Kit.add(root, Kit.lathe([Vector2(0.01, -0.22), Vector2(0.12, -0.08), Vector2(0.13, 0.08), Vector2(0.02, 0.2)]), storm, Vector3(0, 0.55, 0), 0.4)
			for side: float in [-1.0, 1.0]:
				Kit.fin(root, [Vector3(0.05 * side, 0.6, 0), Vector3(0.42 * side, 0.88, -0.05), Vector3(0.5 * side, 0.66, -0.05), Vector3(0.24 * side, 0.52, 0)], Color(1.0, 0.95, 0.6))
				Kit.add(root, Kit.ball(0.05), Color(1.0, 0.9, 0.3), Vector3(0.07 * side, 0.68, 0.1), 3.0)
			for i in 3:
				Kit.add(root, Kit.box(Vector3(0.05, 0.12, 0.03)), Color(1.0, 0.9, 0.35), Vector3(0.04 * (1 if i % 2 == 0 else -1), 0.35 - i * 0.08, 0.05), 3.0).rotation.z = 0.6 * (1.0 if i % 2 == 0 else -1.0)
		2:
			# The Drowned Bell.
			Kit.add(root, Kit.lathe([Vector2(0.3, 0.2), Vector2(0.27, 0.26), Vector2(0.2, 0.42), Vector2(0.17, 0.62), Vector2(0.08, 0.72), Vector2(0.01, 0.74)]), Color(0.35, 0.62, 0.55), Vector3.ZERO)
			Kit.add(root, Kit.ring(0.24, 0.32), BRASS, Vector3(0, 0.22, 0))
			Kit.add(root, Kit.ring(0.05, 0.09), BRASS, Vector3(0, 0.8, 0)).rotation.x = PI * 0.5
			for i in 7:
				var a: float = i * 2.1
				Kit.add(root, Kit.tube(0.02, 0.045, 0.05), CREAM.darkened(0.15), Vector3(sin(a) * 0.23, 0.3 + (i % 4) * 0.08, cos(a) * 0.23))
			Kit.add(root, Kit.ball(0.07), Color(0.4, 1.0, 0.8), Vector3(0, 0.2, 0), 2.5)
		_:
			# The Silver Minnow.
			var silver: Color = Color(0.88, 0.93, 1.0)
			var body: MeshInstance3D = Kit.add(root, Kit.ball(0.17), silver, Vector3(0, 0.56, 0), 0.35)
			body.scale = Vector3(2.1, 0.85, 0.6)
			Kit.fin(root, [Vector3(-0.3, 0.56, 0), Vector3(-0.56, 0.76, 0), Vector3(-0.47, 0.56, 0), Vector3(-0.56, 0.36, 0)], silver)
			Kit.fin(root, [Vector3(-0.1, 0.68, 0), Vector3(0.02, 0.84, 0), Vector3(0.14, 0.68, 0)], silver)
			for side: float in [-1.0, 1.0]:
				Kit.add(root, Kit.ball(0.035), INK, Vector3(0.23, 0.59, 0.075 * side))
			Kit.add(root, Kit.tube(0.012, 0.012, 0.3), STEEL, Vector3(0, 0.27, 0))
			Kit.add(root, Kit.ball(0.09), CREAM, Vector3(0.38, 0.86, -0.12), 2.0)


static func _upgrade(root: Node3D, key: String) -> void:
	match key:
		"plate":
			for i in 3:
				var sheet: Node3D = Node3D.new()
				root.add_child(sheet)
				sheet.position = Vector3(-0.16 + i * 0.16, 0.42, -0.14 + i * 0.13)
				sheet.rotation = Vector3(-0.16, 0, -0.06 + i * 0.06)
				Kit.add(sheet, Kit.box(Vector3(0.62, 0.8, 0.06)), Color(0.4, 0.44, 0.5).lightened(0.08 * i), Vector3.ZERO)
				for x: float in [-0.24, 0.24]:
					for y: float in [-0.32, 0.0, 0.32]:
						Kit.add(sheet, Kit.ball(0.035), STEEL.lightened(0.2), Vector3(x, y, 0.035))
		"guns":
			Kit.add(root, Kit.box(Vector3(0.7, 0.16, 0.4)), RED.darkened(0.2), Vector3(0, 0.22, 0))
			for x: float in [-0.24, 0.24]:
				for z: float in [-0.23, 0.23]:
					Kit.add(root, Kit.tube(0.14, 0.14, 0.07), WOOD, Vector3(x, 0.14, z)).rotation.x = PI * 0.5
			var barrel: Node3D = Node3D.new()
			root.add_child(barrel)
			barrel.position = Vector3(-0.02, 0.5, 0)
			barrel.rotation.z = -1.2
			Kit.add(barrel, Kit.lathe([Vector2(0.03, -0.46), Vector2(0.08, -0.42), Vector2(0.06, -0.36), Vector2(0.2, -0.3), Vector2(0.18, 0.05), Vector2(0.13, 0.45), Vector2(0.18, 0.5), Vector2(0.18, 0.58), Vector2(0.09, 0.58), Vector2(0.08, 0.3)], 18), Color(0.24, 0.26, 0.31), Vector3.ZERO)
			for y: float in [-0.2, 0.08, 0.34]:
				Kit.add(barrel, Kit.ring(0.13, 0.2), BRASS, Vector3(0, y, 0))
		"loader":
			Kit.add(root, Kit.lathe([Vector2(0.24, 0), Vector2(0.32, 0.32), Vector2(0.24, 0.66), Vector2(0.01, 0.66)], 16), WOOD.lightened(0.08), Vector3(-0.14, 0, 0))
			for y: float in [0.14, 0.5]:
				Kit.add(root, Kit.ring(0.25, 0.32), Color(0.3, 0.33, 0.38), Vector3(-0.14, y, 0))
			Kit.add(root, Kit.tube(0.012, 0.012, 0.22), CREAM, Vector3(-0.14, 0.75, 0)).rotation.z = 0.4
			Kit.add(root, Kit.ball(0.04), Color(1.0, 0.6, 0.2), Vector3(-0.19, 0.86, 0), 3.0)
			for i in 4:
				Kit.add(root, Kit.ball(0.12), INK.lightened(0.12), [Vector3(0.24, 0.12, 0.14), Vector3(0.44, 0.12, 0.02), Vector3(0.26, 0.12, -0.1), Vector3(0.32, 0.3, 0.03)][i])
		"ram":
			Kit.add(root, Kit.box(Vector3(0.5, 0.07, 0.4)), WOOD.darkened(0.2), Vector3(0, 0.035, 0))
			Kit.add(root, Kit.lathe([Vector2(0.25, 0.0), Vector2(0.23, 0.22), Vector2(0.14, 0.55), Vector2(0.11, 0.75), Vector2(0.14, 0.8), Vector2(0.12, 0.9), Vector2(0.01, 0.96)], 18), BRASS, Vector3(0, 0.07, 0))
			for y: float in [0.16, 0.34]:
				Kit.add(root, Kit.ring(0.17, 0.27), Color(0.4, 0.44, 0.5), Vector3(0, y, 0))
		"pump":
			Kit.add(root, Kit.lathe([Vector2(0.24, 0), Vector2(0.24, 0.08), Vector2(0.15, 0.12), Vector2(0.15, 0.66), Vector2(0.19, 0.72), Vector2(0.01, 0.78)], 18), BRASS, Vector3.ZERO)
			Kit.add(root, Kit.hose([Vector3(0.1, 0.5, 0), Vector3(0.34, 0.52, 0), Vector3(0.4, 0.38, 0)], 0.05, 0.06, 8), Color(0.4, 0.44, 0.5), Vector3.ZERO)
			Kit.add(root, Kit.ball(0.06), Color(0.5, 0.85, 1.0), Vector3(0.41, 0.2, 0), 0.6).scale.y = 1.6
			Kit.add(root, Kit.tube(0.025, 0.025, 0.66), Color(0.4, 0.44, 0.5), Vector3(-0.16, 0.88, 0)).rotation.z = 1.05
			Kit.add(root, Kit.ball(0.06), RED, Vector3(-0.46, 0.72, 0))
		"sails":
			Kit.add(root, Kit.tube(0.12, 0.2, 0.06), WOOD.darkened(0.2), Vector3(0, 0.03, 0))
			Kit.add(root, Kit.tube(0.025, 0.035, 1.0), WOOD, Vector3(0, 0.5, 0))
			for y: float in [0.24, 0.93]:
				Kit.add(root, Kit.tube(0.02, 0.02, 0.86), WOOD, Vector3(0, y, 0.03)).rotation.z = PI * 0.5
			for i in 6:
				var k: float = i / 5.0 * 2.0 - 1.0
				Kit.add(root, Kit.box(Vector3(0.78, 0.135, 0.025)), RED if i % 2 == 1 else CREAM, Vector3(0, 0.87 - i * 0.113, 0.06 + (1.0 - k * k) * 0.14)).rotation.x = k * 0.5
		"trawl":
			for x: float in [-0.4, 0.4]:
				Kit.add(root, Kit.tube(0.03, 0.04, 0.95), WOOD, Vector3(x, 0.47, 0))
			for i in 6:
				Kit.add(root, Kit.ball(0.06), [Color(0.95, 0.45, 0.2), CREAM][i % 2], Vector3(-0.34 + i * 0.136, 0.86 - sin(i / 5.0 * PI) * 0.1, 0.02))
				Kit.add(root, Kit.tube(0.01, 0.01, 0.62), Color(0.36, 0.62, 0.54), Vector3(-0.34 + i * 0.136, 0.5, 0)).rotation.z = 0.18 * (1.0 if i % 2 == 0 else -1.0)
			for i in 5:
				Kit.add(root, Kit.tube(0.01, 0.01, 0.76), Color(0.36, 0.62, 0.54), Vector3(0, 0.24 + i * 0.12, 0)).rotation.z = PI * 0.5
		"ice":
			Kit.add(root, Kit.box(Vector3(0.84, 0.42, 0.5)), Color(0.5, 0.78, 0.92), Vector3(0, 0.21, 0))
			var lid: MeshInstance3D = Kit.add(root, Kit.box(Vector3(0.88, 0.07, 0.54)), CREAM, Vector3(0, 0.64, -0.24))
			lid.rotation.x = -1.1
			for i in 7:
				Kit.add(root, Kit.box(Vector3(0.15, 0.15, 0.15)), Color(0.85, 0.97, 1.0), Vector3(-0.32 + i * 0.107, 0.45 + 0.03 * float(i % 2), 0.1 * float(i % 3 - 1)), 0.25).rotation = Vector3(0.3 * i, 0.7 * i, 0)
			_put(root, Kit.make_fish(3), Vector3(0, 0.6, 0.05), 0.42, PI * 0.5)
		"nest":
			Kit.add(root, Kit.tube(0.05, 0.06, 1.05), WOOD.darkened(0.2), Vector3(0, 0.52, 0))
			Kit.add(root, Kit.lathe([Vector2(0.02, 0.0), Vector2(0.28, 0.02), Vector2(0.4, 0.44), Vector2(0.35, 0.44), Vector2(0.25, 0.08)], 16), WOOD.lightened(0.1), Vector3(0, 0.3, 0))
			for y: float in [0.38, 0.64]:
				Kit.add(root, Kit.ring(0.24 + y * 0.18, 0.28 + y * 0.18), BRASS, Vector3(0, y, 0))
			Kit.fin(root, [Vector3(0, 1.05, 0), Vector3(0.32, 0.95, 0), Vector3(0, 0.85, 0)], RED)
		"lamp":
			Kit.add(root, Kit.tube(0.16, 0.22, 0.07), INK.lightened(0.2), Vector3(0, 0.035, 0))
			Kit.add(root, Kit.tube(0.04, 0.05, 0.5), Color(0.4, 0.44, 0.5), Vector3(0, 0.3, 0))
			Kit.add(root, Kit.tube(0.3, 0.18, 0.42), BRASS, Vector3(0, 0.68, 0)).rotation.x = PI * 0.5
			Kit.add(root, Kit.tube(0.26, 0.26, 0.03), Color(1.0, 0.94, 0.7), Vector3(0, 0.68, 0.21), 2.5).rotation.x = PI * 0.5
		"beds":
			Kit.add(root, Kit.box(Vector3(0.94, 0.14, 0.56)), WOOD, Vector3(0, 0.16, 0))
			for x: float in [-0.44, 0.44]:
				Kit.add(root, Kit.box(Vector3(0.07, 0.62 if x < 0.0 else 0.4, 0.58)), WOOD.darkened(0.15), Vector3(x, 0.31 if x < 0.0 else 0.2, 0))
			Kit.add(root, Kit.box(Vector3(0.82, 0.12, 0.5)), CREAM, Vector3(0, 0.29, 0))
			for i in 8:
				Kit.add(root, Kit.box(Vector3(0.145, 0.05, 0.27)), [RED, Color(0.28, 0.55, 0.62), YELLOW][(i + int(i / 4.0)) % 3], Vector3(-0.08 + (i % 4) * 0.145, 0.37, -0.135 + int(i / 4.0) * 0.27))
			Kit.add(root, Kit.ball(0.17), Color.WHITE, Vector3(-0.28, 0.4, 0)).scale = Vector3(0.7, 0.5, 1.3)
		"coat":
			Kit.add(root, Kit.tube(0.03, 0.03, 0.3), WOOD, Vector3(0, 0.15, 0))
			Kit.add(root, Kit.tube(0.2, 0.24, 0.05), WOOD.darkened(0.2), Vector3(0, 0.025, 0))
			Kit.add(root, Kit.lathe([Vector2(0.34, 0.2), Vector2(0.31, 0.45), Vector2(0.24, 0.8), Vector2(0.12, 0.92)]), YELLOW, Vector3.ZERO)
			Kit.add(root, Kit.ring(0.1, 0.19), YELLOW.lightened(0.2), Vector3(0, 0.91, 0))
			for side: float in [-1.0, 1.0]:
				Kit.add(root, Kit.tube(0.075, 0.09, 0.5), YELLOW.darkened(0.08), Vector3(0.32 * side, 0.62, 0)).rotation.z = 0.35 * side
				Kit.add(root, Kit.box(Vector3(0.13, 0.03, 0.03)), YELLOW.darkened(0.3), Vector3(0.15 * side, 0.42, 0.28))
			for i in 4:
				Kit.add(root, Kit.ball(0.028), INK, Vector3(0, 0.32 + i * 0.15, 0.325 - i * 0.022))
		"boots":
			for side: float in [-1.0, 1.0]:
				var x: float = 0.2 * side
				Kit.add(root, Kit.tube(0.15, 0.13, 0.56), RED, Vector3(x, 0.42, -0.08))
				Kit.add(root, Kit.ring(0.12, 0.18), CREAM, Vector3(x, 0.7, -0.08))
				Kit.add(root, Kit.ball(0.15), RED, Vector3(x, 0.16, 0.06)).scale = Vector3(0.95, 0.85, 1.7)
				Kit.add(root, Kit.box(Vector3(0.27, 0.06, 0.5)), INK, Vector3(x, 0.03, 0.05))
				Kit.fin(root, [Vector3(x + 0.12 * side, 0.45, -0.1), Vector3(x + 0.34 * side, 0.68, -0.3), Vector3(x + 0.3 * side, 0.5, -0.34), Vector3(x + 0.24 * side, 0.4, -0.26)], CREAM)
		"knife":
			Kit.add(root, Kit.box(Vector3(0.62, 0.07, 0.3)), WOOD, Vector3(0, 0.035, 0))
			var tilt: Node3D = Node3D.new()
			root.add_child(tilt)
			tilt.position = Vector3(0, 0.45, 0)
			tilt.rotation.z = -0.55
			Kit.add(tilt, Kit.box(Vector3(0.13, 0.42, 0.09)), RED, Vector3(0, -0.2, 0))
			for y: float in [-0.32, -0.1]:
				Kit.add(tilt, Kit.ball(0.028), BRASS, Vector3(0, y, 0.045))
			for z: float in [-0.012, 0.012]:
				Kit.fin(tilt, [Vector3(-0.06, 0.0, z), Vector3(-0.06, 0.42, z), Vector3(0.0, 0.56, z), Vector3(0.07, 0.4, z), Vector3(0.06, 0.0, z)], STEEL.lightened(0.25))
		"lunch":
			Kit.add(root, Kit.box(Vector3(0.8, 0.46, 0.42)), RED, Vector3(0, 0.23, 0))
			Kit.add(root, Kit.box(Vector3(0.82, 0.13, 0.44)), RED.lightened(0.25), Vector3(0, 0.51, 0))
			Kit.add(root, Kit.box(Vector3(0.14, 0.14, 0.05)), BRASS, Vector3(0, 0.44, 0.22), 0.1)
			for i in 7:
				var a: float = PI * i / 6.0
				Kit.add(root, Kit.ball(0.04), STEEL, Vector3(cos(a) * 0.2, 0.58 + sin(a) * 0.18, 0))
			var snack: Node3D = Kit.make_fish(2)
			_put(root, snack, Vector3(0, 0.2, 0.23), snack.scale.x * 0.42, PI * 0.5)
		"pit":
			for i in 9:
				var a: float = TAU * i / 9.0
				Kit.add(root, Kit.ball(0.14), Color(0.48, 0.48, 0.53).lightened(0.08 * (i % 3)), Vector3(sin(a) * 0.36, 0.1, cos(a) * 0.36)).scale = Vector3(1.1, 0.85, 1.0)
			for i in 3:
				Kit.add(root, Kit.tube(0.04, 0.05, 0.55), Color(0.3, 0.18, 0.12), Vector3(0, 0.2, 0)).rotation = Vector3(0.95, TAU * i / 3.0, 0)
			Kit.no_shadow(Kit.add(root, Kit.lathe([Vector2(0.02, 0.12), Vector2(0.2, 0.28), Vector2(0.15, 0.5), Vector2(0.01, 0.86)], 14), Color(1.0, 0.45, 0.12), Vector3.ZERO, 2.2))
			Kit.no_shadow(Kit.add(root, Kit.lathe([Vector2(0.02, 0.16), Vector2(0.11, 0.28), Vector2(0.01, 0.6)], 12), Color(1.0, 0.85, 0.35), Vector3(0, 0, 0.1), 3.0))
		"basket":
			Kit.add(root, Kit.lathe([Vector2(0.27, 0.0), Vector2(0.36, 0.22), Vector2(0.4, 0.46), Vector2(0.34, 0.46), Vector2(0.24, 0.05)]), Color(0.72, 0.5, 0.3), Vector3.ZERO)
			for y: float in [0.08, 0.2, 0.32, 0.45]:
				Kit.add(root, Kit.ring(0.27 + y * 0.27, 0.32 + y * 0.27), Color(0.58, 0.38, 0.22), Vector3(0, y, 0))
			for i in 11:
				var a: float = PI * i / 10.0
				Kit.add(root, Kit.ball(0.035), Color(0.58, 0.38, 0.22), Vector3(cos(a) * 0.37, 0.46 + sin(a) * 0.42, 0))
			for i in 3:
				var tail: Node3D = Kit.make_fish([2, 4, 6][i])
				_put(root, tail, Vector3((i - 1) * 0.16, 0.46, 0.05), tail.scale.x * 0.55, 0.0)
				tail.rotation = Vector3(PI * 0.5, 0.5 * i, 0)
		"line":
			for y: float in [0.05, 0.71]:
				Kit.add(root, Kit.tube(0.36, 0.36, 0.09), WOOD.lightened(0.15), Vector3(0, y, 0))
			for i in 9:
				Kit.add(root, Kit.ring(0.16, 0.28), RED.lightened(0.12 * (i % 2)), Vector3(0, 0.13 + i * 0.064, 0))
			Kit.add(root, Kit.tube(0.1, 0.1, 0.01), INK, Vector3(0, 0.765, 0))
			Kit.add(root, Kit.tube(0.018, 0.018, 0.4), RED, Vector3(0.36, 0.3, 0.1)).rotation.z = 0.35
		"reel":
			Kit.add(root, Kit.box(Vector3(0.4, 0.06, 0.3)), WOOD.darkened(0.2), Vector3(0, 0.03, 0))
			Kit.add(root, Kit.box(Vector3(0.08, 0.22, 0.08)), STEEL, Vector3(0, 0.15, -0.05))
			for z: float in [-0.13, 0.13]:
				Kit.add(root, Kit.tube(0.31, 0.31, 0.05), BRASS, Vector3(0, 0.52, z)).rotation.x = PI * 0.5
			Kit.add(root, Kit.tube(0.2, 0.2, 0.24), CREAM, Vector3(0, 0.52, 0)).rotation.x = PI * 0.5
			for i in 6:
				var a: float = TAU * i / 6.0
				Kit.add(root, Kit.ball(0.04), INK, Vector3(sin(a) * 0.21, 0.52 + cos(a) * 0.21, 0.15))
			Kit.add(root, Kit.box(Vector3(0.4, 0.05, 0.04)), STEEL, Vector3(0.1, 0.52, 0.19))
			Kit.add(root, Kit.tube(0.05, 0.05, 0.13), RED, Vector3(0.28, 0.52, 0.26)).rotation.x = PI * 0.5
		"motor":
			Kit.add(root, Kit.box(Vector3(0.36, 0.3, 0.5)), RED, Vector3(0, 0.8, 0))
			Kit.add(root, Kit.box(Vector3(0.38, 0.07, 0.52)), CREAM, Vector3(0, 0.76, 0))
			Kit.add(root, Kit.box(Vector3(0.12, 0.5, 0.16)), INK.lightened(0.2), Vector3(0, 0.42, 0))
			Kit.add(root, Kit.ball(0.11), INK.lightened(0.2), Vector3(0, 0.17, 0.04)).scale = Vector3(0.8, 0.8, 1.7)
			for i in 3:
				var blade: MeshInstance3D = Kit.add(root, Kit.ball(0.1), BRASS, Vector3(sin(TAU * i / 3.0) * 0.1, 0.17 + cos(TAU * i / 3.0) * 0.1, 0.25))
				blade.scale = Vector3(0.55, 1.2, 0.2)
				blade.rotation.z = -TAU * i / 3.0
			Kit.add(root, Kit.tube(0.03, 0.03, 0.4), INK.lightened(0.2), Vector3(0, 0.74, -0.42)).rotation.x = PI * 0.5
		"tank":
			for side: float in [-1.0, 1.0]:
				var x: float = 0.17 * side
				Kit.add(root, Kit.lathe([Vector2(0.14, 0.0), Vector2(0.16, 0.04), Vector2(0.16, 0.62), Vector2(0.11, 0.74), Vector2(0.03, 0.78)]), YELLOW, Vector3(x, 0, 0))
				Kit.add(root, Kit.tube(0.035, 0.035, 0.12), STEEL, Vector3(x, 0.82, 0))
			Kit.add(root, Kit.tube(0.025, 0.025, 0.36), STEEL, Vector3(0, 0.86, 0)).rotation.z = PI * 0.5
			for y: float in [0.18, 0.5]:
				Kit.add(root, Kit.box(Vector3(0.68, 0.06, 0.34)), INK, Vector3(0, y, 0))
			Kit.add(root, Kit.tube(0.075, 0.075, 0.04), CREAM, Vector3(0, 0.86, 0.06)).rotation.x = PI * 0.5
		"suit":
			Kit.add(root, Kit.lathe([Vector2(0.44, 0.0), Vector2(0.42, 0.08), Vector2(0.28, 0.2)]), BRASS.darkened(0.15), Vector3.ZERO)
			for i in 8:
				var a: float = TAU * i / 8.0
				Kit.add(root, Kit.ball(0.03), STEEL, Vector3(sin(a) * 0.4, 0.12, cos(a) * 0.4))
			Kit.add(root, Kit.ball(0.33), BRASS, Vector3(0, 0.5, 0), 0.05)
			for turn: float in [0.0, 1.45, -1.45]:
				var out: Vector3 = Vector3(0, 0, 0.29).rotated(Vector3.UP, turn)
				var size: float = 1.0 if turn == 0.0 else 0.65
				var pane: MeshInstance3D = Kit.add(root, Kit.tube(0.17 * size, 0.17 * size, 0.1), Color(0.5, 0.86, 0.96), out + Vector3(0, 0.52, 0), 0.5)
				pane.rotation = Vector3(PI * 0.5, turn, 0)
				var rim: MeshInstance3D = Kit.add(root, Kit.ring(0.15 * size, 0.21 * size), BRASS.darkened(0.2), out * 1.14 + Vector3(0, 0.52, 0))
				rim.rotation = Vector3(PI * 0.5, turn, 0)
			Kit.add(root, Kit.tube(0.06, 0.08, 0.08), BRASS.darkened(0.2), Vector3(0, 0.84, 0))
		"fins":
			for side: float in [-1.0, 1.0]:
				var foot: Node3D = Node3D.new()
				root.add_child(foot)
				foot.position = Vector3(0.21 * side, 0, 0)
				foot.rotation = Vector3(-0.12, 0, -0.12 * side)
				for z: float in [-0.015, 0.015]:
					Kit.fin(foot, [Vector3(0, 0.3, z), Vector3(-0.09, 0.32, z), Vector3(-0.21, 0.9, z), Vector3(-0.08, 0.96, z), Vector3(0.08, 0.96, z), Vector3(0.21, 0.9, z), Vector3(0.09, 0.32, z)], Color(0.2, 0.72, 0.68))
				for x: float in [-0.08, 0.0, 0.08]:
					Kit.add(foot, Kit.box(Vector3(0.02, 0.5, 0.05)), Color(0.12, 0.5, 0.5), Vector3(x, 0.62, 0)).rotation.z = -x * 1.6
				Kit.add(foot, Kit.ball(0.13), INK.lightened(0.12), Vector3(0, 0.2, 0.03)).scale = Vector3(0.9, 1.5, 0.8)
		"spear":
			for x: float in [-0.26, 0.26]:
				Kit.add(root, Kit.box(Vector3(0.05, 0.4, 0.22)), WOOD.darkened(0.2), Vector3(x, 0.2, 0))
			var gun: Node3D = Node3D.new()
			root.add_child(gun)
			gun.position = Vector3(0, 0.45, 0)
			gun.rotation.z = 0.12
			Kit.add(gun, Kit.tube(0.045, 0.045, 0.8), Color(0.35, 0.4, 0.48), Vector3.ZERO).rotation.z = PI * 0.5
			Kit.add(gun, Kit.box(Vector3(0.1, 0.26, 0.08)), RED, Vector3(-0.3, -0.14, 0)).rotation.z = -0.25
			Kit.add(gun, Kit.tube(0.018, 0.018, 0.4), STEEL, Vector3(0.52, 0.03, 0)).rotation.z = PI * 0.5
			Kit.add(gun, Kit.tube(0.0, 0.07, 0.18), STEEL.lightened(0.2), Vector3(0.76, 0.03, 0)).rotation.z = -PI * 0.5
			for z: float in [-0.05, 0.05]:
				Kit.add(gun, Kit.box(Vector3(0.66, 0.02, 0.02)), YELLOW, Vector3(0.02, 0.07, z))
