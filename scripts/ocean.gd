extends Node3D
## The endless part of the deep sea. Everything past the home waters is worked out from one number, the run's
## seed, so every player gets the same ocean and nothing has to be sent. Only what's near you is ever built.
## A sector is a square of sea that may hold an island and something on the bottom. A tile is a square of sea floor.

const Kit := preload("res://scripts/kit.gd")
const TILE: float = 100.0
const STEP: float = 5.0
const SECTOR: float = 170.0
const CALM: float = 285.0  # islands start about here, and the biggest ones a bit farther out
const ISLE_FAR: float = 370.0  # how close an island has to be before it's built
const SITE_FAR: float = 160.0
const TILE_FAR: float = 135.0

## What an island is for. The first six match the kinds on every other map.
const WRECK: int = 1
const GROVE: int = 2
const SPRING: int = 4
const SHRINE: int = 5
const TREASURE: int = 6
const VOLCANO: int = 7
const LAVA: float = 11.82  # how high it stands in a crater
const ARCH: int = 8
const ISLE_KINDS: Array[int] = [WRECK, WRECK, GROVE, GROVE, GROVE, SPRING, SPRING, SHRINE, TREASURE, TREASURE, VOLCANO, ARCH]
const HINTS: Dictionary = {
	WRECK: "Salvage crates on the beach", GROVE: "Berries, and a warm brazier", SPRING: "Soak to get warm and heal",
	SHRINE: "Offer a fish for a blessing", TREASURE: "Dig where X marks the spot", VOLCANO: "The lava at the top is as hot as it looks", ARCH: "Older than the sea around it",
}

## sand, grass, grass root, grass tip, rock, the trees that grow there
const BIOMES: Array = [
	[Color(0.94, 0.84, 0.64), Color(0.32, 0.54, 0.26), Color(0.15, 0.38, 0.17), Color(0.62, 0.84, 0.36), Color(0.44, 0.44, 0.48), ["round", "pine"]],
	[Color(0.99, 0.93, 0.78), Color(0.42, 0.64, 0.28), Color(0.18, 0.45, 0.2), Color(0.76, 0.92, 0.4), Color(0.55, 0.5, 0.48), ["palm"]],
	[Color(0.82, 0.88, 0.95), Color(0.88, 0.93, 0.98), Color(0.55, 0.68, 0.75), Color(0.95, 0.98, 1.0), Color(0.62, 0.74, 0.84), ["frost"]],
	[Color(0.72, 0.55, 0.45), Color(0.66, 0.4, 0.2), Color(0.42, 0.2, 0.12), Color(0.98, 0.62, 0.26), Color(0.36, 0.3, 0.32), ["autumn"]],
	[Color(0.55, 0.56, 0.68), Color(0.24, 0.42, 0.44), Color(0.1, 0.24, 0.3), Color(0.35, 0.85, 0.75), Color(0.32, 0.32, 0.46), ["mushroom"]],
]
const FIRST: Array[String] = ["Lantern", "Widow's", "Copper", "Salt", "Gull", "Whistling", "Crooked", "Sleeping", "Kettle", "Ember", "Hollow", "Drifter's", "Barnacle", "Thimble", "Quiet", "Tin", "Marrow", "Driftwood", "Candle", "Old Tom's", "Pocket", "Splinter", "Harpoon", "Sunday"]
const LAST: Array[String] = ["Rest", "Rock", "Key", "Holm", "Tooth", "Landing", "Head", "Cay", "Point", "Hook", "Isle", "Shoal", "Knuckle", "Hat", "Crown", "Reach"]

enum Site { SHIP, TOWN, WHALE, CRYSTAL, HEAD, GARDEN, KELP, VENTS }

var world: Node3D
var seed_now: int = 0

var _wide: FastNoiseLite = FastNoiseLite.new()  # plains and deeps
var _cut: FastNoiseLite = FastNoiseLite.new()  # long narrow trenches
var _fine: FastNoiseLite = FastNoiseLite.new()  # bumps
var _lands: Dictionary = {}  # sector -> its island
var _cells: Dictionary = {}  # sector -> its island, what's on the bottom, and any air
var _isles: Dictionary = {}  # sector -> node
var _sites: Dictionary = {}  # sector -> node
var _tiles: Dictionary = {}  # tile -> node
var _jobs: Array[Dictionary] = []  # being worked out on other threads
var _waiting: Dictionary = {}  # what those jobs are for, so nothing is asked for twice
var _check_t: float = 0.0
var _ground: StandardMaterial3D
var _bottom: StandardMaterial3D
var _turf: Array[ShaderMaterial] = []
var _turners: Array[Node3D] = []
var _steps: Array = []  # [the node it belongs to, what's left to build on it], one each frame
var _houses: Dictionary = {}  # welded once for each pair of colours
var _hung: Dictionary = {}  # and one dried fish of each kind
var _stall: ArrayMesh


func _ready() -> void:
	_ground = _earth(0.35, 0.7)
	_bottom = _earth(0.2, 0.8)
	for row: Array in BIOMES:
		var mat: ShaderMaterial = world._grass_mat.duplicate()
		mat.set_shader_parameter("root", row[2])
		mat.set_shader_parameter("tip", row[3])
		_turf.append(mat)
	_fine.seed = 23
	_fine.frequency = 0.1


func _exit_tree() -> void:
	_drain()


func _earth(size: float, bump: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.normal_enabled = true
	mat.normal_texture = world._noise_map(0.05, 5.0)
	mat.normal_scale = bump
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * size
	return mat


## Throws away the old ocean and starts another. The same number always makes the same one.
func start(number: int) -> void:
	if number == seed_now:
		return
	_drain()
	seed_now = number
	_wide.seed = number
	_wide.frequency = 0.0032
	_wide.fractal_octaves = 3
	_cut.seed = number + 7
	_cut.frequency = 0.0021
	_cut.fractal_octaves = 2
	_lands.clear()
	_cells.clear()
	for book: Dictionary in [_isles, _sites, _tiles]:
		for key: Vector2i in book:
			book[key].queue_free()
		book.clear()
	_turners.clear()
	_steps.clear()
	_check_t = 0.0


## Things that go slowly round while they exist.
func turns(node: Node3D) -> void:
	_turners.append(node)


func _drain() -> void:
	for job: Dictionary in _jobs:
		WorkerThreadPool.wait_for_task_completion(job.task)
	_jobs.clear()
	_waiting.clear()


# ------------------------------------------------------------------ what is where

func sector_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / SECTOR), floori(p.z / SECTOR))


## The island in a sector, or an empty one. Kept apart from the rest, so that working out a height never needs a height.
func cell_isle(key: Vector2i) -> Dictionary:
	if _lands.has(key):
		return _lands[key]
	if _lands.size() > 9000:
		_lands.clear()
	var rng: RandomNumberGenerator = _dice(key, 0)
	var at: Vector3 = Vector3((key.x + 0.5) * SECTOR + rng.randf_range(-38.0, 38.0), 0, (key.y + 0.5) * SECTOR + rng.randf_range(-38.0, 38.0))
	var kind: int = ISLE_KINDS[rng.randi() % ISLE_KINDS.size()]
	# Mostly small, some middling, and now and then a place big enough to get lost on.
	var luck: float = rng.randf()
	var big: float = rng.randf_range(10.0, 15.0) if luck < 0.34 else (rng.randf_range(17.0, 29.0) if luck < 0.7 else rng.randf_range(34.0, 54.0))
	var biome: int = rng.randi() % BIOMES.size()
	if kind == VOLCANO:
		big = rng.randf_range(26.0, 40.0)
		biome = 3
	var called: String = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
	var hill: float = 16.0 if kind == VOLCANO else rng.randf_range(0.35, 1.0) * clampf((big - 11.0) * 0.42, 0.0, 14.0)
	var number: int = rng.randi() % 100000
	var isle: Dictionary = {}
	# Large islands have a village as well, off to one side.
	var way: float = rng.randf() * TAU
	var camp: Vector3 = at + Vector3(sin(way), 0, cos(way)) * big * 0.55
	if rng.randf() < 0.82 and at.length() > CALM + big * 2.2:
		isle = {"key": key, "name": called, "kind": kind, "pos": at, "size": big, "biome": biome, "seed": number, "hill": hill, "camp": camp, "lived_in": big > 32.0 and kind != VOLCANO}
	_lands[key] = isle
	return isle


func _dice(key: Vector2i, extra: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (seed_now * 73856093) ^ (key.x * 19349663) ^ (key.y * 83492791) ^ (extra * 50331653)
	rng.randi()
	return rng


## Everything there is to know about one sector. Never changes for a given seed.
func cell(key: Vector2i) -> Dictionary:
	if _cells.has(key):
		return _cells[key]
	if _cells.size() > 4000:
		_cells.clear()
	var isle: Dictionary = cell_isle(key)
	var rng: RandomNumberGenerator = _dice(key, 1)
	var out: Dictionary = {"key": key, "isle": isle, "site": {}, "vents": []}
	var from: Vector3 = Vector3((key.x + 0.5) * SECTOR, 0, (key.y + 0.5) * SECTOR) if isle.is_empty() else isle.pos
	var turn: float = rng.randf() * TAU
	var away: float = rng.randf_range(0.0, 40.0) if isle.is_empty() else float(isle.size) + rng.randf_range(62.0, 84.0)
	var spot: Vector3 = from + Vector3(sin(turn), 0, cos(turn)) * away
	var what: int = rng.randi() % Site.size()
	spot.y = world.height(spot.x, spot.z) if spot.length() > 270.0 else 0.0
	# Never on somebody else's beach.
	if rng.randf() < 0.85 and spot.y < -9.0:
		out.site = {"kind": what, "pos": spot, "turn": rng.randf() * TAU, "seed": rng.randi() % 100000}
		for i in 4 if what == Site.VENTS else 1:
			var a: float = turn + 1.0 + i * 1.6
			var hole: Vector3 = spot + Vector3(sin(a), 0, cos(a)) * (6.0 + i * 2.0 if what == Site.VENTS else 13.0)
			hole.y = world.height(hole.x, hole.z)
			out.vents.append(hole)
	_cells[key] = out
	return out


func _around(p: Vector3, reach: int = 1) -> Array[Dictionary]:
	var mid: Vector2i = sector_of(p)
	var found: Array[Dictionary] = []
	for i in range(-reach, reach + 1):
		for j in range(-reach, reach + 1):
			found.append(cell(mid + Vector2i(i, j)))
	return found


## The sectors close enough to matter to somebody here.
func nearby(p: Vector3) -> Array[Dictionary]:
	return _around(p)


## The island you're standing on or just off, or an empty one.
func isle_at(p: Vector3) -> Dictionary:
	if Vector2(p.x, p.z).length() < CALM - 80.0:
		return {}
	for c in _around(p):
		if not c.isle.is_empty() and _flat(p, c.isle.pos) < float(c.isle.size) + 9.0:
			return c.isle
	return {}


func isles_near(p: Vector3, far: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for c in _around(p, ceili(far / SECTOR)):
		if not c.isle.is_empty() and _flat(p, c.isle.pos) < far:
			found.append(c.isle)
	return found


func sites_near(p: Vector3, far: float) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for c in _around(p):
		if not c.site.is_empty() and _flat(p, c.site.pos) < far:
			found.append(c.site.pos)
	return found


func vents_near(p: Vector3) -> Array[Vector3]:
	var found: Array[Vector3] = []
	if Vector2(p.x, p.z).length() < 200.0:
		return found
	for c in _around(p):
		for at: Vector3 in c.vents:
			if _flat(p, at) < 40.0:
				found.append(at)
	return found


## 1 to 6 like any other place, 3 over the deepest water, or 0.
func kind_at(p: Vector3) -> int:
	var isle: Dictionary = isle_at(p)
	if not isle.is_empty():
		return int(isle.kind) if int(isle.kind) < VOLCANO else 0
	return 3 if Vector2(p.x, p.z).length() > 250.0 and bed(p.x, p.z) < -56.0 else 0


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ------------------------------------------------------------------ the shape of it

## The open floor: wide plains, long rises, and trenches that go a very long way down.
func bed(x: float, z: float) -> float:
	var down: float = 35.0 + _wide.get_noise_2d(x, z) * 38.0
	down += 26.0 * smoothstep(0.9, 1.0, 1.0 - absf(_cut.get_noise_2d(x, z)) * 1.6)
	return -clampf(down, 12.0, 66.0) + _fine.get_noise_2d(x * 0.3, z * 0.3) * 2.4 + _fine.get_noise_2d(x, z) * 0.5


## The islands on their own. Far from any of them this is a long way down.
func land(x: float, z: float) -> float:
	var top: float = -90.0
	var mid: Vector2i = Vector2i(floori(x / SECTOR), floori(z / SECTOR))
	for i in range(-1, 2):
		for j in range(-1, 2):
			var isle: Dictionary = cell_isle(mid + Vector2i(i, j))
			if not isle.is_empty():
				top = maxf(top, rise(isle, x, z))
	return top


func rise(isle: Dictionary, x: float, z: float) -> float:
	var mid: Vector3 = isle.pos
	var far: float = Vector2(x - mid.x, z - mid.z).length()
	var size: float = isle.size
	if far > size + 76.0:
		return -90.0
	var shift: float = float(isle.seed) * 0.13
	# Bays and headlands. The middle stays flat, because something is standing there.
	var r: float = far + _fine.get_noise_2d(x * 0.42 + shift, z * 0.42) * size * 0.42 * smoothstep(7.0, 13.0, far)
	var h: float = 0.72 + _fine.get_noise_2d(x * 1.2, z * 1.2) * 0.22
	if int(isle.kind) == VOLCANO:
		h += 16.0 * smoothstep(size * 0.92, 7.0, r) - 6.5 * smoothstep(7.5, 3.5, r)
	else:
		var lumps: float = clampf(_fine.get_noise_2d(x * 0.3, z * 0.3 + shift) * 1.8 + 0.45, 0.0, 1.0)
		h += float(isle.hill) * lumps * smoothstep(8.0, 8.0 + size * 0.4, r) * (1.0 - smoothstep(size * 0.55, size * 0.95, r))
	if isle.lived_in:
		# Level ground for the houses.
		var near: float = Vector2(x - isle.camp.x, z - isle.camp.z).length()
		h = lerpf(1.5, h, smoothstep(8.5, 14.0, near))
	if r > size:
		var past: float = r - size
		h -= past * 0.3 if past < 14.0 else 4.2 + (past - 14.0) * 1.15
	return h


# ------------------------------------------------------------------ keeping up with you

func tick(delta: float, eye: Vector3) -> void:
	var t9: int = Time.get_ticks_usec()
	tick_x(delta, eye)
	if Time.get_ticks_usec() - t9 > 6000:
		print('TICKS ocean.gd tick ', Time.get_ticks_usec() - t9, ' at ', Engine.get_process_frames())

func tick_x(delta: float, eye: Vector3) -> void:
	for node in _turners:
		node.rotation.y += delta * 0.25
	# A slow computer has fewer frames to do it in, so it does more in each.
	var until: int = Time.get_ticks_usec() + int(clampf(delta * 0.15, 0.002, 0.04) * 1e6)
	while true:
		if _steps.is_empty():
			_finish_one()
			break
		_next_step()
		if Time.get_ticks_usec() > until:
			break
	_check_t -= delta
	if _check_t > 0.0 or seed_now == 0 or eye.y < -150.0:
		return
	_check_t = 0.25
	_drop_far(_isles, eye, ISLE_FAR + 90.0)
	_drop_far(_sites, eye, SITE_FAR + 70.0)
	for key: Vector2i in _tiles.keys():
		var middle: Vector3 = Vector3((key.x + 0.5) * TILE, 0, (key.y + 0.5) * TILE)
		if _flat(eye, middle) > TILE_FAR + 130.0:
			_tiles[key].queue_free()
			_tiles.erase(key)
	if _jobs.size() > 3 or _steps.size() > 40:
		return
	# The floor under you comes first, then whatever is closest.
	if Vector2(eye.x, eye.z).length() > 40.0:
		_want_tiles(eye)
	for c in _around(eye, 2):
		if not c.isle.is_empty() and not _isles.has(c.key) and not _waiting.has([0, c.key]) and _flat(eye, c.isle.pos) < ISLE_FAR and _jobs.size() < 4:
			_begin(0, c.key, _shape_isle.bind(c.isle))
		if not c.site.is_empty() and not _sites.has(c.key) and _flat(eye, c.site.pos) < SITE_FAR:
			var t0: int = Time.get_ticks_usec()
			_build_site(c)
			print('SITE ', c.site.kind, ' ', Time.get_ticks_usec() - t0)
			return


func _want_tiles(eye: Vector3) -> void:
	var t9: int = Time.get_ticks_usec()
	_want_tiles_x(eye)
	if Time.get_ticks_usec() - t9 > 6000:
		print('TICKS ocean.gd _want_tiles ', Time.get_ticks_usec() - t9, ' at ', Engine.get_process_frames())

func _want_tiles_x(eye: Vector3) -> void:
	var here: Vector2i = Vector2i(floori(eye.x / TILE), floori(eye.z / TILE))
	var best: Vector2i = here
	var least: float = 9999.0
	for i in range(-2, 3):
		for j in range(-2, 3):
			var key: Vector2i = here + Vector2i(i, j)
			# The home waters have a floor already.
			if (key.x >= -2 and key.x <= 1 and key.y >= -2 and key.y <= 1) or _tiles.has(key) or _waiting.has([1, key]):
				continue
			var near: Vector2 = Vector2(clampf(eye.x, key.x * TILE, (key.x + 1) * TILE) - eye.x, clampf(eye.z, key.y * TILE, (key.y + 1) * TILE) - eye.z)
			if near.length() < least:
				least = near.length()
				best = key
	if least < TILE_FAR:
		_begin(1, best, _shape_tile.bind(best, _isles_by(best)))


## Every island that could reach this tile. Found here, so the other thread never touches the lists.
func _isles_by(tile: Vector2i) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var mid: Vector2i = sector_of(Vector3((tile.x + 0.5) * TILE, 0, (tile.y + 0.5) * TILE))
	for i in range(-1, 2):
		for j in range(-1, 2):
			var isle: Dictionary = cell_isle(mid + Vector2i(i, j))
			if not isle.is_empty():
				found.append(isle)
	return found


func _drop_far(book: Dictionary, eye: Vector3, far: float) -> void:
	var t9: int = Time.get_ticks_usec()
	_drop_far_x(book, eye, far)
	if Time.get_ticks_usec() - t9 > 6000:
		print('TICKS ocean.gd _drop_far ', Time.get_ticks_usec() - t9, ' at ', Engine.get_process_frames())

func _drop_far_x(book: Dictionary, eye: Vector3, far: float) -> void:
	for key: Vector2i in book.keys():
		if _flat(eye, book[key].get_meta("mid")) > far:
			for part in book[key].find_children("*", "Node3D", true, false):
				_turners.erase(part)
			book[key].queue_free()
			book.erase(key)


## Sums go to another thread. Nodes are only ever made here. What's bound last arrives first, so "out" leads.
func _begin(sort: int, key: Vector2i, work: Callable) -> void:
	var out: Dictionary = {}
	_waiting[[sort, key]] = true
	_jobs.append({"sort": sort, "key": key, "out": out, "task": WorkerThreadPool.add_task(work.bind(out))})


## An island goes up in stages, a frame apart, so sailing past one never makes the picture stick.
func _next_step() -> void:
	var step: Array = _steps.pop_front()
	if not is_instance_valid(step[0]) or step[0].is_queued_for_deletion():
		return
	var before: Node3D = world.into
	world.into = step[0]
	world.tree_sort = step[2]
	var t0: int = Time.get_ticks_usec()
	step[1].call()
	if Time.get_ticks_usec() - t0 > 4000:
		print('SLOW step ', step[1], ' ', Time.get_ticks_usec() - t0)
	world.into = before
	world.tree_sort = ""


func _later(node: Node3D, what: Callable, sort: String = "") -> void:
	_steps.append([node, what, sort])


## Tufts are too small to see from the next island.
func thin_grass() -> void:
	for key: Vector2i in _isles:
		if is_instance_valid(_isles[key]) and _isles[key].has_meta("turf"):
			var turf: MultiMeshInstance3D = _isles[key].get_meta("turf")
			turf.multimesh.visible_instance_count = int(turf.multimesh.instance_count * [0.3, 0.65, 1.0][world.detail])


func _finish_one() -> void:
	for i in _jobs.size():
		var job: Dictionary = _jobs[i]
		if not WorkerThreadPool.is_task_completed(job.task):
			continue
		WorkerThreadPool.wait_for_task_completion(job.task)
		_jobs.remove_at(i)
		_waiting.erase([job.sort, job.key])
		var t0: int = Time.get_ticks_usec()
		if job.sort == 0:
			_build_isle(cell(job.key).isle, job.out)
		else:
			_build_tile(job.key, job.out)
		if Time.get_ticks_usec() - t0 > 4000:
			print('SLOW job ', job.sort, ' ', Time.get_ticks_usec() - t0)
		return


# ------------------------------------------------------------------ sums (these run on another thread)

## Ground as rings round a middle, or as a square grid, with smooth normals and faces to stand on.
func _weave(out: Dictionary, spots: PackedVector3Array, tints: PackedColorArray, wide: int, loops: bool) -> void:
	var tall: int = spots.size() / wide
	var index: PackedInt32Array = PackedInt32Array()
	var normals: PackedVector3Array = PackedVector3Array()
	normals.resize(spots.size())
	var faces: PackedVector3Array = PackedVector3Array()
	for i in tall - 1:
		for j in wide if loops else wide - 1:
			var a: int = i * wide + j
			var b: int = i * wide + (j + 1) % wide
			for tri: Array in [[a, b + wide, a + wide], [a, b, b + wide]] if loops else [[a, b, a + wide], [b, b + wide, a + wide]]:
				var n: Vector3 = (spots[tri[2]] - spots[tri[0]]).cross(spots[tri[1]] - spots[tri[0]])
				for corner: int in tri:
					index.append(corner)
					faces.append(spots[corner])
					normals[corner] += n
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length_squared() > 0.0 else Vector3.UP
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = tints
	arrays[Mesh.ARRAY_INDEX] = index
	out.arrays = arrays
	out.faces = faces


func _pack(into: PackedFloat32Array, turn: Basis, at: Vector3) -> void:
	into.append_array([turn.x.x, turn.y.x, turn.z.x, at.x, turn.x.y, turn.y.y, turn.z.y, at.y, turn.x.z, turn.y.z, turn.z.z, at.z])


func _shape_isle(out: Dictionary, isle: Dictionary) -> void:
	var mid: Vector3 = isle.pos
	var size: float = isle.size
	var row: Array = BIOMES[int(isle.biome)]
	var sand: Color = row[0]
	var grass: Color = row[1]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = isle.seed
	var spots: PackedVector3Array = PackedVector3Array()
	var tints: PackedColorArray = PackedColorArray()
	var r: float = 0.05
	var burnt: bool = int(isle.kind) == VOLCANO
	var columns: int = clampi(int(size * 4.2), 84, 200)
	# Everything is measured from the island's middle, so it stays sharp however far out it is.
	while r < size * 1.4 + 26.0:
		for j in columns:
			var a: float = TAU * j / columns
			var x: float = sin(a) * r
			var z: float = cos(a) * r
			var h: float = maxf(rise(isle, mid.x + x, mid.z + z), bed(mid.x + x, mid.z + z))
			var patch: float = _fine.get_noise_2d((mid.x + x) * 2.2, (mid.z + z) * 2.2)
			var tint: Color = sand.lightened(clampf(patch * 0.2 + 0.03, 0.0, 1.0))
			if h < 0.1:
				tint = sand.darkened(0.28)
			if h < -0.4:
				tint = sand.darkened(0.3).lerp(world.sea_tint(mid.x + x, mid.z + z, h), clampf((-h - 0.4) / 2.5, 0.0, 1.0))
			elif burnt and h > 2.0:
				tint = tint.lerp(Color(0.2, 0.17, 0.19), clampf((h - 2.0) * 0.5, 0.0, 1.0))
			else:
				tint = tint.lerp(grass.lightened(clampf(patch * 0.25 + 0.05, 0.0, 1.0)), smoothstep(0.5, 0.78, h + patch * 0.12) * (1.0 - smoothstep(size * 0.72, size * 0.92, r + patch * 4.0)))
			spots.append(Vector3(x, h, z))
			tints.append(tint)
		r += 0.8 if r < size + 4.0 else 2.6
	_weave(out, spots, tints, columns, true)
	# Grass, then trees, then rocks.
	var blades: PackedFloat32Array = PackedFloat32Array()
	if not burnt:
		for i in mini(int(size * size * 4.2), 7500):
			var a: float = rng.randf() * TAU
			var far: float = sqrt(rng.randf()) * size * 0.86
			var at: Vector3 = Vector3(sin(a) * far, 0, cos(a) * far)
			at.y = rise(isle, mid.x + at.x, mid.z + at.z)
			if far < 4.6 or at.y < 0.62 or _fine.get_noise_2d((mid.x + at.x) * 2.2, (mid.z + at.z) * 2.2) < -0.18:
				continue
			_pack(blades, Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.4)), at - Vector3(0, 0.04, 0))
	out.grass = blades
	var trees: Array = []
	for i in int(size * 0.3) if burnt else mini(int(size * 0.9 + size * size * 0.028), 120):
		var a: float = rng.randf() * TAU
		var far: float = rng.randf_range(8.5, maxf(size * 0.84, 9.0))
		var at: Vector3 = Vector3(sin(a) * far, 0, cos(a) * far)
		at.y = rise(isle, mid.x + at.x, mid.z + at.z)
		var clear_of: bool = at.y > 0.5 and (not burnt or at.y < 3.0)
		if isle.lived_in and Vector2(mid.x + at.x - isle.camp.x, mid.z + at.z - isle.camp.z).length() < 10.5:
			clear_of = false
		for other: Array in trees:
			clear_of = clear_of and at.distance_to(other[0]) > 2.6
		if clear_of:
			trees.append([at, rng.randf_range(0.8, 1.35), rng.randf() * TAU, rng.randi()])
	out.trees = trees
	var stones: Array = []
	for i in int(size * 0.8):
		var a: float = rng.randf() * TAU
		var far: float = size + rng.randf_range(-3.0, 5.0)
		var at: Vector3 = Vector3(sin(a) * far, 0, cos(a) * far)
		at.y = rise(isle, mid.x + at.x, mid.z + at.z)
		stones.append([at, Vector3(rng.randf_range(0.5, 1.7), rng.randf_range(0.4, 1.2), rng.randf_range(0.5, 1.5)), rng.randf() * TAU])
	out.stones = stones


func _shape_tile(out: Dictionary, key: Vector2i, near: Array[Dictionary]) -> void:
	var side: int = int(TILE / STEP) + 1
	var from: Vector3 = Vector3(key.x * TILE, 0, key.y * TILE)
	var spots: PackedVector3Array = PackedVector3Array()
	var tints: PackedColorArray = PackedColorArray()
	for i in side:
		for j in side:
			var x: float = j * STEP
			var z: float = i * STEP
			var h: float = world.sea_bed(from.x + x, from.z + z)
			var sunk: float = 0.0
			for isle in near:
				var far: float = Vector2(from.x + x - isle.pos.x, from.z + z - isle.pos.z).length()
				if far < float(isle.size) + 80.0:
					h = maxf(h, rise(isle, from.x + x, from.z + z))
				# Passes underneath the island's own, finer ground.
				if far < float(isle.size) * 1.4 + 20.0:
					sunk = 2.2
			spots.append(Vector3(x, h - sunk, z))
			tints.append(world.sea_tint(from.x + x, from.z + z, h))
	_weave(out, spots, tints, side, false)
	# Whatever grows here depends on how deep it is, and gathers in patches.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = (seed_now * 31) ^ (key.x * 9176) ^ (key.y * 53987)
	var rows: Array = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	for i in 330:
		var x: float = rng.randf() * TILE
		var z: float = rng.randf() * TILE
		# Read off the grid, which is quicker than working it out again and always touches the floor.
		var gx: int = mini(int(x / STEP), side - 2)
		var gz: int = mini(int(z / STEP), side - 2)
		var fx: float = x / STEP - gx
		var fz: float = z / STEP - gz
		var y: float = lerpf(lerpf(spots[gz * side + gx].y, spots[gz * side + gx + 1].y, fx), lerpf(spots[(gz + 1) * side + gx].y, spots[(gz + 1) * side + gx + 1].y, fx), fz)
		if y > -4.0:
			continue
		var rich: float = _wide.get_noise_2d((from.x + x) * 5.0 + 300.0, (from.z + z) * 5.0)
		var weedy: float = _wide.get_noise_2d((from.x + x) * 4.0, (from.z + z) * 4.0 + 700.0)
		var pick: int = 3
		var size: Vector3 = Vector3(rng.randf_range(0.6, 2.6), rng.randf_range(0.5, 1.8), rng.randf_range(0.6, 2.4))
		var tint: Color = Color(0.34, 0.37, 0.44).lightened(rng.randf() * 0.15)
		if weedy > 0.1 and y < -9.0 and y > -36.0 and i % 3 != 0:
			pick = 4
			size = Vector3(1.2, minf(rng.randf_range(0.6, 1.5), (-y - 1.5) / 10.0), 1.2)
			tint = Color(0.35, 0.5, 0.16).lerp(Color(0.7, 0.55, 0.15), rng.randf() * 0.6)
		elif rich > 0.02 and y > -46.0:
			pick = i % 3
			size = Vector3.ONE * rng.randf_range(0.6, 2.1)
			tint = [Color(1.0, 0.45, 0.5), Color(1.0, 0.7, 0.3), Color(0.8, 0.45, 0.95), Color(0.4, 0.85, 0.75), Color(1.0, 0.6, 0.8), Color(0.95, 0.9, 0.5)][rng.randi() % 6].lerp(Color(0.2, 0.3, 0.5), clampf((-y - 12.0) / 40.0, 0.0, 0.6))
		elif i % 9 != 0:
			continue
		var data: PackedFloat32Array = rows[pick]
		_pack(data, Basis(Vector3.UP, rng.randf() * TAU).scaled(size), Vector3(x, y - 0.12, z))
		data.append_array([tint.r, tint.g, tint.b, 1.0])
		rows[pick] = data
	out.rows = rows


# ------------------------------------------------------------------ islands

func _land_node(out: Dictionary, at: Vector3, mat: Material) -> Node3D:
	var node: Node3D = Node3D.new()
	add_child(node)
	node.position = at
	node.set_meta("mid", at)
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out.arrays)
	Kit.add_mat(node, mesh, mat, Vector3.ZERO)
	# Something to stand on, a strip at a time, because sorting out this many corners takes a while.
	var faces: PackedVector3Array = out.faces
	var strip: int = 6000
	for i in ceili(float(faces.size()) / strip):
		_later(node, func() -> void:
			var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
			shape.set_faces(faces.slice(i * strip, (i + 1) * strip))
			shape.backface_collision = true
			_wall(node, shape, Vector3.ZERO)
		)
	return node


func _wall(node: Node3D, shape: Shape3D, at: Vector3, turn: float = 0.0) -> void:
	var before: Node3D = world.into
	world.into = node
	world._solid(shape, at, turn)
	world.into = before


## Many copies of one model, straight from a list of numbers.
func _crowd(node: Node3D, mesh: Mesh, mat: Material, data: PackedFloat32Array, colored: bool) -> MultiMeshInstance3D:
	var each: int = 16 if colored else 12
	if data.is_empty():
		return null
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = colored
	many.mesh = mesh
	many.instance_count = data.size() / each
	many.buffer = data
	var crowd: MultiMeshInstance3D = MultiMeshInstance3D.new()
	crowd.multimesh = many
	if mat != null:
		crowd.material_override = mat
		Kit.no_shadow(crowd)
	node.add_child(crowd)
	return crowd


func _build_isle(isle: Dictionary, out: Dictionary) -> void:
	var node: Node3D = _land_node(out, isle.pos, _ground)
	_isles[isle.key] = node
	var row: Array = BIOMES[int(isle.biome)]
	_later(node, func() -> void:
		var turf: MultiMeshInstance3D = _crowd(node, world.tuft, _turf[int(isle.biome)], out.grass, false)
		if turf != null:
			turf.visibility_range_end = float(isle.size) + 75.0
			node.set_meta("turf", turf)
			thin_grass()
	)
	for sort: String in row[5]:
		_later(node, world.tree_mesh.bind(sort))
	_later(node, _plant_isle.bind(node, isle, out))
	for i in ceili(out.trees.size() / 20.0):
		_later(node, func() -> void:
			for tree: Array in out.trees.slice(i * 20, (i + 1) * 20):
				_wall(node, world._drum(0.32, 4.0), tree[0] + Vector3(0, 1.8, 0))
		)
	var label: Label3D = Label3D.new()
	label.text = isle.name
	label.font_size = 96
	label.outline_size = 24
	label.pixel_size = 0.02
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1.0, 0.92, 0.75)
	node.add_child(label)
	label.position.y = 13.0 + float(isle.hill)
	# The landmark builders work in world positions, so give them a node that sits at the origin.
	var marks: Node3D = Node3D.new()
	node.add_child(marks)
	marks.global_position = Vector3.ZERO
	var mid: Vector3 = isle.pos
	var sort: String = row[5][0]
	match int(isle.kind):
		WRECK:
			_later(marks, func() -> void: world._build_wreck(mid), sort)
		GROVE:
			_later(marks, func() -> void: world._build_brazier(mid), sort)
		SPRING:
			_later(marks, func() -> void: world._build_spring(mid), sort)
		SHRINE:
			_later(marks, func() -> void: world._build_shrine(mid), sort)
		TREASURE:
			_later(marks, func() -> void: world._build_treasure(mid), sort)
		VOLCANO:
			_later(marks, func() -> void: _build_crater(node), sort)
		ARCH:
			_later(marks, func() -> void: _build_arch(node, row[4], int(isle.seed)), sort)
	if isle.lived_in:
		_build_village(isle, marks)
	_later(marks, func() -> void: Kit.tidy(marks, {}))


func _plant_isle(node: Node3D, isle: Dictionary, out: Dictionary) -> void:
	var row: Array = BIOMES[int(isle.biome)]
	var kinds: Dictionary = {}
	for tree: Array in out.trees:
		# Planted in patches, so the ones behind you cost nothing.
		var sort: Array = [row[5][int(tree[3]) % row[5].size()] if int(isle.kind) != VOLCANO else "dead", floori(tree[0].x / 32.0), floori(tree[0].z / 32.0)]
		if not kinds.has(sort):
			kinds[sort] = PackedFloat32Array()
		var data: PackedFloat32Array = kinds[sort]
		_pack(data, Basis(Vector3.UP, tree[2]).scaled(Vector3.ONE * float(tree[1])), tree[0])
		kinds[sort] = data
	for sort: Array in kinds:
		_crowd(node, world.tree_mesh(sort[0]), null, kinds[sort], false)
	var stones: PackedFloat32Array = PackedFloat32Array()
	for stone: Array in out.stones:
		_pack(stones, Basis(Vector3.UP, stone[2]).scaled(stone[1]), stone[0])
	_crowd(node, world.rock_mesh(), Kit.material(row[4], 0.0, 0.95), stones, false)


## Four houses round a fire. Whoever lives here is out fishing.
func _build_village(isle: Dictionary, marks: Node3D) -> void:
	var mid: Vector3 = isle.camp
	mid.y = rise(isle, mid.x, mid.z)
	_later(marks, func() -> void: world._build_brazier(mid))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(isle.seed) + 5
	for i in 4:
		var a: float = TAU * i / 4.0 + 0.5 + rng.randf_range(-0.2, 0.2)
		var at: Vector3 = mid + Vector3(sin(a), 0, cos(a)) * 6.6
		at.y = rise(isle, at.x, at.z)
		var paint: Vector2i = Vector2i((i + int(isle.seed)) % 4, rng.randi() % 3)
		_later(marks, func() -> void:
			var house: MeshInstance3D = Kit.add_mat(world.into, _house(paint), null, at)
			house.rotation.y = a
			world._solid(world._crate(Vector3(3.3, 4.0, 2.9)), at + Vector3(0, 1.8, 0), a)
		)
	_later(marks, _build_board.bind(isle))
	_later(marks, _build_yard.bind(isle))
	_later(marks, _build_racks.bind(isle, mid))


func _house(paint: Vector2i) -> ArrayMesh:
	if not _houses.has(paint):
		var wall: Color = [Color(0.93, 0.86, 0.74), Color(0.62, 0.78, 0.8), Color(0.9, 0.66, 0.56), Color(0.8, 0.84, 0.66)][paint.x]
		var roof: Color = [Color(0.72, 0.3, 0.24), Color(0.28, 0.42, 0.52), Color(0.46, 0.34, 0.26)][paint.y]
		var made: Node3D = Node3D.new()
		Kit.add(made, Kit.box(Vector3(3.5, 0.5, 3.1)), Color(0.45, 0.45, 0.48), Vector3(0, 0.0, 0))
		Kit.add(made, Kit.box(Vector3(3.2, 2.2, 2.8)), wall, Vector3(0, 1.3, 0))
		var top: PrismMesh = PrismMesh.new()
		top.size = Vector3(4.0, 1.6, 3.5)
		Kit.add(made, top, roof, Vector3(0, 3.18, 0))
		Kit.add(made, Kit.box(Vector3(0.85, 1.6, 0.1)), Color(0.38, 0.25, 0.17), Vector3(0, 1.05, -1.43))
		Kit.add(made, Kit.ball(0.05), Color(0.95, 0.75, 0.35), Vector3(0.28, 1.05, -1.5))
		for side: float in [-1.0, 1.0]:
			Kit.add(made, Kit.box(Vector3(0.6, 0.6, 0.1)), Color(1.0, 0.82, 0.5), Vector3(1.08 * side, 1.5, -1.42), 1.6)
			Kit.add(made, Kit.box(Vector3(0.75, 0.08, 0.16)), Color(0.95, 0.93, 0.88), Vector3(1.08 * side, 1.17, -1.45))
			for z: float in [-1.4, 1.4]:
				Kit.add(made, Kit.box(Vector3(0.14, 2.2, 0.14)), Color(0.4, 0.28, 0.2), Vector3(1.6 * side, 1.3, z))
		Kit.add(made, Kit.box(Vector3(0.5, 1.3, 0.5)), Color(0.5, 0.45, 0.44), Vector3(1.0, 3.5, 0.6))
		var whole: ArrayMesh = Kit.bake(made)
		whole.set_meta("shared", true)
		_houses[paint] = whole
		made.free()
	return _houses[paint]


## The notice board by the water, for anybody with a boat.
func _build_board(isle: Dictionary) -> void:
	var board: Vector3 = world.get_parent().wilds.board_spot(isle)
	var plank: Color = Color(0.5, 0.36, 0.24)
	for side: float in [-1.0, 1.0]:
		Kit.add(world.into, Kit.tube(0.06, 0.07, 2.2), plank.darkened(0.3), board + Vector3(0.75 * side, 1.0, 0))
	Kit.add(world.into, Kit.box(Vector3(1.7, 1.0, 0.09)), plank, board + Vector3(0, 1.5, 0))
	Kit.add(world.into, Kit.box(Vector3(1.95, 0.1, 0.4)), Color(0.72, 0.3, 0.24), board + Vector3(0, 2.15, 0))
	for i in 5:
		for z: float in [-0.06, 0.06]:
			Kit.add(world.into, Kit.box(Vector3(0.26, 0.34, 0.02)), [Color(0.97, 0.93, 0.8), Color(0.9, 0.82, 0.62), Color(0.75, 0.88, 0.9)][i % 3], board + Vector3(-0.62 + i * 0.31, 1.42 + 0.14 * float(i % 2), z)).rotation.z = 0.12 * float(i % 3 - 1)
	for i in 3:
		Kit.add(world.into, Kit.box(Vector3(0.6, 0.55, 0.6)), plank.lightened(0.1 * float(i)), board + Vector3([1.35, 1.95, 1.6][i], [0.25, 0.25, 0.8][i], [0.1, -0.1, 0.0][i])).rotation.y = i * 0.4


## Racks of fish drying in the wind.
func _build_racks(isle: Dictionary, mid: Vector3) -> void:
	for i in 2:
		var a: float = 1.3 + i * 2.9
		var rack: Vector3 = mid + Vector3(sin(a), 0, cos(a)) * 3.6
		rack.y = rise(isle, rack.x, rack.z)
		for side: float in [-1.0, 1.0]:
			Kit.add(world.into, Kit.tube(0.05, 0.06, 1.8), Color(0.42, 0.3, 0.2), rack + Vector3(1.0 * side, 0.85, 0))
		Kit.add(world.into, Kit.tube(0.03, 0.03, 2.1), Color(0.42, 0.3, 0.2), rack + Vector3(0, 1.65, 0)).rotation.z = PI * 0.5
		for k in 4:
			var kind: int = 2 + (k + i) % 4
			if not _hung.has(kind):
				var fish: Node3D = Kit.make_fish(kind)
				_hung[kind] = Kit.bake(fish)
				_hung[kind].set_meta("size", fish.scale.x)
				fish.free()
			var hung: MeshInstance3D = Kit.add_mat(world.into, _hung[kind], null, rack + Vector3(-0.7 + k * 0.46, 1.32, 0))
			hung.scale = Vector3.ONE * float(_hung[kind].get_meta("size")) * 0.45
			hung.rotation.x = PI * 0.5


func _make_stall(tint: Color) -> ArrayMesh:
	var wood: Color = Color(0.5, 0.35, 0.24)
	var made: Node3D = Node3D.new()
	Kit.add(made, Kit.box(Vector3(3.6, 0.14, 2.6)), wood.lightened(0.1), Vector3(0, 0.02, -0.4))
	Kit.add(made, Kit.box(Vector3(3.0, 0.95, 0.5)), wood, Vector3(0, 0.5, 0.6))
	Kit.add(made, Kit.box(Vector3(3.2, 0.09, 0.7)), wood.lightened(0.3), Vector3(0, 1.02, 0.6))
	for x: float in [-1.7, 1.7]:
		for z: float in [-1.6, 0.8]:
			Kit.add(made, Kit.tube(0.07, 0.09, 2.7), wood.darkened(0.2), Vector3(x, 1.35, z))
	for k in 8:
		Kit.add(made, Kit.box(Vector3(0.49, 0.06, 3.1)), tint if k % 2 == 0 else Color(0.98, 0.95, 0.88), Vector3(-1.72 + k * 0.49, 2.72, -0.35)).rotation.x = 0.14
	# Ribs of a dinghy that has been nearly finished for years.
	Kit.add(made, Kit.box(Vector3(0.12, 0.14, 2.6)), wood.darkened(0.25), Vector3(2.9, 0.3, -0.4))
	for i in 6:
		var wide: float = 0.62 - absf(i - 2.5) * 0.09
		var z: float = -1.5 + i * 0.44
		Kit.add(made, Kit.hose([Vector3(2.9 - wide, 1.0, z), Vector3(2.9 - wide * 0.75, 0.5, z), Vector3(2.9, 0.34, z), Vector3(2.9 + wide * 0.75, 0.5, z), Vector3(2.9 + wide, 1.0, z)], 0.045, 0.045, 6), wood.lightened(0.18), Vector3.ZERO)
	# An anchor against the counter, a mallet on top and a coil of rope.
	Kit.add(made, Kit.tube(0.05, 0.05, 0.9), Color(0.3, 0.33, 0.38), Vector3(-1.2, 0.55, 0.95))
	Kit.add(made, Kit.hose([Vector3(-1.55, 0.42, 0.95), Vector3(-1.42, 0.2, 0.95), Vector3(-1.2, 0.12, 0.95), Vector3(-0.98, 0.2, 0.95), Vector3(-0.85, 0.42, 0.95)], 0.05, 0.05, 6), Color(0.3, 0.33, 0.38), Vector3.ZERO)
	Kit.add(made, Kit.box(Vector3(0.34, 0.16, 0.16)), wood.darkened(0.3), Vector3(1.0, 1.15, 0.6))
	Kit.add(made, Kit.tube(0.03, 0.03, 0.45), wood.lightened(0.2), Vector3(1.0, 1.1, 0.82)).rotation.x = PI * 0.5
	Kit.add(made, Kit.ring(0.14, 0.26), Color(0.8, 0.68, 0.48), Vector3(-0.8, 1.12, 0.6))
	Kit.add(made, Kit.box(Vector3(2.7, 0.52, 0.1)), wood.darkened(0.15), Vector3(0, 3.05, 1.1))
	var whole: ArrayMesh = Kit.bake(made)
	whole.set_meta("shared", true)
	made.free()
	return whole


## The shipwright: a counter under a canopy, with half a boat behind it.
func _build_yard(isle: Dictionary) -> void:
	var stall: Node3D = Node3D.new()
	world.into.add_child(stall)
	stall.position = world.get_parent().wilds.yard_spot(isle, 5.2)
	stall.rotation.y = 6.0 + PI
	var tint: Color = Kit.SHIPYARD[3]
	if _stall == null:
		_stall = _make_stall(tint)
	Kit.add_mat(stall, _stall, null, Vector3.ZERO)
	var keeper: Node3D = world.make_keeper(Kit.YARD, tint)
	stall.add_child(keeper)
	keeper.position = Vector3(0, 0.08, -0.25)
	var words: Label3D = Label3D.new()
	words.text = Kit.SHIPYARD[0]
	words.font_size = 72
	words.outline_size = 14
	words.pixel_size = 0.0048
	words.modulate = Color(1.0, 0.95, 0.82)
	stall.add_child(words)
	words.position = Vector3(0, 3.05, 1.17)
	world._solid(world._crate(Vector3(3.4, 1.5, 0.7)), stall.to_global(Vector3(0, 0.75, 0.55)), stall.rotation.y)


## Up to the ankles is plenty.
func in_lava(at: Vector3) -> bool:
	if at.y > LAVA + 0.3 or at.y < 5.0:
		return false
	var isle: Dictionary = isle_at(at)
	return not isle.is_empty() and int(isle.kind) == VOLCANO and Vector2(at.x - isle.pos.x, at.z - isle.pos.z).length() < 6.0


func _build_crater(node: Node3D) -> void:
	var y: float = 0.72 + 16.0 - 6.5
	Kit.no_shadow(Kit.add(node, Kit.tube(6.0, 6.0, 0.1), Color(1.0, 0.36, 0.1), Vector3(0, LAVA, 0), 3.5))
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.45, 0.2)
	lamp.light_energy = 5.0
	lamp.omni_range = 26.0
	node.add_child(lamp)
	lamp.position.y = y + 5.0
	var smoke: GPUParticles3D = Kit.particles(34, 7.0, Color(0.35, 0.32, 0.36, 0.35), 6.0, Vector3(3.0, 0.4, 3.0), Vector2(1.5, 2.6), Vector3(0.35, 0.5, 0.1), 0.0)
	node.add_child(smoke)
	smoke.position.y = y + 3.0
	var sparks: GPUParticles3D = Kit.particles(24, 2.4, Color(1.0, 0.6, 0.2, 0.95), 0.16, Vector3(2.5, 0.2, 2.5), Vector2(4.0, 7.5), Vector3(0, -5.0, 0), 4.0)
	node.add_child(sparks)
	sparks.position.y = y + 2.0


## All that's left of a cliff: one rough arch of flat-sided rock.
func _build_arch(node: Node3D, rock: Color, number: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = number
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rows: Array = []
	for i in 12:
		var a: float = PI * (i / 11.0 * 1.14 - 0.07)
		var mid: Vector3 = Vector3(cos(a) * 5.4, sin(a) * 7.6 - 0.3, 0)
		var out_way: Vector3 = Vector3(cos(a), sin(a), 0)
		# Heavy feet, and thinner over the top.
		var thick: float = 2.5 - 1.25 * sin(clampf(a, 0.0, PI))
		var ring: Array[Vector3] = []
		for j in 7:
			var b: float = TAU * (j + rng.randf_range(-0.2, 0.2)) / 7.0
			ring.append(mid + (out_way * cos(b) * 0.85 + Vector3(0, 0, 1.15) * sin(b)) * thick * rng.randf_range(0.8, 1.15))
		rows.append(ring)
	for i in 11:
		for j in 7:
			var a0: Vector3 = rows[i][j]
			var b0: Vector3 = rows[i][(j + 1) % 7]
			var c0: Vector3 = rows[i + 1][j]
			var d0: Vector3 = rows[i + 1][(j + 1) % 7]
			var moss: float = 0.55 if i > 3 and i < 8 and (j == 0 or j == 6) else 0.0
			st.set_color(rock.darkened(0.09 * float((i * 3 + j * 2) % 4)).lerp(Color(0.34, 0.5, 0.26), moss))
			for corner: Vector3 in [a0, b0, d0, a0, d0, c0]:
				st.add_vertex(corner)
	st.generate_normals()
	var mat: StandardMaterial3D = Kit.material(Color.WHITE, 0.0, 0.95)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	Kit.add_mat(node, st.commit(), mat, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		_wall(node, world._drum(1.9, 6.0), Vector3(5.2 * side, 2.6, 0))


# ------------------------------------------------------------------ the bottom

func _build_tile(key: Vector2i, out: Dictionary) -> void:
	var node: Node3D = _land_node(out, Vector3(key.x * TILE, 0, key.y * TILE), _bottom)
	_tiles[key] = node
	var reef: Node3D = world.reef
	for i in 3:
		_crowd(node, reef.corals[i], reef.coral_mat, out.rows[i], true)
	_crowd(node, reef.boulder, reef.coral_mat, out.rows[3], true)
	_crowd(node, reef.kelp, reef.kelp_mat, out.rows[4], true)


func _build_site(c: Dictionary) -> void:
	var at: Vector3 = c.site.pos
	var node: Node3D = Node3D.new()
	add_child(node)
	node.set_meta("mid", at)
	_sites[c.key] = node
	var reef: Node3D = world.reef
	var before: Node3D = world.into
	world.into = node
	reef.into = node
	match int(c.site.kind):
		Site.SHIP:
			reef.put_ship(at, c.site.turn, int(c.site.seed) % 2)
		Site.TOWN:
			reef.put_town(at)
		Site.WHALE:
			reef.put_whale(at, c.site.turn)
		Site.CRYSTAL:
			_build_crystals(node, at, c.site.seed)
		Site.HEAD:
			_build_head(node, at, c.site.turn)
	reef.put_school(at)
	for hole: Vector3 in c.vents:
		reef.put_vent(hole)
	reef.into = reef
	world.into = before
	_later(node, func() -> void: Kit.tidy(node, {}))


func _build_crystals(node: Node3D, at: Vector3, number: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = number
	var tint: Color = [Color(0.45, 0.95, 1.0), Color(0.8, 0.5, 1.0), Color(1.0, 0.6, 0.75), Color(0.5, 1.0, 0.7)][number % 4]
	var made: Node3D = Node3D.new()
	var bright: StandardMaterial3D = Kit.material(tint, 1.1, 0.15)
	for i in 34:
		var a: float = rng.randf() * TAU
		var far: float = sqrt(rng.randf()) * 9.0
		var spot: Vector3 = Vector3(sin(a) * far, 0, cos(a) * far)
		spot.y = world.height(at.x + spot.x, at.z + spot.z) - at.y
		var tall: float = rng.randf_range(1.0, 2.6) * (1.9 - far * 0.13)
		var spike: MeshInstance3D = Kit.add_mat(made, Kit.lathe([Vector2(0.2, -0.4), Vector2(0.26, tall * 0.75), Vector2(0.0, tall)], 6), bright, spot)
		spike.rotation = Vector3(cos(a) * far * 0.06, rng.randf() * TAU, -sin(a) * far * 0.06)
	Kit.no_shadow(Kit.add_mat(node, Kit.bake(made), null, at))
	made.free()
	world.reef._glow(at + Vector3(0, 3.0, 0), tint, 22.0, 2.4)


## Somebody important, once.
func _build_head(node: Node3D, at: Vector3, turn: float) -> void:
	var stone: Color = Color(0.46, 0.52, 0.54)
	var made: Node3D = Node3D.new()
	Kit.add(made, Kit.lathe([Vector2(1.9, -1.5), Vector2(2.5, 0.6), Vector2(2.9, 3.0), Vector2(2.8, 5.2), Vector2(2.0, 6.9), Vector2(0.02, 7.6)], 20), stone, Vector3.ZERO).scale = Vector3(0.9, 1.0, 1.0)
	Kit.add(made, Kit.box(Vector3(4.3, 0.7, 0.9)), stone.darkened(0.1), Vector3(0, 4.7, -2.45))
	Kit.add(made, Kit.lathe([Vector2(0.85, 0.0), Vector2(0.5, 1.6), Vector2(0.3, 2.2)], 12), stone.lightened(0.05), Vector3(0, 2.6, -2.75))
	Kit.add(made, Kit.box(Vector3(2.0, 0.3, 0.5)), stone.darkened(0.3), Vector3(0, 1.7, -2.6))
	for side: float in [-1.0, 1.0]:
		Kit.add(made, Kit.ball(0.42), Color(0.45, 1.0, 0.85), Vector3(1.05 * side, 3.95, -2.55), 1.8)
		Kit.add(made, Kit.box(Vector3(0.5, 2.4, 1.1)), stone.darkened(0.05), Vector3(2.6 * side, 3.6, 0))
	for i in 9:
		var a: float = TAU * i / 9.0
		Kit.add(made, Kit.tube(0.05, 0.4, 1.8), stone.darkened(0.12), Vector3(sin(a) * 1.7, 7.4, cos(a) * 1.9))
	var head: MeshInstance3D = Kit.add_mat(node, Kit.bake(made), null, at - Vector3(0, 0.6, 0))
	head.rotation = Vector3(0.2, turn, 0.14)
	made.free()
	_wall(node, world._drum(2.6, 7.0), at + Vector3(0, 2.8, 0))
	world.reef._glow(at + Vector3(0, 5.0, 0), Color(0.45, 1.0, 0.85), 16.0, 1.6)
