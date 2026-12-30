extends Node3D
## Everything below the deep sea: the floor, the gardens, the wreck, the drowned town, the light at the bottom, and whatever swims.

const Kit := preload("res://scripts/kit.gd")
const STEP: float = 5.0
const REACH: float = 200.0

var world: Node3D
var into: Node3D  # where new pieces go: here, or one far-off place
var corals: Array[Mesh] = []
var coral_mat: StandardMaterial3D
var boulder: ArrayMesh
var kelp: ArrayMesh
var kelp_mat: ShaderMaterial
var _school: MultiMesh
var sites: Dictionary = {}  # ship, bell, town, light, garden, kelp, whale
var vents: Array[Vector3] = []  # air for anyone who can find one
var secrets: Array[Vector3] = []  # three stones and a door, which nothing on the map mentions
var _glyphs: Array[StandardMaterial3D] = []
var _marks: Array[StandardMaterial3D] = []
var folk: Array[Vector3] = []  # where each character stands
var talking: String = ""  # who has something to say right now

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _prey: Dictionary = {}  # id -> [node, fish, home, radius, seed, speed]
var _people: Array[Node3D] = []
var _schools: Array[Node3D] = []
var _young: Array[Node3D] = []  # small angler fish round the First Light
var _lamp: Node3D
var _t: float = 0.0


func _ready() -> void:
	into = self
	_rng.seed = 41
	sites = {
		"ship": _floor(0.35, 64.0), "bell": _floor(1.15, 86.0), "town": _floor(2.72, 135.0), "light": _floor(4.1, 140.0),
		"garden": _floor(5.0, 44.0), "kelp": _floor(2.75, 70.0), "whale": _floor(1.85, 100.0),
	}
	_build_floor()
	_build_gardens()
	_build_kelp()
	# The stern lies on its side. The bow went on a little without it.
	put_ship(sites.ship, 0.8, 0)
	put_ship(sites.bell, 2.2, 1)
	put_town(sites.town)
	put_whale(sites.whale, 0.7)
	_build_light()
	_build_vents()
	_build_schools()
	_build_folk()
	_build_secrets()


func _floor(angle: float, far: float) -> Vector3:
	var x: float = sin(angle) * far
	var z: float = cos(angle) * far
	return Vector3(x, world.height(x, z), z)


func _near(mid: Vector3, far: float) -> Vector3:
	var a: float = _rng.randf() * TAU
	var r: float = sqrt(_rng.randf()) * far
	var x: float = mid.x + sin(a) * r
	var z: float = mid.z + cos(a) * r
	return Vector3(x, world.height(x, z), z)


# ------------------------------------------------------------------ the floor

func _build_floor() -> void:
	var side: int = int(REACH * 2.0 / STEP) + 1
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in side:
		for j in side:
			var x: float = -REACH + j * STEP
			var z: float = -REACH + i * STEP
			var h: float = world.height(x, z)
			# The islands have finer ground of their own. This passes underneath it.
			if Vector2(x, z).length() < 33.0:
				h -= 2.6
			for isle in world.isles:
				if int(isle.kind) != 3 and Vector2(x - isle.pos.x, z - isle.pos.z).length() < 25.0:
					h -= 2.6
			st.set_color(world.sea_tint(x, z, h))
			st.add_vertex(Vector3(x, h, z))
	for i in side - 1:
		for j in side - 1:
			var a: int = i * side + j
			for index: int in [a, a + 1, a + side, a + 1, a + side + 1, a + side]:
				st.add_index(index)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.normal_enabled = true
	mat.normal_texture = world._noise_map(0.05, 5.0)
	mat.normal_scale = 0.8
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.2, 0.2, 0.2)
	Kit.no_shadow(Kit.add_mat(self, mesh, mat, Vector3.ZERO))
	var ground: ConcavePolygonShape3D = mesh.create_trimesh_shape()
	ground.backface_collision = true
	_solid(ground, Vector3.ZERO)


func _solid(shape: Shape3D, at: Vector3, turn: float = 0.0) -> void:
	world._solid(shape, at, turn)


## Many copies of one shape in one go, each with its own colour.
func _crowd(mesh: Mesh, mat: Material, spots: Array[Transform3D], tints: Array[Color]) -> void:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
		many.set_instance_color(i, tints[i])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _build_gardens() -> void:
	var mat: StandardMaterial3D = Kit.material(Color.WHITE, 0.0, 0.8)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	coral_mat = mat
	var bright: Array[Color] = [Color(1.0, 0.45, 0.5), Color(1.0, 0.7, 0.3), Color(0.8, 0.45, 0.95), Color(0.4, 0.85, 0.75), Color(1.0, 0.6, 0.8), Color(0.95, 0.9, 0.5)]
	corals = [
		Kit.lathe([Vector2(0.08, 0), Vector2(0.12, 0.5), Vector2(0.55, 1.0), Vector2(0.6, 1.1), Vector2(0.1, 0.85)], 11, 0.25),
		Kit.lathe([Vector2(0.6, 0), Vector2(0.66, 0.3), Vector2(0.4, 0.62), Vector2(0.02, 0.7)], 13, 0.12),
		Kit.lathe([Vector2(0.16, 0), Vector2(0.13, 0.9), Vector2(0.18, 1.5), Vector2(0.1, 1.52), Vector2(0.06, 1.1)], 9, 0.1),
	]
	for k in corals.size():
		var spots: Array[Transform3D] = []
		var tints: Array[Color] = []
		for i in 330:
			var mid: Vector3 = [sites.garden, sites.garden, sites.ship, sites.bell, sites.kelp, world.isles[0].pos, world.isles[3].pos, world.isles[5].pos, Vector3.ZERO][i % 9]
			var at: Vector3 = _near(mid, 24.0 if i % 9 < 5 else 46.0)
			if at.y > -3.5 or at.y < -40.0:
				continue
			var size: float = _rng.randf_range(0.5, 1.9)
			var turn: Basis = Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size)
			spots.append(Transform3D(turn, at - Vector3(0, 0.12, 0)))
			tints.append(bright[_rng.randi() % bright.size()].lerp(Color(0.2, 0.3, 0.5), clampf((-at.y - 12.0) / 40.0, 0.0, 0.6)))
		_crowd(corals[k], mat, spots, tints)
	# Boulders, all over.
	var stones: Array[Transform3D] = []
	var greys: Array[Color] = []
	for i in 260:
		var at: Vector3 = _near(Vector3.ZERO, 178.0)
		if at.y > -5.0:
			continue
		var size: Vector3 = Vector3(_rng.randf_range(0.6, 2.6), _rng.randf_range(0.5, 1.8), _rng.randf_range(0.6, 2.4))
		stones.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(size), at))
		greys.append(Color(0.34, 0.37, 0.44).lightened(_rng.randf() * 0.15))
	boulder = world.rock_mesh()
	_crowd(boulder, mat, stones, greys)


func _build_kelp() -> void:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Two crossed ribbons, ten metres tall, with ruffled edges.
	for turn: float in [0.0, PI * 0.5]:
		for i in 14:
			var low: Array = []
			for k: float in [i / 14.0, (i + 1) / 14.0]:
				var wide: float = 0.34 * (1.0 - k * 0.7) * (0.75 + 0.35 * sin(k * 40.0))
				for side: float in [-1.0, 1.0]:
					low.append(Vector3(wide * side, k * 10.0, sin(k * 9.0) * 0.2).rotated(Vector3.UP, turn))
			for index: int in [0, 1, 2, 1, 3, 2]:
				st.add_vertex(low[index])
	st.generate_normals()
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://shaders/kelp.gdshader")
	var spots: Array[Transform3D] = []
	var tints: Array[Color] = []
	for i in 420:
		var at: Vector3 = _near(sites.kelp if i < 300 else world.isles[6].pos, 21.0 if i < 300 else 44.0)
		if at.y > -9.0 or at.y < -34.0:
			continue
		var tall: float = minf(_rng.randf_range(0.6, 1.5), (-at.y - 1.5) / 10.0)
		spots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(1.2, tall, 1.2)), at))
		tints.append(Color(0.35, 0.5, 0.16).lerp(Color(0.7, 0.55, 0.15), _rng.randf() * 0.6))
	kelp = st.commit()
	kelp_mat = mat
	_crowd(kelp, mat, spots, tints)


# ------------------------------------------------------------------ places

## Half a galleon: 0 is the stern, 1 the bow.
func put_ship(at: Vector3, turn: float, half: int) -> void:
	var wood: Color = Color(0.32, 0.25, 0.22)
	var ship: Node3D = Node3D.new()
	into.add_child(ship)
	ship.position = at + Vector3(0, 2.0, 0)
	ship.rotation = Vector3(0.12, turn, 0.42 if half == 0 else -0.3)
	# Both halves were one ship, so they're cut from one hull. Each is slid back to stand on its own middle.
	var from: float = 0.52 if half == 0 else 0.0
	var to: float = 1.0 if half == 0 else 0.46
	var made: Node3D = Node3D.new()
	var slide: Vector3 = Vector3(0, 0, -5.2 if half == 0 else 5.6)
	made.add_child(Kit.hull(3.4, 21.0, 2.6, 2.2, wood, from, to))
	Kit.add(made, Kit.rail(3.4, 21.0, 2.6, 2.2, 0.16, from, to), wood.lightened(0.2), Vector3.ZERO)
	made.add_child(Kit.deck(3.4, 21.0, 2.6, 2.2, 1.1, wood.lightened(0.1), from + 0.03, to - 0.03, 4))
	# Ribs showing where the planks have gone.
	for i in 5:
		var k: float = lerpf(from, to, (i + 0.5) / 5.0)
		var slice: Array = Kit._slice(k, 3.2, 21.0, 2.45, 2.1)
		var rib: Array = []
		for j in 13:
			var a: float = (j / 6.0 - 1.0) * PI * 0.5
			rib.append(Vector3(signf(a) * pow(absf(sin(a)), 0.72) * float(slice[1]), lerpf(slice[2], float(slice[3]) + 0.5, 1.0 - cos(a)), slice[0]))
		Kit.add(made, Kit.hose(rib, 0.13, 0.1, 7), wood.darkened(0.25), Vector3.ZERO)
	var mast: MeshInstance3D = Kit.add(made, Kit.tube(0.16, 0.3, 9.0), wood.darkened(0.2), -slide + Vector3(0, 4.4, 0))
	mast.rotation.x = 0.4 if half == 0 else -0.4
	Kit.add_mat(ship, Kit.bake(made), null, slide)
	made.free()
	_solid(world._crate(Vector3(4.6, 3.4, 8.6)), at + Vector3(0, 1.2, 0), turn)
	_glow(at + Vector3(0, 4.0, 0), Color(0.5, 0.9, 1.0), 14.0, 1.4)


func put_town(mid: Vector3) -> void:
	var stone: Color = Color(0.5, 0.56, 0.58)
	# A street of arches up to a square with steps.
	for i in 5:
		for side: float in [-1.0, 1.0]:
			var at: Vector3 = mid + Vector3(side * 3.4, 0, 8.0 + i * 5.0)
			at.y = world.height(at.x, at.z)
			Kit.add(into, Kit.tube(0.5, 0.62, 5.0), stone.darkened(0.08 * float(i % 3)), at + Vector3(0, 2.3, 0))
			Kit.add(into, Kit.box(Vector3(1.6, 0.4, 1.6)), stone, at + Vector3(0, 4.9, 0))
			_solid(world._drum(0.6, 5.0), at + Vector3(0, 2.4, 0))
		if i != 2:
			var top: Vector3 = mid + Vector3(0, 0, 8.0 + i * 5.0)
			top.y = world.height(top.x, top.z)
			for k in 9:
				var a: float = PI * (k + 0.5) / 9.0
				var block: MeshInstance3D = Kit.add(into, Kit.box(Vector3(1.3, 0.8, 1.2)), stone.lightened(0.05 * float(k % 2)), top + Vector3(cos(a) * 3.4, 5.0 + sin(a) * 2.6, 0))
				block.rotation.z = a - PI * 0.5
	for i in 4:
		Kit.add(into, Kit.box(Vector3(13.0 - i * 2.4, 0.5, 13.0 - i * 2.4)), stone.darkened(0.06 * i), mid + Vector3(0, 0.1 + i * 0.5, 0))
	_solid(world._crate(Vector3(11.0, 1.4, 11.0)), mid + Vector3(0, 0.5, 0))
	_solid(world._crate(Vector3(5.8, 0.7, 5.8)), mid + Vector3(0, 1.5, 0))
	# Houses with their roofs gone.
	for i in 7:
		var a: float = i * 0.9 + 0.5
		var at: Vector3 = mid + Vector3(sin(a) * 15.0, 0, cos(a) * 13.0 - 5.0)
		at.y = world.height(at.x, at.z)
		var house: Node3D = Node3D.new()
		into.add_child(house)
		house.position = at
		house.rotation.y = a * 2.0
		for side: float in [-1.0, 1.0]:
			Kit.add(house, Kit.box(Vector3(0.4, 3.4 - side * 0.5, 4.4)), stone.darkened(0.12), Vector3(2.2 * side, 1.4, 0))
		Kit.add(house, Kit.box(Vector3(4.4, 3.0, 0.4)), stone.darkened(0.05), Vector3(0, 1.2, -2.2))
		Kit.no_shadow(Kit.add(house, Kit.box(Vector3(0.8, 0.9, 0.44)), Color(0.4, 1.0, 0.85), Vector3(0.7, 1.6, -2.2), 1.6))
	_glow(mid + Vector3(0, 6.0, 0), Color(0.4, 1.0, 0.85), 24.0, 2.0)


func put_whale(at: Vector3, turn: float) -> void:
	var bone: Color = Color(0.86, 0.86, 0.8)
	var whale: Node3D = Node3D.new()
	into.add_child(whale)
	whale.position = at
	whale.rotation.y = turn
	var made: Node3D = Node3D.new()
	var back: Array = []
	for i in 24:
		var k: float = i / 23.0
		back.append(Vector3(0, 1.0 + sin(k * PI) * 1.5, -9.0 + k * 19.0))
	Kit.add(made, Kit.hose(back, 0.42, 0.1, 10, 0.4), bone, Vector3.ZERO)
	for i in 11:
		var from: Vector3 = back[2 + i]
		var tall: float = 3.5 - absf(i - 4.0) * 0.33
		Kit.add(made, Kit.tube(0.03, 0.12, 0.9), bone, from + Vector3(0, 0.55, 0)).rotation.x = 0.35
		for side: float in [-1.0, 1.0]:
			# Each rib leaves the spine, swings out, and comes back in at the tip.
			var rib: Array = []
			for j in 9:
				var a: float = j / 8.0 * PI * 0.86
				rib.append(from + Vector3(side * sin(a) * tall * 0.72, (cos(a) - 1.0) * tall * 0.62, j * 0.06))
			Kit.add(made, Kit.hose(rib, 0.15, 0.05, 7), bone.darkened(0.03 * (i % 3)), Vector3.ZERO)
	var skull: MeshInstance3D = Kit.add(made, Kit.lathe([Vector2(0.15, -3.4), Vector2(0.7, -2.0), Vector2(1.2, -0.4), Vector2(1.5, 0.8), Vector2(1.0, 1.7), Vector2(0.02, 1.9)], 18), bone, Vector3(0, 1.1, -10.8))
	skull.rotation.x = PI * 0.5
	skull.scale = Vector3(1.0, 1.0, 0.7)
	for side: float in [-1.0, 1.0]:
		var jaw: Array = []
		for j in 8:
			var k: float = j / 7.0
			jaw.append(Vector3(side * sin(k * PI * 0.5 + 0.08) * 1.7, 0.1 - k * 0.1, -14.4 + k * 5.0))
		Kit.add(made, Kit.hose(jaw, 0.1, 0.24, 8), bone.darkened(0.05), Vector3.ZERO)
		Kit.add(made, Kit.ball(0.32), Color(0.1, 0.12, 0.16), Vector3(1.2 * side, 1.3, -10.6))
	Kit.add_mat(whale, Kit.bake(made), null, Vector3.ZERO)
	made.free()
	_glow(at + Vector3(0, 3.0, 0), Color(0.6, 0.8, 1.0), 16.0, 1.2)


## A lighthouse at the bottom of the sea, still lit, with small lights going round it.
func _build_light() -> void:
	var at: Vector3 = sites.light
	var tower: Node3D = Node3D.new()
	add_child(tower)
	tower.position = at
	var pale: Color = Color(0.72, 0.76, 0.78)
	for i in 7:
		var r: float = 2.2 - i * 0.17
		Kit.add(tower, Kit.tube(r - 0.17, r, 1.7), pale if i % 2 == 0 else Color(0.35, 0.5, 0.56), Vector3(0, 0.6 + i * 1.7, 0))
	Kit.add(tower, Kit.tube(1.5, 1.3, 0.25), Color(0.25, 0.3, 0.34), Vector3(0, 12.0, 0))
	Kit.no_shadow(Kit.add(tower, Kit.tube(0.8, 0.8, 1.5), Color(1.0, 0.86, 0.5), Vector3(0, 12.9, 0), 5.0))
	Kit.add(tower, Kit.lathe([Vector2(1.3, 0), Vector2(0.9, 0.5), Vector2(0.15, 1.1), Vector2(0.05, 1.7)]), Color(0.35, 0.5, 0.56), Vector3(0, 13.7, 0))
	_solid(world._drum(2.1, 12.0), at + Vector3(0, 6.0, 0))
	_glow(at + Vector3(0, 13.0, 0), Color(1.0, 0.84, 0.5), 46.0, 6.0)
	_lamp = Node3D.new()
	tower.add_child(_lamp)
	_lamp.position.y = 13.0
	for side: float in [0.0, PI]:
		var beam: SpotLight3D = SpotLight3D.new()
		beam.light_color = Color(1.0, 0.88, 0.6)
		beam.light_energy = 10.0
		beam.spot_range = 50.0
		beam.spot_angle = 14.0
		beam.rotation.y = side
		_lamp.add_child(beam)
	for i in 14:
		var small: Node3D = _make_young()
		add_child(small)
		_young.append(small)


func _make_young() -> Node3D:
	var n: Node3D = Node3D.new()
	var skin: Color = Color(0.3, 0.26, 0.5)
	Kit.add(n, Kit.ball(0.4), skin, Vector3.ZERO).scale = Vector3(1.0, 0.95, 1.25)
	var mouth: MeshInstance3D = Kit.add(n, Kit.ball(0.26), Color(0.6, 0.15, 0.2), Vector3(0, -0.12, -0.32), 0.3)
	mouth.scale = Vector3(1.1, 0.4, 0.7)
	for side: float in [-1.0, 1.0]:
		Kit.no_shadow(Kit.add(n, Kit.ball(0.13), Color(1.0, 0.92, 0.55), Vector3(0.2 * side, 0.16, -0.36), 1.6))
		Kit.add(n, Kit.ball(0.06), Color(0.03, 0.0, 0.06), Vector3(0.2 * side, 0.15, -0.47))
		Kit.fin(n, [Vector3(0.35 * side, 0, 0), Vector3(0.8 * side, 0.12, 0.2), Vector3(0.4 * side, -0.05, 0.3)], skin.lightened(0.15))
	Kit.fin(n, [Vector3(0, 0, 0.45), Vector3(0, 0.35, 0.8), Vector3(0, -0.3, 0.8)], skin.lightened(0.15))
	Kit.add(n, Kit.tube(0.02, 0.03, 0.5), skin, Vector3(0, 0.55, -0.2)).rotation.x = -0.5
	Kit.no_shadow(Kit.add(n, Kit.ball(0.09), Color(0.45, 1.0, 0.85), Vector3(0, 0.8, -0.34), 6.0))
	return n


func _glow(at: Vector3, tint: Color, far: float, power: float) -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = tint
	lamp.light_energy = power
	lamp.omni_range = far
	into.add_child(lamp)
	lamp.position = at


## Cracks in the sea floor that breathe out. Sit in the bubbles to refill a tank.
func _build_vents() -> void:
	var rows: Array = [["garden", 7.0], ["kelp", 9.0], ["ship", 10.0], ["bell", 9.0], ["whale", 8.0], ["town", 12.0], ["town", -14.0], ["light", 8.0], ["light", -9.0]]
	for row: Array in rows:
		var at: Vector3 = sites[row[0]] + Vector3(row[1], 0, float(row[1]) * 0.5)
		at.y = world.height(at.x, at.z)
		vents.append(at)
		put_vent(at)


func put_vent(at: Vector3) -> void:
	Kit.add(into, Kit.lathe([Vector2(1.5, -0.3), Vector2(1.1, 0.35), Vector2(0.6, 0.6), Vector2(0.45, 0.3)], 11, 0.2), Color(0.3, 0.3, 0.36), at)
	Kit.no_shadow(Kit.add(into, Kit.ring(0.45, 0.6), Color(0.6, 1.0, 1.0), at + Vector3(0, 0.55, 0), 2.5))
	var air: GPUParticles3D = Kit.particles(46, 3.2, Color(0.85, 1.0, 1.0, 0.8), 0.32, Vector3(0.4, 0.05, 0.4), Vector2(1.6, 3.0), Vector3(0, 0.6, 0), 1.2)
	into.add_child(air)
	air.position = at + Vector3(0, 0.6, 0)
	_glow(at + Vector3(0, 1.8, 0), Color(0.6, 1.0, 1.0), 9.0, 1.6)


## Little silver fish that go round together and can't be caught.
func _build_schools() -> void:
	for key: String in ["garden", "ship", "kelp", "whale", "town", "bell"]:
		_schools.append(put_school(sites[key]))


func put_school(at: Vector3) -> Node3D:
	if _school == null:
		_school = MultiMesh.new()
		_school.transform_format = MultiMesh.TRANSFORM_3D
		_school.mesh = Kit.fish_body([0.01, 0.05, 0.075, 0.07, 0.045, 0.015, 0.05], 0.5, 0.6, Color(0.75, 0.88, 1.0), Color(0.55, 0.72, 0.9), 0.0, 0.0)
		_school.instance_count = 70
		for i in 70:
			var a: float = _rng.randf() * 1.5
			var r: float = _rng.randf_range(7.0, 10.5)
			# Along its own circle, so the whole school turns as one.
			var ahead: Vector3 = Vector3(cos(a), 0, -sin(a))
			_school.set_instance_transform(i, Transform3D(Basis.looking_at(ahead, Vector3.UP), Vector3(sin(a) * r, _rng.randf_range(-1.6, 1.6), cos(a) * r)))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _school
	node.material_override = Kit.material(Color(0.75, 0.88, 1.0), 0.12, 0.3)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	into.add_child(node)
	node.position = at + Vector3(0, minf(6.5, -at.y * 0.5), 0)
	if into != self:
		world.ocean.turns(node)
	return node


## Black stones that were here before the sea was, and what they're for.
func _build_secrets() -> void:
	secrets = [_floor(3.02, 84.0), _floor(0.42, 166.0), _floor(5.05, 150.0), _floor(3.5, 166.0)]
	var black: Color = Color(0.07, 0.09, 0.11)
	for i in 3:
		var stone: Node3D = Node3D.new()
		add_child(stone)
		stone.position = secrets[i]
		stone.rotation = Vector3(0.08, i * 1.9, -0.07)
		Kit.add(stone, Kit.lathe([Vector2(0.95, -0.6), Vector2(0.8, 1.4), Vector2(0.55, 3.3), Vector2(0.02, 3.9)], 8), black, Vector3.ZERO)
		_solid(world._drum(0.9, 4.0), secrets[i] + Vector3(0, 1.8, 0))
		var glow: StandardMaterial3D = Kit.material(Color(0.12, 0.3, 0.26), 0.3)
		for k in 3:
			for side in 4:
				var a: float = PI * 0.5 * side + PI / 8.0
				var mark: MeshInstance3D = Kit.add_mat(stone, Kit.ring(0.1, 0.16) if (k + i) % 2 == 0 else Kit.box(Vector3(0.3, 0.05, 0.05)), glow, Vector3(sin(a), 0, cos(a)) * (0.82 - k * 0.08) + Vector3(0, 0.8 + k * 0.7, 0))
				mark.rotation = Vector3(PI * 0.5, a, 0) if (k + i) % 2 == 0 else Vector3(0, a, 0.5)
		_glyphs.append(glow)
	# An eight-sided door, lying in a frame, going down.
	var door: Node3D = Node3D.new()
	add_child(door)
	door.position = secrets[3]
	Kit.add(door, Kit.lathe([Vector2(8.2, -1.5), Vector2(7.6, 0.7), Vector2(6.2, 0.9), Vector2(6.0, 0.35), Vector2(0.02, 0.35)], 8), black.lightened(0.05), Vector3.ZERO)
	var face: Texture2D = Kit.art("octagon_asleep")
	if face != null:
		var sign_board: Sprite3D = Sprite3D.new()
		sign_board.texture = face
		sign_board.pixel_size = 11.4 / 768.0
		sign_board.axis = Vector3.AXIS_Y
		sign_board.shaded = true
		sign_board.modulate = Color(0.55, 0.65, 0.65)
		door.add_child(sign_board)
		sign_board.position.y = 0.42
	for i in 3:
		var a: float = TAU * i / 3.0
		var lit: StandardMaterial3D = Kit.material(Color(0.12, 0.3, 0.26), 0.3)
		Kit.add_mat(door, Kit.ball(0.5), lit, Vector3(sin(a) * 7.0, 1.0, cos(a) * 7.0))
		_marks.append(lit)
	for i in 8:
		var a: float = TAU * (i + 0.5) / 8.0
		var pillar: MeshInstance3D = Kit.add(door, Kit.lathe([Vector2(0.9, -1.0), Vector2(0.65, 3.0 + i % 3), Vector2(0.8, 3.4 + i % 3), Vector2(0.02, 4.0 + i % 3)], 8), black, Vector3(sin(a) * 11.0, 0, cos(a) * 11.0))
		pillar.rotation = Vector3(cos(a) * 0.12, 0, -sin(a) * 0.12)
	_solid(world._drum(7.6, 1.2), secrets[3] + Vector3(0, 0.1, 0))
	_glow(secrets[3] + Vector3(0, 4.0, 0), Color(0.3, 1.0, 0.7), 16.0, 1.2)


func light_stones(lit: Array) -> void:
	var count: int = 0
	for i in 3:
		var on: bool = lit[i]
		count += int(on)
		_kindle(_glyphs[i], on)
	for i in 3:
		_kindle(_marks[i], i < count)


func _kindle(mat: StandardMaterial3D, on: bool) -> void:
	mat.emission = Color(0.35, 1.0, 0.7) if on else Color(0.12, 0.3, 0.26)
	mat.emission_energy_multiplier = 3.5 + sin(_t * 3.0) if on else 0.4


# ------------------------------------------------------------------ people

func _build_folk() -> void:
	for i in Kit.FOLK.size():
		var row: Array = Kit.FOLK[i]
		if int(row[1]) == 0:
			folk.append(Vector3(3.1, 0.6, 8.1))
			continue
		var mid: Vector3 = world.isles[int(row[1]) - 1].pos
		var at: Vector3 = world._on_isle(mid, row[2], row[3])
		folk.append(at)
		var one: Node3D = _make_person(i)
		add_child(one)
		one.position = at
		one.rotation.y = atan2(mid.x - at.x, mid.z - at.z)
		_people.append(one)
		var tag: Label3D = Label3D.new()
		tag.text = row[0]
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size = 48
		tag.outline_size = 14
		tag.pixel_size = 0.006
		tag.modulate = Color(1.0, 0.92, 0.72)
		one.add_child(tag)
		tag.position.y = 2.5
		_glow(at + Vector3(0, 2.4, 0), Color(1.0, 0.8, 0.5), 7.0, 1.4)


func _make_person(which: int) -> Node3D:
	var n: Node3D = Node3D.new()
	var dark: Color = Color(0.05, 0.04, 0.07)
	match which:
		1:
			# Barnacle Jo, walrus, former captain.
			var hide: Color = Color(0.56, 0.44, 0.4)
			Kit.add(n, Kit.lathe([Vector2(0.62, 0), Vector2(0.75, 0.45), Vector2(0.58, 1.1), Vector2(0.3, 1.45), Vector2(0.02, 1.5)]), Color(0.16, 0.2, 0.36), Vector3.ZERO)
			Kit.add(n, Kit.ball(0.44), hide, Vector3(0, 1.65, -0.05))
			for side: float in [-1.0, 1.0]:
				Kit.add(n, Kit.ball(0.2), hide.lightened(0.25), Vector3(0.14 * side, 1.52, -0.4))
				Kit.add(n, Kit.tube(0.05, 0.01, 0.42), Color(1.0, 0.97, 0.88), Vector3(0.12 * side, 1.26, -0.5))
				Kit.add(n, Kit.ball(0.05), dark, Vector3(0.17 * side, 1.78, -0.4))
				Kit.add(n, Kit.ball(0.17), hide, Vector3(0.7 * side, 0.85, -0.15))
			Kit.add(n, Kit.ball(0.07), dark, Vector3(0, 1.62, -0.55))
			var cap: Node3D = Kit.make_hat(2, Color.WHITE)
			n.add_child(cap)
			cap.position = Vector3(0, 1.95, 0)
			cap.scale = Vector3.ONE * 1.3
		2:
			# Moss, hermit crab. The shell has been in the family for years.
			var shell: Color = Color(0.45, 0.6, 0.35)
			for i in 14:
				var k: float = i / 13.0
				Kit.add(n, Kit.ball(0.75 - k * 0.55), shell.lerp(Color(0.8, 0.7, 0.45), float(i % 2) * 0.6), Vector3(sin(k * 9.0) * 0.4 * (1.0 - k), 0.8 + k * 1.3, 0.45 + cos(k * 9.0) * 0.3 * (1.0 - k)))
			Kit.add(n, Kit.ball(0.4), Color(1.0, 0.5, 0.3), Vector3(0, 0.6, -0.4))
			for side: float in [-1.0, 1.0]:
				Kit.add(n, Kit.tube(0.03, 0.04, 0.4), Color(1.0, 0.55, 0.35), Vector3(0.14 * side, 1.05, -0.6))
				Kit.add(n, Kit.ball(0.1), Color.WHITE, Vector3(0.14 * side, 1.28, -0.62))
				Kit.add(n, Kit.ball(0.05), dark, Vector3(0.14 * side, 1.28, -0.71))
				Kit.add(n, Kit.ball(0.22), Color(1.0, 0.45, 0.28), Vector3(0.55 * side, 0.45, -0.75)).scale = Vector3(0.8, 0.8, 1.3)
				for i in 3:
					var leg: MeshInstance3D = Kit.add(n, Kit.tube(0.03, 0.06, 0.7), Color(0.95, 0.45, 0.28), Vector3(0.55 * side, 0.28, -0.35 + i * 0.25))
					leg.rotation.z = 0.8 * side
		_:
			# Dr. Fathom, octopus, in a lab coat with too few sleeves.
			var purple: Color = Color(0.62, 0.36, 0.66)
			Kit.add(n, Kit.lathe([Vector2(0.55, 0.15), Vector2(0.46, 0.7), Vector2(0.34, 1.15), Vector2(0.02, 1.2)]), Color(0.95, 0.96, 0.98), Vector3.ZERO)
			var dome: MeshInstance3D = Kit.add(n, Kit.ball(0.5), purple, Vector3(0, 1.75, 0.06))
			dome.scale = Vector3(1.0, 1.15, 1.0)
			for side: float in [-1.0, 1.0]:
				Kit.add(n, Kit.ball(0.14), Color.WHITE, Vector3(0.19 * side, 1.68, -0.4))
				Kit.add(n, Kit.ball(0.07), dark, Vector3(0.19 * side, 1.68, -0.52))
				Kit.add(n, Kit.ring(0.14, 0.18), Color(0.9, 0.7, 0.3), Vector3(0.19 * side, 1.68, -0.5)).rotation.x = PI * 0.5
			for i in 8:
				var a: float = TAU * (i + 0.5) / 8.0
				var arm: Array = []
				for k in 10:
					var far: float = 0.25 + k * 0.1
					arm.append(Vector3(sin(a + k * 0.05) * far, 0.3 - 0.2 * sin(k * 0.45) + maxf(k - 6.0, 0.0) * 0.1, cos(a + k * 0.05) * far))
				Kit.add(n, Kit.hose(arm, 0.17, 0.035, 9), purple.lightened(0.05 * (i % 2)), Vector3.ZERO)
			Kit.add(n, Kit.box(Vector3(0.4, 0.5, 0.04)), Color(0.6, 0.42, 0.28), Vector3(0.45, 1.0, -0.5))
			Kit.add(n, Kit.box(Vector3(0.34, 0.42, 0.05)), Color(1.0, 0.98, 0.9), Vector3(0.45, 1.0, -0.51))
	return n


# ------------------------------------------------------------------ things to harpoon

func set_prey(data: Dictionary) -> void:
	for id: int in _prey.keys():
		if not data.has(id):
			drop_prey(id)
	for id: int in data:
		add_prey(id, data[id])


func add_prey(id: int, row: Array) -> void:
	if _prey.has(id):
		return
	var node: Node3D = Kit.make_fish(int(row[0]))
	add_child(node)
	node.visible = false
	_prey[id] = [node, row[0], row[1], row[2], row[3], row[4]]


func drop_prey(id: int) -> void:
	if _prey.has(id):
		_prey[id][0].queue_free()
		_prey.erase(id)


## Everyone works out where a fish is from the same clock, so nothing has to be sent.
static func swim_spot(row: Array, time: float) -> Vector3:
	var home: Vector3 = row[1]
	var r: float = row[2]
	var a: float = float(row[3]) + time * float(row[4]) / r
	return home + Vector3(cos(a) * r, sin(a * 1.7 + float(row[3])) * 0.9, sin(a) * r * 0.75)


func spot_of(id: int) -> Vector3:
	return _prey[id][0].position if _prey.has(id) else Vector3.ZERO


## The fish nearest the middle of the view, or 0.
func aimed(from: Vector3, look: Vector3, reach: float) -> int:
	var best: int = 0
	var least: float = 99.0
	for id: int in _prey:
		var node: Node3D = _prey[id][0]
		if not node.visible:
			continue
		var to: Vector3 = node.position - from
		var far: float = to.length()
		# Small or close fish get a more forgiving aim.
		var angle: float = look.angle_to(to)
		if far > reach or angle > 0.09 + 0.55 / maxf(far, 1.0):
			continue
		if angle < least:
			least = angle
			best = id
	return best


func name_of(id: int) -> String:
	return Kit.FISH[int(_prey[id][1])][0] if _prey.has(id) else ""


func flinch(id: int) -> void:
	if not _prey.has(id):
		return
	var node: Node3D = _prey[id][0]
	var size: Vector3 = Vector3.ONE * float(Kit.FISH[int(_prey[id][1])][5])
	var tw: Tween = node.create_tween()
	tw.tween_property(node, "scale", size * 1.35, 0.08)
	tw.tween_property(node, "scale", size, 0.3)


## The harpoon: a line that snaps out and fades.
func shoot(from: Vector3, to: Vector3, hit: bool) -> void:
	var span: Vector3 = to - from
	if span.length() < 0.3:
		return
	var mat: StandardMaterial3D = Kit.material(Color(0.9, 1.0, 1.0, 0.9), 1.5)
	var line: MeshInstance3D = Kit.add_mat(self, Kit.tube(0.018, 0.018, span.length()), mat, (from + to) * 0.5)
	Kit.no_shadow(line)
	if absf(span.normalized().y) < 0.999:
		line.quaternion = Quaternion(Vector3.UP, span.normalized())
	var tw: Tween = create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(line.queue_free)
	puff(to, 14 if hit else 6)


func puff(at: Vector3, amount: int) -> void:
	var p: GPUParticles3D = Kit.particles(amount, 1.1, Color(0.85, 1.0, 1.0, 0.8), 0.2, Vector3(0.25, 0.25, 0.25), Vector2(0.5, 1.6), Vector3(0, 1.5, 0), 1.0)
	p.one_shot = true
	p.explosiveness = 0.9
	add_child(p)
	p.position = at
	p.emitting = true
	get_tree().create_timer(1.8).timeout.connect(p.queue_free)


## Islanders turn to look at you, bounce a bit, and hop while they talk.
func _mingle(i: int, delta: float, eye: Vector3) -> void:
	var one: Node3D = _people[i]
	var home: Vector3 = folk[i + 1]
	var way: Vector3 = eye - home
	var near: bool = Vector2(way.x, way.z).length() < 11.0 and way.y > -2.0
	var chatty: float = 1.0 if talking == Kit.FOLK[i + 1][0] else 0.0
	if near:
		one.rotation.y = lerp_angle(one.rotation.y, atan2(-way.x, -way.z), clampf(delta * 3.5, 0.0, 1.0))
	var beat: float = absf(sin(_t * 8.5)) * chatty
	one.position.y = home.y + beat * 0.16 + absf(sin(_t * 1.7 + i)) * 0.03
	one.scale = Vector3(1.0 - beat * 0.05, 1.0 + sin(_t * 1.8 + i * 2.0) * 0.015 + beat * 0.08, 1.0 - beat * 0.05)
	one.rotation.z = sin(_t * 1.1 + i) * 0.035 + sin(_t * 6.0) * 0.06 * chatty


func tick(delta: float, time: float, eye: Vector3) -> void:
	_t += delta
	var wet: bool = eye.y < 0.5
	for id: int in _prey:
		var row: Array = _prey[id]
		var node: Node3D = row[0]
		var path: Array = [row[1], row[2], row[3], row[4], row[5]]
		var at: Vector3 = swim_spot(path, time)
		node.visible = wet and at.distance_to(eye) < 48.0
		if not node.visible:
			node.position = at
			continue
		var way: Vector3 = swim_spot(path, time + 0.15) - at
		node.position = at
		if Vector2(way.x, way.z).length() > 0.0005:
			node.rotation.y = atan2(-way.x, -way.z)
		match int(Kit.FISH[int(row[1])][8]):
			5:
				# Jellies pulse instead of swimming.
				var beat: float = 1.0 + sin(_t * 2.6 + id) * 0.12
				var size: float = Kit.FISH[int(row[1])][5]
				node.scale = Vector3(size * beat, size * (2.0 - beat), size * beat)
				node.rotation.y = 0.0
			6:
				node.rotation.x = sin(_t * 1.6 + id) * 0.12
			_:
				node.rotation.z = sin(_t * 2.2 + id) * 0.08
	for i in _schools.size():
		_schools[i].visible = wet
		_schools[i].rotation.y += delta * 0.22
	_lamp.rotation.y += delta * 0.45
	for i in _young.size():
		var a: float = _t * (0.16 + 0.015 * float(i % 4)) + i * 0.9
		var r: float = 5.0 + 1.3 * float(i % 5)
		_young[i].position = sites.light + Vector3(cos(a) * r, 7.5 + float(i % 6) * 1.5 + sin(_t * 0.8 + i) * 0.5, sin(a) * r)
		_young[i].rotation.y = -a + PI
	for i in _people.size():
		_mingle(i, delta, eye)
